# نشر كتابي على F-Droid — اللي اتجهز واللي باقي

## اتجهز محليًا (2026-12-28)
- اسم الحزمة النهائي `org.suhufmukarrama.kitabi` بدل المؤقت
  `com.kitabi.app` في الكود والمانيفست وworkflow البناء.
  **تنبيه:** تغيير اسم الحزمة بعد النشر صعب جدًا، والنسخة المنشورة
  هتتثبت على الموبايل كتطبيق منفصل عن النسخة التجريبية القديمة
  (بيانات التجريبية ما بتتنقلش تلقائيًا).
- بيانات المتجر `fastlane/metadata/android/ar` و`en-US`: الاسم،
  وصف قصير (أقل من 80 حرف) وطويل، سجل إصدار `changelogs/1.txt`،
  أيقونة 512، و4 صور شاشة حقيقية من معاينات الكود.
- مسودة وصفة البناء `docs/fdroid/org.suhufmukarrama.kitabi.yml`.
- تنضيف: حذف `drawable/ic_launcher_foreground.xml` غير المرجعي،
  واستبعاد صور التصميم والمعاينة من الرفع بـ`.gitignore`،
  و`pubspec.lock` بقى يترفع لثبات البناء.
- فحص الامتثال: لا Firebase ولا Google Play Services ولا تتبع
  ولا إعلانات؛ التبعيات `sqflite` و`path` بس. التراخيص موثقة في
  `docs/data-sources.md` (Tanzil CC BY 3.0، التفسير الميسر بشروط
  QuranEnc، خط Amiri Quran OFL 1.1) وكود التطبيق GPL-3.0.

## عوائق معروفة قبل التقديم
- البناء مش مكتمل ذاتيًا في المستودع: إعدادات أندرويد Groovy
  قديمة، وCI بيستعير إعدادات scaffold حديث ويفك الأيقونة والخط
  من base64. وصفة F-Droid بتعمل نفس الخطوات في `prebuild`،
  ولازم تتجرب فعليًا بـ`fdroid build` قبل التقديم. الأنضف على
  المدى الطويل: رفع الإعدادات الحديثة والملفات الثنائية الحقيقية
  للمستودع (أداة push-files ما بترفعش ثنائيات؛ الرفع من واجهة
  GitHub أو git مباشرة).
- ملفات قديمة في المستودع العام مش موجودة محليًا ولازم تتحذف من
  واجهة GitHub: `lib/data/sample_quran.dart` و
  `android/app/src/main/res/drawable/ic_launcher_foreground.xml`.
- إصدار release في CI موقّع بمفتاح debug للتجربة؛ الوصفة بتشيله
  عشان F-Droid يوقع بمفتاحه.
- رقم الإصدار الحالي 0.1.0+1؛ قرار محمد لو أول نشر يبقى 1.0.0.

## الخطوة الخارجية المتبقية
1. موافقة محمد على الصور والوصف واسم الحزمة، ثم رفع كل التجهيز
   للمستودع العام ووضع tag `v0.1.0` على commit الإصدار.
2. حذف الملفين القدام من واجهة GitHub.
3. Fork لمستودع `gitlab.com/fdroid/fdroiddata`، نسخ الوصفة إلى
   `metadata/org.suhufmukarrama.kitabi.yml`، تجربتها بـ
   `fdroid lint` و`fdroid build` في بيئة F-Droid.
4. فتح Merge Request بعنوان `New App: org.suhufmukarrama.kitabi`
   والرد على مراجعة فريق F-Droid (المراجعة بتاخد أسابيع عادة).
   بديل أبطأ: طلب إدراج RFP في gitlab.com/fdroid/rfp وانتظار
   متطوع يجهز الوصفة.
