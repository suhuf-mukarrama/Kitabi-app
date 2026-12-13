#!/usr/bin/env python3
"""Generate Android launcher icons from assets/icon/icon.png.

Used locally and in CI (.github/workflows/build.yml). In CI the PNG is
restored first from assets/icon/icon.png.b64 because binary files cannot
be pushed with the push-files tool, and the scaffold step overwrites
res/mipmap-* with Flutter's default icons. This script therefore
rewrites every icon file, including the adaptive-icon XML.

Requires Pillow (pip install pillow).
"""
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "icon", "icon.png")
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")

# density -> (legacy launcher px, adaptive foreground px at 108dp)
DENSITIES = {
    "mdpi": (48, 108),
    "hdpi": (72, 162),
    "xhdpi": (96, 216),
    "xxhdpi": (144, 324),
    "xxxhdpi": (192, 432),
}

ADAPTIVE_XML = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
"""


def main() -> int:
    if not os.path.exists(SRC):
        print(f"missing {SRC}", file=sys.stderr)
        return 1
    icon = Image.open(SRC).convert("RGB")
    if icon.size != (1024, 1024):
        icon = icon.resize((1024, 1024), Image.LANCZOS)

    # Paper colour sampled from a corner, used as adaptive background so
    # the padded foreground blends with it.
    bg = icon.getpixel((8, 8))
    bg_hex = "#%02X%02X%02X" % bg

    for density, (legacy_px, fg_px) in DENSITIES.items():
        folder = os.path.join(RES, f"mipmap-{density}")
        os.makedirs(folder, exist_ok=True)
        icon.resize((legacy_px, legacy_px), Image.LANCZOS).save(
            os.path.join(folder, "ic_launcher.png"), optimize=True
        )
        # Adaptive foreground: artwork inside the 72dp safe zone of the
        # 108dp canvas so launcher masks (circle/squircle) do not crop
        # the scroll or its writing.
        inner = round(fg_px * 72 / 108)
        canvas = Image.new("RGB", (fg_px, fg_px), bg)
        canvas.paste(icon.resize((inner, inner), Image.LANCZOS),
                     ((fg_px - inner) // 2, (fg_px - inner) // 2))
        canvas.save(os.path.join(folder, "ic_launcher_foreground.png"),
                    optimize=True)

    anydpi = os.path.join(RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    with open(os.path.join(anydpi, "ic_launcher.xml"), "w") as f:
        f.write(ADAPTIVE_XML)

    values = os.path.join(RES, "values")
    os.makedirs(values, exist_ok=True)
    with open(os.path.join(values, "ic_launcher_background.xml"), "w") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            "<resources>\n"
            f'    <color name="ic_launcher_background">{bg_hex}</color>\n'
            "</resources>\n"
        )
    print(f"icons generated, adaptive background {bg_hex}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
