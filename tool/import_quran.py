#!/usr/bin/env python3
"""استيراد المصحف الكامل والتفسير الميسر من مصادر مرخصة رسمية.

المصادر (اتنزلت 2026-12-13):
1. نص القرآن العثماني v1.1 من مشروع Tanzil (https://tanzil.net/download/)
   ترخيص CC BY 3.0 بشرط النقل الحرفي وذكر المصدر ورابطه وعدم تغيير
   النص، مع بقاء إشعار حقوق النشر داخل الملف.
2. بيانات التقسيم (سور/أجزاء/أحزاب/صفحات/سجدات) من Tanzil Metadata
   https://tanzil.net/res/text/metadata/quran-data.xml (CC BY).
3. التفسير الميسر (مجمع الملك فهد لطباعة المصحف الشريف) من موسوعة
   القرآن الكريم QuranEnc.com، مفتاح arabic_moyassar إصدار 1.0.0،
   عبر واجهتها الرسمية https://quranenc.com/api/v1/translation/sura/
   شروط QuranEnc: يجوز التحميل وإعادة النشر دون تعديل أو إضافة أو
   حذف، مع ذكر الناشر والمصدر (QuranEnc.com) ورقم الإصدار، وتحديث
   النص حسب آخر إصدار، وعدم وضع إعلانات غير لائقة.

الناتج في assets/quran/:
- quran_uthmani.txt   نص Tanzil كما هو (سورة|آية|نص + إشعار الحقوق)
- tafsir_muyassar.txt سورة|آية|تفسير|حواشي
- metadata.json       سور وأجزاء وأرباع أحزاب وصفحات وسجدات

التحقق الآلي هنا وفي test/quran_data_test.dart:
114 سورة، 6236 آية، 604 صفحات، 30 جزءًا، تفسير لكل آية.
"""
import json
import pathlib
import sys
import urllib.request
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "quran"
OUT.mkdir(parents=True, exist_ok=True)

TANZIL_TEXT_URL = (
    "https://tanzil.net/pub/download/index.php?quranType=uthmani"
    "&outType=txt-2&marks=true&sajdah=true&alef=true&tatweel=true&agree=true"
)
TANZIL_META_URL = "https://tanzil.net/res/text/metadata/quran-data.xml"
QURANENC_SURA_URL = "https://quranenc.com/api/v1/translation/sura/arabic_moyassar/{sura}"


def fetch(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "Kitabi importer"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


def main() -> int:
    # 1) نص القرآن من Tanzil كما هو حرفيًا.
    text = fetch(TANZIL_TEXT_URL).decode("utf-8")
    ayah_lines = [ln for ln in text.splitlines() if ln and ln[0].isdigit()]
    assert len(ayah_lines) == 6236, f"ayah lines: {len(ayah_lines)}"
    assert "Tanzil Quran Text (Uthmani, Version 1.1)" in text
    (OUT / "quran_uthmani.txt").write_text(text, encoding="utf-8")

    # 2) بيانات التقسيم من Tanzil Metadata.
    root = ET.fromstring(fetch(TANZIL_META_URL))
    surahs = [
        {
            "index": int(s.get("index")),
            "ayas": int(s.get("ayas")),
            "start": int(s.get("start")),  # 0-based global offset
            "name": s.get("name"),
            "tname": s.get("tname"),
            "ename": s.get("ename"),
            "type": s.get("type"),
        }
        for s in root.find("suras")
    ]
    assert len(surahs) == 114
    assert sum(s["ayas"] for s in surahs) == 6236

    def starts(section, tag):
        return [
            {
                "index": int(e.get("index")),
                "sura": int(e.get("sura")),
                "aya": int(e.get("aya")),
            }
            for e in root.find(section).findall(tag)
        ]

    metadata = {
        "source": "Tanzil Project metadata (quran-data.xml), CC BY, https://tanzil.net",
        "surahs": surahs,
        "juzs": starts("juzs", "juz"),
        "quarters": starts("hizbs", "quarter"),
        "pages": starts("pages", "page"),
        "sajdas": [
            {**s, "type": e.get("type")}
            for s, e in zip(
                starts("sajdas", "sajda"), root.find("sajdas").findall("sajda")
            )
        ],
    }
    assert len(metadata["juzs"]) == 30
    assert len(metadata["quarters"]) == 240
    assert len(metadata["pages"]) == 604
    (OUT / "metadata.json").write_text(
        json.dumps(metadata, ensure_ascii=False, separators=(",", ":")),
        encoding="utf-8",
    )

    # 3) التفسير الميسر من QuranEnc سورة سورة.
    lines = [
        "# التفسير الميسر — مجمع الملك فهد لطباعة المصحف الشريف",
        "# المصدر: موسوعة القرآن الكريم QuranEnc.com (arabic_moyassar) إصدار 1.0.0",
        "# يعاد نشره دون تعديل حسب شروط QuranEnc.com",
    ]
    total = 0
    for surah in surahs:
        data = json.loads(fetch(QURANENC_SURA_URL.format(sura=surah["index"])))
        rows = data["result"]
        assert len(rows) == surah["ayas"], (surah["index"], len(rows))
        for row in rows:
            assert int(row["sura"]) == surah["index"]
            tafsir = row["translation"].replace("\r", " ").replace("\n", " ").strip()
            notes = (row.get("footnotes") or "").replace("\r", " ").replace("\n", " ").strip()
            assert tafsir, (surah["index"], row["aya"])
            lines.append(f"{surah['index']}|{row['aya']}|{tafsir}|{notes}")
            total += 1
        print(f"surah {surah['index']}: {len(rows)}", file=sys.stderr)
    assert total == 6236, total
    (OUT / "tafsir_muyassar.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"done: 114 surahs, {total} ayahs with tafsir, 604 pages")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
