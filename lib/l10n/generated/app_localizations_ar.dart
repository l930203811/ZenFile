// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class L10nAr extends L10n {
  L10nAr([String locale = 'ar']) : super(locale);

  @override
  String get msg6f3e533a => 'جارٍ فتح المستند المشترك...';

  @override
  String get msgbca59325 => 'جارٍ تحليل تدفق المحتوى الآمن';

  @override
  String get zenfile =>
      'يحتاج ZenFile إلى إذن التخزين لإدارة ملفات الوسائط الخاصة بك وتنظيمها وعرضها بسلاسة.';

  @override
  String e(Object e) {
    return 'فشل في مسح دليل ذاكرة التخزين المؤقت: $e';
  }

  @override
  String get msg21cefa9b => 'التخزين الداخلي';

  @override
  String get smb => 'LAN/SMB';

  @override
  String get msg05d3c93c => 'تم نقل العناصر بنجاح';

  @override
  String get msgb7e3a1c2 => 'تم نسخ العناصر بنجاح';

  @override
  String e1(Object e) {
    return 'فشل النقل: $e';
  }

  @override
  String get msga45bac47 => 'تم إلغاء العملية';

  @override
  String e2(Object e) {
    return 'فشل الاتصال بالخادم البعيد: $e';
  }

  @override
  String e3(Object e) {
    return 'خطأ في إنشاء المجلد: $e';
  }

  @override
  String get msg3df5ef6c => 'تم تجاوز حد الضغط';

  @override
  String get msg5e32276d => 'فنان غير معروف';

  @override
  String get msg497ec49d => 'المجلدات المحلية';

  @override
  String e4(Object e) {
    return 'فشل تنزيل الملف البعيد: $e';
  }

  @override
  String get msg6b9ca1dd => 'لا يمكن نقل المجلد إلى نفسه أو نفس الموقع';

  @override
  String e5(Object e) {
    return 'فشل نقل العناصر: $e';
  }

  @override
  String get msg5238524c => 'لا يمكن نسخ المجلد إلى نفسه أو نفس الموقع';

  @override
  String e6(Object e) {
    return 'فشل نسخ العناصر: $e';
  }

  @override
  String get msgc806d0fa => 'الأرشيف';

  @override
  String get msg03070d08 => 'APK';

  @override
  String get ftp => 'مشاركة FTP';

  @override
  String get web => 'مشاركة الويب';

  @override
  String get msge86bd662 => 'معرض الجهاز (تلقائي)';

  @override
  String get msg16166a01 => 'مكتبة الصوتيات بالجهاز (تلقائي)';

  @override
  String get msgbb34b7ec => 'التخزين الداخلي (فحص جميع المجلدات)';

  @override
  String get msg26a1f2d9 => 'معرض الجهاز (لقطات الشاشة)';

  @override
  String get msg39e11368 => 'جارٍ استخراج حزمة APK...';

  @override
  String get apk => 'لم يتم العثور على APK قابل للتثبيت في الحزمة';

  @override
  String get apk1 => 'لا يمكن تشغيل مثبت APK المقسم';

  @override
  String get msg2f0138ad => 'جارٍ ضغط الملفات';

  @override
  String get msga2292820 => 'تم إنشاء الأرشيف بنجاح';

  @override
  String get msg0683ca6b => 'جارٍ استخراج الأرشيف';

  @override
  String get msg1f216eda => 'تم استخراج الأرشيف بنجاح';

  @override
  String get msg5fa802be => 'فشلت العملية';

  @override
  String get msg8fccf382 => 'نعم/لا';

  @override
  String get msgc18fb099 => 'تم الاستخراج بنجاح. فتح الموقع?';

  @override
  String get msg_compress_open_location => 'تم الضغط بنجاح. فتح الموقع?';

  @override
  String get msg4367e85a => 'لم يتم العثور على ملفات قابلة للضغط';

  @override
  String get msg60a4545d => 'تنسيق غير مدعوم';

  @override
  String get msg226519e7 => 'لم يتم العثور على ملفات أرشيف';

  @override
  String get msg88d150c7 => 'لا توجد عناصر للمشاركة.';

  @override
  String e7(Object e) {
    return 'خطأ في قراءة الملف المشترك: $e';
  }

  @override
  String get zenfilesmbvirtualstoragebridgen =>
      'جسر التخزين الافتراضي LAN/SMB لـ ZenFile\n';

  @override
  String get msgf3a485df => 'مجلد جديد';

  @override
  String get msge48a7157 => 'ملف جديد';

  @override
  String get zenfilebackupssettings =>
      'تم نسخ احتياطي للإعدادات إلى ZenFile/Backups/Settings/';

  @override
  String get json => 'يرجى اختيار ملف نسخ احتياطي للإعدادات .json صالح';

  @override
  String e8(Object e) {
    return 'فشل استعادة الإعدادات: $e';
  }

  @override
  String url(Object url) {
    return 'لا يمكن فتح الرابط $url';
  }

  @override
  String get zenfile1 => 'حول ZenFile';

  @override
  String get v1041 => 'v1.0.43 (عرض)';

  @override
  String get ui_view_update => 'تحديثات الإصدار';

  @override
  String get update_github_check => 'فحص الإصدار من GitHub';

  @override
  String update_current_version(String version) {
    return 'الإصدار الحالي: $version';
  }

  @override
  String get update_checking => 'جارٍ التحقق من التحديثات…';

  @override
  String get update_latest => 'لديك أحدث إصدار';

  @override
  String update_new_version(String version) {
    return 'يتوفر إصدار جديد: $version';
  }

  @override
  String get update_check_failed =>
      'فشل التحقق من التحديثات. تحقق من الشبكة وأعد المحاولة.';

  @override
  String get update_retry => 'إعادة المحاولة';

  @override
  String get update_dialog_ignore => 'تجاهل';

  @override
  String get update_dialog_update => 'تحديث';

  @override
  String get update_startup_prompt => 'التنبيه عند بدء التشغيل';

  @override
  String get update_dialog_no_remind => 'عدم التذكير مرة أخرى';

  @override
  String get update_prompt_off_hint =>
      'تم إيقاف التنبيه عند بدء التشغيل. يمكنك إعادة تفعيله من صفحة تحديث الإصدار.';

  @override
  String get update_changelog_empty => 'لا يوجد سجل تغييرات لهذا الإصدار';

  @override
  String get update_ignored_hint => 'تم تجاهل تنبيه بدء التشغيل لهذا الإصدار';

  @override
  String get update_download_install => 'تنزيل وتثبيت';

  @override
  String get update_downloading => 'جارٍ تنزيل التحديث…';

  @override
  String get update_download_failed => 'فشل التنزيل. أعد المحاولة.';

  @override
  String get update_view_github => 'العرض على GitHub';

  @override
  String get zenfileflutter =>
      'ZenFile هو مدير ملفات ومركز وسائط غير متصل جميل وسلس ومفتوح المصدر مبني بـ Flutter. مصمم لأداء فائق وجمالية نظيفة وتجربة مستخدم سلسة.';

  @override
  String get msga12ebf50 => 'سريع للغاية';

  @override
  String get msgfccb5a01 => 'تخزين مؤقت عديم الحالة ومسح غير متزامن';

  @override
  String get msg6d8fbdac => 'مساحة عمل آمنة مشفرة';

  @override
  String get ftpsftpwebdav => 'يدعم FTP و LAN و SFTP و WebDAV';

  @override
  String get msge8f352b9 => 'واجهة جميلة';

  @override
  String get amoled => 'AMOLED أسود نقي وسمات نابضة';

  @override
  String get msge8069659 => 'نجمة في المستودع';

  @override
  String get telegram => 'الانضمام إلى قناة تيليجرام';

  @override
  String get msg5f84adea => 'مشاركة التطبيق مع الأصدقاء';

  @override
  String get zenfilehttpsgithubcoml930203811zenfilereleases =>
      'نوصي بـ ZenFile، مدير ملفات ومركز وسائط غير متصل جميل: https://github.com/l930203811/ZenFile/releases';

  @override
  String get github => 'عرض الكود المصدري على GitHub';

  @override
  String get officialWebsite => 'زيارة الموقع الرسمي';

  @override
  String get sequeldpdnsorg => 'التواصل: 930203811@qq.com';

  @override
  String get msged8518d7 => 'تم نسخ البريد الإلكتروني إلى الحافظة';

  @override
  String get qq => 'تم نسخ رقم مجموعة QQ إلى الحافظة';

  @override
  String get bysequel => 'صنع بـ ❤️ بواسطة Sequel';

  @override
  String get zenfile2 => 'التعديلات © 2026 ZenFile. جميع الحقوق محفوظة.';

  @override
  String get based_on_nfile =>
      'مبني على NFile من Senzme. حقوق النشر الأصلية © 2026 NFile.';

  @override
  String get msg138d3725 => 'دعمك ي.keepني مستمراً ❤️';

  @override
  String get msgccd097a7 => 'Alipay';

  @override
  String get msgbffe28c8 => 'WeChat Pay';

  @override
  String get msg0537b04e =>
      'اضغط مطولاً على الصورة لحفظها في المعرض. شكراً لدعمك!';

  @override
  String get zenfilev1041 => 'تحميل ZenFile';

  @override
  String get msg9d287020 => '123 Cloud Drive';

  @override
  String get msgb2b41b6a => '115 Cloud Drive';

  @override
  String get msg77ee718b => 'Baidu Netdisk';

  @override
  String get msgbff1432a => 'Quark Cloud Drive';

  @override
  String get msge03395d0 => 'PikPak Cloud Drive';

  @override
  String get svg => 'تمت إضافة دعم SVG الكامل (معاينة الصور المصغرة والعرض)';

  @override
  String get ziprar7ztargz =>
      'تمت إضافة ترميز الألوان لتنسيقات الأرشيف (كل من zip/rar/7z/tar/gz له ألوان فريدة)';

  @override
  String get msg09a6e11b =>
      'تمت إضافة ميزة التنزيل قبل التشغيل للملفات البعيدة';

  @override
  String get msg1c3206b8 =>
      'تم الإصلاح: الاستخراج لا يمكنه الانتقال إلى صفحة التصفح من صفحة الفئات';

  @override
  String get msgb1e4da91 =>
      'تم الإصلاح: مشاكل تجمد الصفحة مع \'عرض دليل ذاكرة التخزين المؤقت\' و\'فتح الموقع بعد الاستخراج\'';

  @override
  String get yyyymmdd => 'تم تحسين تنسيق تاريخ الملف إلى yyyy-MM-dd';

  @override
  String get msg4c425252 => 'تم تحسين العرض الافتراضي للوقت بتنسيق 24 ساعة';

  @override
  String get msg1eaf4abb =>
      'تم تحسين شريط المسار بالكامل (أزرار مسار أكثر إحكاماً وأنماط أسهم)';

  @override
  String get msgd3381817 =>
      'تم نقل شريط علامات التبويب وشريط المسار لأعلى لإعطاء مساحة أكبر لقائمة الملفات';

  @override
  String get msg342688b2 =>
      'تم تبسيط منطقة الرأس في النافذة المزدوجة (تم تقليل الارتفاع بنسبة 30%)';

  @override
  String get msg8954452f =>
      'يحل الخادم البعيد محل علامة التبويب غير النشطة في وضع النافذة المزدوجة';

  @override
  String get msgac5a0315 =>
      'تم تحسين إيماءة الرجوع: يعود إلى إلغاء التحديد بدلاً من الخروج من الصفحة عند تحديد عناصر';

  @override
  String get msg1904388e =>
      'السحب بإصبعين يميناً يفتح القائمة الجانبية، والسحب بإصبعين يساراً يبدل صفحة الفئات/التصفح';

  @override
  String get msg2762c070 =>
      'تمت إضافة مفتاح السحب بإصبعين (يمكن تعطيله في الإعدادات العامة والسلوك)';

  @override
  String get msg48dca69a =>
      'تم تغيير شريط التقدم إلى نمط حلقة دائرية مع نسبة مئوية في المركز';

  @override
  String get windows =>
      'إصلاح توافق المسار البعيد (مشكلة فاصل المسار على منصة Windows)';

  @override
  String get msg65eefc98 =>
      'يتحكم مفتاح شريط العناوين الآن في مسارات التنقل المنسقة';

  @override
  String get msg96a6856a =>
      'إعداد الصفحة الرئيسية الافتراضية (اختر صفحة الفئات أو التصفح كصفحة بدء)';

  @override
  String get msg250213fd => 'أيقونة مثبت التطبيقات الجديدة (نمط Zen الطبيعي)';

  @override
  String get msg7f53e8b1 =>
      'شريط تقدم دائري بالنسبة المئوية (يظهر أثناء النسخ/النقل)';

  @override
  String get msg051469b5 =>
      'يتم إغلاق شريط التقدم تلقائياً بعد نجاح العملية، لا حاجة لتأكيد يدوي';

  @override
  String get msge4c4d5e2 =>
      'تم تغيير قائمة عمليات الملفات إلى نافذة منبثقة سفلية (لم تعد تغطي شريط علامات التبويب)';

  @override
  String get msga33dbb51 =>
      'تم نقل شريط إجراءات وضع التحديد إلى الأسفل (مع مؤشر عدد العناصر المحددة)';

  @override
  String get msge6c84f11 =>
      'تم الإصلاح: النقر للدخول إلى تفاصيل التطبيق بعد تغيير الأيقونة';

  @override
  String get msg46b8ca8f =>
      'تم الإصلاح: تبديل غير طبيعي للصفحة المحلية بعد النسخ البعيد';

  @override
  String get msgb3dea5f5 =>
      'قائمة الضغط المطول في عارض النص تدعم النسخ وتحديد الكل';

  @override
  String get msga4c92214 =>
      'تم تحسين تخطيط النافذة المنبثقة للسحب والإفلات (أكثر إحكاماً)';

  @override
  String get msg32854144 =>
      'أيقونات صفحة الفئات تدعم تبديل الخلفية الدائرية/المربعة';

  @override
  String get msg3a93e257 => 'إعداد شكل أيقونة الفئة (التبديل في المظهر والسمة)';

  @override
  String get zenfile3 => 'الإصدار الأول لـ ZenFile';

  @override
  String get msg47b760ed => 'دعم علامات تبويب متعددة';

  @override
  String get ftpsftpwebdavsmb => 'اتصال بالخادم البعيد (FTP/SFTP/WebDAV/SMB)';

  @override
  String get msg4b736dfb => 'خزنة تشفير الملفات';

  @override
  String get ftpwebdav => 'ميزات خادم FTP/WebDAV';

  @override
  String get msg03257c2d => 'إعدادات السمة والمظهر المخصص';

  @override
  String get msg5cce42e6 =>
      'تحسين عمليات السحب والإفلات للملفات على الخادم البعيد';

  @override
  String get msg074f1ce7 => 'تحسين ميزة أيقونة سطح المكتب المخصصة للتطبيق';

  @override
  String get msg5c66ffab =>
      'الضغط المطول في قائمة ملفات الخادم البعيد قد يؤدي إلى فتح نافذة السحب والإفلات (سيتم إصلاحه في الإصدار التالي)';

  @override
  String get bug1sequeldpdnsorgqq792408214 =>
      'إذا كان لديك اقتراحات أو وجدت أخطاء، يرجى إرسال ملاحظات عبر البريد الإلكتروني 930203811@qq.com أو مجموعة QQ 792408214.';

  @override
  String get msgd054a84c => 'اضغط مطولاً لحفظ الصورة';

  @override
  String get msgb3b83e12 => 'فشل تحميل الصورة';

  @override
  String get msgc2790d54 => 'يلزم إذن التخزين لحفظ الصورة';

  @override
  String get msg1292d351 => 'تم حفظ الصورة في المعرض';

  @override
  String e9(Object e) {
    return 'فشل الحفظ: $e';
  }

  @override
  String get msg7a4ee0c7 => 'لا توجد ملفات للمشاركة';

  @override
  String get msg45326802 => 'تم حذف العناصر بنجاح';

  @override
  String e10(Object e) {
    return 'خطأ في المشاركة: $e';
  }

  @override
  String get msg4fb42e6e => 'تم النسخ إلى الحافظة';

  @override
  String get msge5212c58 => 'تم القص إلى الحافظة';

  @override
  String get msgc8ce4b36 => 'إعادة تسمية';

  @override
  String get msgf139c5cf => 'أدخل الاسم الجديد';

  @override
  String get msg_rename_extension_warning_title => 'تغيير الامتداد';

  @override
  String get msg_rename_extension_warning_content =>
      'أنت تقوم بتغيير امتداد الملف، مما قد يمنع فتح الملف بشكل صحيح. هل أنت متأكد من المتابعة؟';

  @override
  String get msg_rename_extension_confirm => 'تأكيد التغيير';

  @override
  String get msg53518c22 => 'حذف ملف';

  @override
  String get msg47809e5d => 'لا توجد ملفات حديثة';

  @override
  String get msg7a7e6c25 => 'ستظهر الملفات المنشأة أو المنزلة حديثاً هنا.';

  @override
  String get msg765d1698 => 'حذف العناصر المحددة';

  @override
  String get msg365f2f0a => 'تم حذف العناصر بنجاح ✓';

  @override
  String successcount(Object successCount) {
    return 'تمت إضافة $successCount عنصر إلى الأرشيف بنجاح ✓';
  }

  @override
  String count(Object count) {
    return 'تم لصق $count عناصر في الأرشيف ✓';
  }

  @override
  String get msg39cb3352 => 'لا يمكن قراءة الأرشيف';

  @override
  String get msg99abedc6 => 'استخراج إلى المجلد الحالي';

  @override
  String get msg8d0cfb58 => 'إضافة ملفات';

  @override
  String get msg5bf1fb72 => 'صوت بدون فقدان';

  @override
  String get msg47cab5ae => 'مؤقت النوم';

  @override
  String get msg50c1b248 => 'تم إيقاف التشغيل في الخلفية';

  @override
  String get msg6d16d396 => 'تم تمكين التشغيل في الخلفية';

  @override
  String get msg3038d9b8 => 'عشوائي: إيقاف';

  @override
  String get msg29eed1da => 'التشغيل في الخلفية';

  @override
  String get msg4aa059f7 => 'اضغط لإيقاف التشغيل في الخلفية';

  @override
  String get msg8f7f4490 => 'إظهار إشعار مع عناصر التحكم';

  @override
  String get msgb7c87215 => 'المؤثرات الصوتية ومعادل الصوت';

  @override
  String get msgfc449780 => 'الخصائص';

  @override
  String get msgb4fbc92c => 'النسخ الاحتياطي والاستعادة';

  @override
  String get zenfilebackupssettings1 =>
      'نسخ جميع الإعدادات الحالية إلى المسار المحدد';

  @override
  String get json1 => 'حدد ملف نسخ احتياطي من القائمة أدناه للاستعادة';

  @override
  String get msg534c621a => 'دليل النسخ الاحتياطي';

  @override
  String get msg396b7d3f => 'حجم الملف';

  @override
  String get msgc047ee32 => 'وقت آخر نسخ احتياطي';

  @override
  String get msg917fd6ef => 'لا توجد بيانات للتصدير.';

  @override
  String get sqlite => 'قارئ قاعدة بيانات SQLite';

  @override
  String get msg03a0d224 => 'هيكل الجدول';

  @override
  String get sql => 'وحدة SQL';

  @override
  String get msge2f0fe67 => 'فشل فتح قاعدة البيانات';

  @override
  String get msg8bb11da4 => 'لم يتم العثور على جداول في قاعدة البيانات هذه.';

  @override
  String get msg7796aa3e => 'البحث في الصفوف...';

  @override
  String get msg15f26697 => 'لم يتم العثور على صفوف';

  @override
  String get msg0eaa935b => 'لم يتم تحميل تفاصيل الهيكل.';

  @override
  String get sql1 => 'محرر SQL';

  @override
  String get select => 'قالب SELECT';

  @override
  String get csv => 'تصدير النتائج كـ CSV';

  @override
  String get select1 => 'قم بتنفيذ استعلام SELECT لعرض النتائج.';

  @override
  String get msgd1ad9002 => 'خطأ في تنفيذ الاستعلام.';

  @override
  String targetpath(Object targetPath) {
    return 'تم نسخ المسار: $targetPath';
  }

  @override
  String get msg6ed14da7 => 'المستوى التالي';

  @override
  String get msgcd0b9aca => 'حذف المحدد';

  @override
  String get msgee14ee27 => 'هل أنت متأكد أنك تريد حذف هذا العنصر؟';

  @override
  String filenamecreatedname(Object createdName, Object fileName) {
    return '\"$fileName\" موجود بالفعل، تم إنشاء \"$createdName\".';
  }

  @override
  String foldernamecreatedname(Object createdName, Object folderName) {
    return '\"$folderName\" موجود بالفعل، تم إنشاء \"$createdName\".';
  }

  @override
  String get msgbd165c40 => 'إنشاء مستند نصي فارغ جديد';

  @override
  String get msg68ac91eb => 'أرشيف جديد';

  @override
  String get msg881f6a80 => 'ضغط محتويات المجلد الحالي';

  @override
  String get msg97301f64 => 'خيارات العرض والفرز';

  @override
  String get msg829cb1dd => 'عرض القائمة';

  @override
  String get msg0a4ebb8d => 'خيارات الحجم والمسافات';

  @override
  String get msg88062f93 => 'حجم الأيقونة والمجلد';

  @override
  String get msga7c781f5 => 'الحجم والمسافات';

  @override
  String get msga2946a1a => 'فرز حسب';

  @override
  String get za => 'الاسم (ي-أ)';

  @override
  String get msg2e2a26bb => 'الحجم (كبير)';

  @override
  String get msgf437ace4 => 'هذا المجلد فقط';

  @override
  String get msg551f98ba => 'هذا الدليل لا يحتوي على ملفات أو مجلدات فرعية.';

  @override
  String get ui_favorites => 'المفضلات';

  @override
  String get ui_favorites_swipe_hint =>
      'اسحب لأعلى من أسفل الشاشة لفتح المفضلة';

  @override
  String get ui_pin_browse_bar => 'تثبيت شريط الإجراءات';

  @override
  String get ui_pin_browse_bar_hint =>
      'إبقاء شريط الإجراءات السفلي مرئيًا أثناء التمرير بدلًا من طيه تلقائيًا';

  @override
  String get ui_favorites_reorder_hint =>
      'اضغط مطولاً على أي عنصر لسحبه وإعادة ترتيبه';

  @override
  String get ui_connection_reorder_hint =>
      'اضغط مطولاً على البطاقة لسحبها وإعادة ترتيبها';

  @override
  String get ui_new_favorite => 'إضافة إلى المفضلات';

  @override
  String get ui_bookmark_this_page => 'إضافة هذه الصفحة إلى المفضلات';

  @override
  String get ui_favorite => 'مفضل';

  @override
  String msg_favorited(Object name) {
    return 'تمت إضافة $name إلى المفضلات';
  }

  @override
  String get ui_add_to_favorites => 'إضافة إلى المفضلة';

  @override
  String get ui_group => 'المجموعة';

  @override
  String get ui_new_group => 'مجموعة جديدة';

  @override
  String get ui_group_name => 'اسم المجموعة';

  @override
  String get ui_default_group => 'افتراضي';

  @override
  String get ui_add => 'إضافة';

  @override
  String get ui_edit_favorite => 'تعديل المفضلة';

  @override
  String get ui_add_favorite => 'إضافة إلى المفضلة';

  @override
  String get ui_select_group => 'اختر المجموعة';

  @override
  String get ui_save => 'حفظ';

  @override
  String get ui_rename_group => 'إعادة تسمية المجموعة';

  @override
  String get ui_delete_group => 'حذف المجموعة';

  @override
  String msg_delete_group_confirm(Object name) {
    return 'حذف المجموعة «$name» سيؤدي أيضًا إلى حذف جميع المفضلة بداخلها. لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get msg_please_enter_path => 'الرجاء إدخال المسار';

  @override
  String get msg_please_enter_name => 'الرجاء إدخال الاسم';

  @override
  String get msg_please_enter_group_name => 'الرجاء إدخال اسم المجموعة';

  @override
  String get msg_favorite_exists => 'هذا المسار موجود بالفعل في المفضلة';

  @override
  String get msg4dfc167a => 'تمكين الفرز المخصص لهذا المجلد';

  @override
  String get msge4c84f81 => 'إضافة اختصار';

  @override
  String get msgd730e478 => 'جذر النظام';

  @override
  String get msg35546526 => 'اتصالات الشبكة';

  @override
  String get msg67a6ea5e => 'إضافة اتصال شبكة';

  @override
  String get msgcc51d6c2 => 'إزالة الاتصال';

  @override
  String get msg6e0f9cef => 'فئات الصفحة الرئيسية';

  @override
  String get msge9691076 => 'مجلد فارغ';

  @override
  String get msg17093362 => 'إلغاء العملية';

  @override
  String get msg681c0f39 => 'بحث شامل';

  @override
  String get msg0c36f64f => 'المستندات فقط';

  @override
  String get msg26b041dd => 'الصوتيات فقط';

  @override
  String get msge632ba85 => 'الأرشيفات فقط';

  @override
  String label(Object label) {
    return 'تم تفعيل عامل التصفية $label';
  }

  @override
  String get msg0e77af8a => 'المجلدات المخفية';

  @override
  String e11(Object e) {
    return 'خطأ في التحميل: $e';
  }

  @override
  String get msg5937f822 => '(شريحة فارغة)';

  @override
  String get msg360d0b37 => 'تم الحفظ بنجاح ✓';

  @override
  String get pdf => 'إعدادات عرض PDF';

  @override
  String get msg09c933bf =>
      'تحسين أداء العرض للمستندات الكبيرة أو المعقدة أو الممسوحة ضوئياً.';

  @override
  String get msg701a85d4 => 'الوضع القياسي';

  @override
  String get msg2722d1a7 => 'الأفضل للمستندات النصية';

  @override
  String get msgb2b08d54 => 'مناسب للكتيبات والصور';

  @override
  String get msg8b519c02 => 'تخطيط الصفحة';

  @override
  String get msg7f2cd152 => 'مستمر (قائمة تمرير عمودية)';

  @override
  String get msg151ea324 => 'اتجاه التمرير';

  @override
  String get msg7d45ded6 => 'عمودي (تمرير من الأعلى للأسفل)';

  @override
  String get msg176ef589 => 'تمكين تحديد النص';

  @override
  String get msg864f8706 =>
      'تعطيل هذا يمكن أن يحسن سرعة عرض الصفحة بشكل كبير ويقضي على تأخير التمرير.';

  @override
  String get msgd28847a2 => 'مستند جديد';

  @override
  String get msg3007c452 => 'خيارات إضافية';

  @override
  String get msg452dba7c => 'التفاف النص';

  @override
  String get msgc31f9440 => 'إظهار أرقام الأسطر';

  @override
  String get msg1d93c30b => 'فتح بتطبيق آخر';

  @override
  String get msgace80573 => '(ملف فارغ)';

  @override
  String get msg030f48bd => 'فتح بتطبيق';

  @override
  String get msgfd96af00 => 'ميزة المشاركة قريباً';

  @override
  String get ui_share => 'مشاركة';

  @override
  String get ftp1 => 'تم إيقاف خادم FTP بنجاح';

  @override
  String ftpe(Object e) {
    return 'خطأ في بدء خادم FTP: $e';
  }

  @override
  String get msg5c202e56 => 'يرجى إيقاف الخادم قبل تغيير الإعدادات';

  @override
  String get msgfca29cb3 => 'تغيير المنفذ';

  @override
  String get msg8a0b5bf5 => 'رقم المنفذ غير صالح';

  @override
  String get msg3bce2199 => 'تعيين اسم المستخدم';

  @override
  String get msg0b62b5ce => 'اسم المستخدم لا يمكن أن يكون فارغاً';

  @override
  String get ftp2 => 'خادم FTP';

  @override
  String get msg5ab96a6d => 'يرجى إيقاف الخادم قبل تعديل الإعدادات';

  @override
  String get msgc400f106 => 'تغيير الدليل';

  @override
  String get msgb5eb59fc => 'تعيين المستخدم';

  @override
  String get msg70c53afb => 'وصول مجهول';

  @override
  String get msg8e2021aa => 'إنشاء اختصار';

  @override
  String get msgd70e9bdf => 'غير نشط';

  @override
  String get msg7ae644e4 => 'حالة الشبكة';

  @override
  String get msg5d57821d => 'عنوان الخادم';

  @override
  String get msgfefea1b3 => 'الدليل الرئيسي';

  @override
  String get msg124d9054 => 'إظهار الملفات المخفية';

  @override
  String get tlsftp => 'اتصال FTP آمن يعتمد على TLS صريح';

  @override
  String get msg1f4c1042 => 'مجلد';

  @override
  String get msgf2ef53c0 => 'البحث في هذا المجلد...';

  @override
  String get msgfff96ede => 'إجراءات إضافية';

  @override
  String get msg88e45bb8 => 'البحث في التخزين الخاص بك';

  @override
  String query(Object _query) {
    return 'لم يتم العثور على نتائج لـ \"$_query\"';
  }

  @override
  String get msge109d1ea => 'تم تحديث لوحة التحكم بنجاح';

  @override
  String get msg05cea075 => 'اضغط مرة أخرى للخروج من التطبيق';

  @override
  String get msg7498c202 => 'الخروج من التطبيق';

  @override
  String get msg03247b17 =>
      'هل أنت متأكد أنك تريد الخروج؟ اضغط للخلف مرة أخرى أو اضغط خروج لإغلاق التطبيق.';

  @override
  String get msg354c1c9a => 'تحديث لوحة التحكم';

  @override
  String get msg19021d08 => 'فئات سريعة مخصصة';

  @override
  String get html => 'معاينة HTML';

  @override
  String get msgfba1f416 => 'أدخل اسم المجلد';

  @override
  String get msg33b0b21c => 'اختيار مجلد';

  @override
  String get msgff3200cc => 'مسح التحديد';

  @override
  String get msg4614630a => 'المجلد فارغ';

  @override
  String get msg5dc1fa7b => 'استخدام هذا المجلد';

  @override
  String get selectStorageDrive => 'اختر محرك التخزين';

  @override
  String get markdown => 'معاينة Markdown';

  @override
  String get items => 'عناصر';

  @override
  String count1(Object count) {
    return 'هل أنت متأكد أنك تريد حذف $count عنصر محدد؟';
  }

  @override
  String count2(Object count) {
    return 'تم حذف $count عنصر بنجاح';
  }

  @override
  String pastedcountdestdir(Object destDir, Object pastedCount) {
    return 'تم لصق $pastedCount عنصر في $destDir';
  }

  @override
  String get msgfadbb0bc => 'لا توجد ملفات للمشاركة.';

  @override
  String get msg3ad97542 => 'لم يتم العثور على ملفات فعلية لإعادة التسمية';

  @override
  String get msg1303e638 => 'وقت التعديل';

  @override
  String get prop_created => 'وقت الإنشاء';

  @override
  String get msg5bab3781 => 'معلومات الوسائط';

  @override
  String get msg880a18f3 => 'العناصر المحددة';

  @override
  String get msgea9ecb93 => 'الحجم الإجمالي';

  @override
  String get msg5556baa3 => 'اضغط مطولاً للفتح باستخدام';

  @override
  String get msg631cd220 => 'تأكيد الحذف';

  @override
  String name(Object name) {
    return 'تم حذف $name';
  }

  @override
  String get msgcd8264f1 => 'تحديد الموقع';

  @override
  String get msg2a4cfb07 => 'فتح باستخدام';

  @override
  String get msg8bf52387 => 'الملف غير موجود أو لا يمكن مشاركته.';

  @override
  String get msg419be096 => 'اللصق هنا';

  @override
  String get msg5093bc80 => 'الأحدث أولاً';

  @override
  String get msgbc74b5a8 => 'حسب التاريخ';

  @override
  String get msgef7ae768 => 'الأحدث أولاً (مجمعة حسب الشهر)';

  @override
  String get msgb8140039 => 'الأقدم أولاً (مجمعة حسب الشهر)';

  @override
  String ui_month_group_header(int year, int month) {
    return '$month/$year';
  }

  @override
  String get msg424a0110 => 'تاريخ غير معروف';

  @override
  String get msgb19671d6 => 'جميع العناصر';

  @override
  String get msg11fea612 => 'التاريخ والوقت';

  @override
  String get msg12e86877 => 'حجم الملف / عدد العناصر';

  @override
  String get msg7908038f => 'لا شيء / مخفي';

  @override
  String get msg9136d4dc => 'عدم إظهار معلومات إضافية على اليمين';

  @override
  String get msg84986f91 => 'إظهار تاريخ ووقت آخر تعديل';

  @override
  String get msgfc000737 => 'الملفات تعرض الحجم، المجلدات تعرض عدد العناصر';

  @override
  String get msg83de16cc => 'اختر نمط المعلومات النهائية';

  @override
  String get msgaa2a18a1 =>
      'اختر ما يتم عرضه على الجانب الأيمن من الملفات والمجلدات عندما تكون زر الإجراءات ذات النقاط الثلاث مخفياً.';

  @override
  String get msg26e4c5d6 => 'إظهار شريط العنوان';

  @override
  String get windows1 =>
      'إظهار شريط تنقل (فتات الخبز) للمسار الحالي في أعلى قائمة الملفات؛ اضغط على أي جزء للانتقال إلى ذلك المجلد';

  @override
  String get msg74e86197 =>
      'فتح اختصارات الصور/الفيديو مباشرة في العرض المفضل للمجلد (المعرض)';

  @override
  String get msga1fbf3c6 => 'إخفاء شريط التنقل في Android';

  @override
  String get msg02dddc02 =>
      'إخفاء شريط التنقل السفلي لتعظيم مساحة الشاشة (اسحب لأعلى للعرض)';

  @override
  String get msg50923c95 => 'مسح جميع ارتباطات \'فتح باستخدام\' المحفوظة';

  @override
  String get msg6fdc09ac => 'تخطي مربع حوار \'فتح باستخدام\'';

  @override
  String get msg0a4b0442 =>
      'تخطي مربع حوار اختيار التطبيق، فتح الملفات مباشرة بالعارض الافتراضي';

  @override
  String get msge1157984 => 'اختر البدء في صفحة الفئات أو التصفح';

  @override
  String get msgae1854a2 =>
      'اسحب بإصبعين لليسار أو اليمين لتبديل صفحة التصنيف أو التصفح أو فتح الدرج';

  @override
  String get msg11b1ec65 =>
      'إظهار شريط الإجراءات في صفحة التصفح (للخلف، للأمام، جديد، تكرار علامة التبويب، للأعلى)';

  @override
  String get msg7e7765b6 =>
      'إظهار الملفات والمجلدات النظامية التي تبدأ بنقطة(.)؛ ينطبق أيضًا على صفحات الفئات';

  @override
  String get msg86f3d70f => 'إظهار رؤوس عدد المجلدات والملفات';

  @override
  String get msg40e9c325 =>
      'إظهار إجمالي عدد المجلدات والملفات تحت رأس التخزين';

  @override
  String get ampm24 =>
      'التبديل بين تنسيق الوقت 12 ساعة (ص/م) و 24 ساعة في القائمة';

  @override
  String get msg25ee6612 => 'إخفاء الوقت والتاريخ في القائمة';

  @override
  String get msg337359a6 =>
      'إخفاء تاريخ ووقت التعديل بالكامل للملفات والمجلدات';

  @override
  String get msga517863e => 'حساب وعرض إجمالي عدد الملفات والمجلدات في الدليل';

  @override
  String get msg59a24fcb =>
      'حساب وعرض إجمالي حجم جميع الملفات في الدليل (قد يؤثر على أداء القائمة)';

  @override
  String get msg309e2a28 => 'عرض شريط التنقل في الأعلى أو الأسفل';

  @override
  String get msge34c23ff => 'الأعلى';

  @override
  String get msg3341e3ed => 'شريط التنقل معروض في أعلى الصفحة';

  @override
  String get msg8c414b06 => 'الأسفل';

  @override
  String get msg5d2c8e7f => 'شريط التنقل معروض في أسفل الصفحة';

  @override
  String get msg9b7639ac =>
      'إظهار الأيقونات فقط في شريط إجراءات التحديد في صفحات التصفح والوسائط';

  @override
  String get msgdd69671b => 'وميض قصير والتمرير إلى المجلد المغادور عند الرجوع';

  @override
  String get msg57736228 =>
      'إظهار صور مصغرة فعلية للصور والفيديو بدلاً من أيقونات الملفات العامة';

  @override
  String get msg1eda8a50 =>
      'السماح بأسماء الملفات بالالتفاف إلى 3 أسطر بدلاً من القطع';

  @override
  String get msgc7196afd =>
      'إخفاء زر القائمة ذات النقاط الثلاث بجانب المجلدات والملفات';

  @override
  String get msgad54815d =>
      'اضغط مطولاً واسحب الملفات: نقل داخل وحدة التخزين نفسها، نسخ بين وحدات التخزين';

  @override
  String get msg5dff8f2d =>
      'إظهار نافذة خيارات النسخ أو النقل عند إفلات الملفات';

  @override
  String get msg4b0a7063 =>
      'السماح بفتح مجلدات متعددة في علامات تبويب منفصلة للتنقل السريع';

  @override
  String get msgf04ac00d => 'تصفح دليلين جنباً إلى جنب ونقل الملفات بسهولة';

  @override
  String get msgd1591ba4 => 'فتح آخر مجلد تم تصفحه عند بدء التطبيق';

  @override
  String get msg25792550 =>
      'نقل الملفات والمجلدات المحذوفة إلى سلة محذوفات مخفية بدلاً من الحذف الدائم';

  @override
  String get msg1b9633fe => 'لون السمة / السمة الديناميكية';

  @override
  String get msg64db4c2d => 'نمط أيقونة المجلد';

  @override
  String get msgece44aa5 => 'نمط زر القائمة الجانبية للتطبيق';

  @override
  String get amoled1 => 'وضع الأسود النقي AMOLED';

  @override
  String get amoled2 =>
      'استخدام خلفية سوداء نقية لشاشات AMOLED في الوضع الداكن';

  @override
  String get msg5228b59f => 'طباعة التطبيق / الخط';

  @override
  String get msge7d18d73 => 'اختصارات مخصصة';

  @override
  String get msg036fe6a4 => 'إعادة ترتيب وتبديل ظهور عناصر الفئات السريعة';

  @override
  String get msgead3e5c5 => 'البحث في الإعدادات...';

  @override
  String get msg2590095f => 'فئات الإعدادات';

  @override
  String get msgfdae44c3 => 'عام وسلوك';

  @override
  String get msgeae34685 =>
      'الشاشة الافتراضية وعناصر التحكم في التنقل والاختصارات';

  @override
  String get msg91b228b8 => 'السمة وأيقونة التطبيق ونمط المجلد والطباعة';

  @override
  String get msgad6e8bb8 => 'خيارات متصفح الملفات';

  @override
  String get msg8ddc4963 =>
      'شريط العنوان والملفات المخفية وعلامات التبويب والسحب والإفلات';

  @override
  String get msg45db4e2a => 'حجم المجلد والعدد وتنسيق التاريخ/الوقت';

  @override
  String get msg09ca4d86 => 'عرض المعرض الافتراضي ومعاينة الصور المصغرة';

  @override
  String get msgeb3693fb => 'تكوين إجراءات الفتح والعارض الافتراضي';

  @override
  String get msg3a6a39ae => 'مفتاح سلة المحذوفات ومدة الحذف التلقائي';

  @override
  String get msg9edfaff3 => 'نسخ احتياطي أو استعادة جميع إعدادات التطبيق';

  @override
  String get msg99c9cc56 => 'حاول البحث بكلمات مفتاحية أخرى';

  @override
  String get msga432d127 => 'الصفحة الرئيسية الافتراضية';

  @override
  String get msg226fc6ae => 'صفحة الفئات';

  @override
  String get msgd48a082d => 'السحب بإصبعين لتبديل الصفحات';

  @override
  String get msgaac01f32 => 'السحب بإصبع واحد';

  @override
  String get msg59c7debc => 'تذكر آخر مجلد مفتوح';

  @override
  String get msgce732d8a =>
      'إخفاء التسميات النصية في الشريط السفلي (الرئيسي/التصفح) لمظهر أنظف وأكثر إحكاماً';

  @override
  String get msg1cfeaace => 'متصفح الملفات والتنقل';

  @override
  String get msgd33e3082 => 'تمييز المجلد المغادور';

  @override
  String get msga4333788 => 'الوسائط والإجراءات الافتراضية';

  @override
  String get msg20c87c8e => 'العرض المفضل للمعرض الافتراضي';

  @override
  String get msg72b1f919 => 'تم إعادة تعيين جميع اختيارات العارض الافتراضي';

  @override
  String get msge99f4762 => 'تمكين سلة المحذوفات';

  @override
  String get msg2c8a394a => 'صفحة التصفح';

  @override
  String get msg2c3c5a35 => 'شكل الأيقونة';

  @override
  String get msg267fcd86 => 'كل 3 أيام';

  @override
  String get msg9104c0c5 => 'كل أسبوعين';

  @override
  String days(Object days) {
    return 'كل $days أيام';
  }

  @override
  String get msg673ad9d4 => 'تم مسح ذاكرة التخزين المؤقت للخادم البعيد';

  @override
  String get msgd9f142c4 => 'مسح تلقائي لذاكرة التخزين المؤقت';

  @override
  String get msg5472ef41 =>
      'مسح الملفات المخزنة مؤقتاً المنزلة من الخوادم الشبكية فوراً';

  @override
  String get msgac7687d9 =>
      'تصفح دليل ملفات ذاكرة التخزين المؤقت للخادم البعيد';

  @override
  String get msg_remote_thumb_cache => 'مصغرات الوسائط البعيدة';

  @override
  String get msg_zip_thumb_cache => 'مصغرات عناصر الأرشيف';

  @override
  String get msg_temp_download_cache => 'تنزيلات مؤقتة';

  @override
  String get msg_public_cache_dir => 'دليل تشخيص التخزين العام';

  @override
  String get msg_cache_dir_private_hint =>
      'يتم استرداد ذاكرة التخزين المؤقت الخاصة بالتطبيق تلقائيًا بواسطة النظام عند انخفاض مساحة التخزين. انقر «مسح الآن» لمسح جميع ذاكرات التخزين المؤقت وإعادة إنشائها.';

  @override
  String get msg225f6249 =>
      'إظهار معاينات الصور المصغرة للصور والفيديو على الخوادم الشبكية';

  @override
  String get materialyou => 'Material You (لون ديناميكي للخلفية)';

  @override
  String get msg05cff3ad => 'برتقالي نابض';

  @override
  String get msg5ed35657 => 'أرجواني ملكي';

  @override
  String get msge74a7283 => 'ذهبي عنبري';

  @override
  String get msg3904ba87 => 'وردي سيبراني';

  @override
  String get msgd58d230a => 'أزرق ياقوتي';

  @override
  String get msg508b005e => 'أخضر ليموني';

  @override
  String get msgefdde083 => 'خوخي غروب';

  @override
  String get msg628e73a9 => 'أزرق افتراضي (الأزرق المميز)';

  @override
  String get msg8244d240 => 'كلاسيكي مصمت';

  @override
  String get msgf08d9b15 => 'مستدير حديث';

  @override
  String get msge5fba3dd => 'نجمة خاصة';

  @override
  String get msgfe4254dc => 'شظية مستند';

  @override
  String get msg84719fd5 => 'حد أدنى';

  @override
  String get zenfile4 => 'حد المتقطع';

  @override
  String get vuesax => 'شبكة الفئات / شبكة Vuesax';

  @override
  String get msg5dc988f4 => 'قائمة هامبرغر / قائمة كلاسيكية';

  @override
  String get msgd06ba04f => 'تعبيري M3 1';

  @override
  String get msg5090469e => 'تعبيري M3 2';

  @override
  String get d => 'تعبيري M3 3';

  @override
  String get msg67836b24 => 'بسيط';

  @override
  String get msgf08c8dc4 => 'زجاجي';

  @override
  String get msgdesign6 => 'سايبربانك';

  @override
  String get msgdesign7 => 'نيومورفيزم';

  @override
  String get msgdesign8 => 'كلاسيكي 2';

  @override
  String get msgdesign9 => 'كلاسيكي 3';

  @override
  String get msgdesign10 => 'تصميم المستخدم 1';

  @override
  String get msgdesign11 => 'تصميم المستخدم 2';

  @override
  String get msg7372dc9f => 'أيقونة مخصصة';

  @override
  String get msg3004e40a => 'الشعار الافتراضي (Zen الطبيعي)';

  @override
  String get msgc540e940 => 'مصفوفة نقطية و Sans Serif';

  @override
  String get msg00ea5776 => 'Ofit Sans Serif حديث';

  @override
  String get msg7bdbfaa5 => 'Jienao Tech أحادي المسافة';

  @override
  String get msgdcb4082d => 'Mont Urban Sans Serif';

  @override
  String get msg9d7001d9 => 'خط مخصص مستورد';

  @override
  String get msgc2f5e9e4 => 'المميز الافتراضي';

  @override
  String get msg6a7c758f => 'أبداً (تعطيل الحذف التلقائي)';

  @override
  String days1(Object days) {
    return 'بعد $days أيام';
  }

  @override
  String get msgfe76ae54 => 'اختر الصفحة الافتراضية عند تشغيل التطبيق';

  @override
  String get msg8af2412a => 'إظهار صفحة الفئات السريعة عند البدء';

  @override
  String get msg245c3258 => 'إظهار صفحة تصفح الملفات عند البدء';

  @override
  String get msg4439669d =>
      'اسحب بإصبعين لليسار أو اليمين لتبديل صفحة التصنيف أو التصفح أو فتح الدرج';

  @override
  String get msg46978666 =>
      'السحب بإصبع واحد لتبديل صفحة الفئات/التصفح أو فتح القائمة الجانبية';

  @override
  String get msgbc9bf336 => 'السحب بإصبعين';

  @override
  String get msg563871d3 =>
      'السحب بإصبعين لتبديل صفحة الفئات/التصفح أو فتح القائمة الجانبية';

  @override
  String get msgca71ac0c => 'اختر لون السمة';

  @override
  String get msg732630c1 => 'اختر نمط أيقونة المجلد';

  @override
  String get msgf9224d98 => 'اختر نمط زر القائمة الجانبية';

  @override
  String get msgc337ecfa => 'اختر شكل أيقونة الفئة';

  @override
  String get msgf18bc3d9 => 'أيقونة مشغل التطبيقات';

  @override
  String get logo =>
      'اختر شعاراً مخصصاً لأيقونة مشغل التطبيقات. قد يستغرق بعض المشغلات بضع ثوانٍ للتحديث.';

  @override
  String get msg64a6476a => 'الافتراضي';

  @override
  String get app_icon_classic2 => 'كلاسيكي 2';

  @override
  String get app_icon_classic3 => 'كلاسيكي ذهبي';

  @override
  String get app_icon_cyberpunk => 'سايبربانك';

  @override
  String get app_icon_glassmorphism => 'زجاجي';

  @override
  String get app_icon_m3_expressive => 'M3 تعبيري';

  @override
  String get app_icon_minimal_flat => 'مسطح بسيط';

  @override
  String get app_icon_neumorphism => 'نيومورفيزم';

  @override
  String get app_icon_classic4 => 'كلاسيكي 4';

  @override
  String get app_icon_3d_gradient => 'تدرج ثلاثي الأبعاد';

  @override
  String get app_icon_glossy_blue => 'أزرق لامع';

  @override
  String get app_icon_paper_gray => 'رمادي فاتح';

  @override
  String get app_icon_metal_frost => 'معدن مصنفر';

  @override
  String get app_icon_blue_folder => 'مجلد أزرق';

  @override
  String get app_icon_blue_gold => 'أزرق داكن ذهبي';

  @override
  String get app_icon_blue_folder_white => 'مجلد أزرق وأبيض';

  @override
  String get app_icon_blue_folder_gradient => 'مجلد أزرق متدرج';

  @override
  String get app_icon_deep_blue_gold => 'مجلد أزرق داكن وذهبي';

  @override
  String get app_icon_sunset_zf => 'بنفسجي الغروب';

  @override
  String title(Object title) {
    return 'تم تغيير أيقونة التطبيق إلى $title';
  }

  @override
  String get msgad76161f => 'اختر أيقونة مخصصة';

  @override
  String get pngjpgwebp => 'يرجى اختيار ملف صورة (PNG/JPG/WEBP)';

  @override
  String get msgb06c5c34 => 'تم تطبيق الأيقونة المخصصة';

  @override
  String e12(Object e) {
    return 'فشل تطبيق الأيقونة المخصصة: $e';
  }

  @override
  String get msg375c9eb8 => 'نمط هندسي بسيط خام';

  @override
  String get msg817e321b => 'عنوان مصفوفة نقطية رجوي عالي التقنية + نص نظيف';

  @override
  String get msg3c2a24cc => 'جمالية هندسية فائقة النعومة والبساطة والفخامة';

  @override
  String get msg978f8d11 => 'نمط أحادي المسافة للمطورين نظيف ومستقبلي';

  @override
  String get msg93b657aa => 'طباعة جريئة وحديثة وجذابة';

  @override
  String get msg9db40ad6 => 'ملف الخط المخصص المحمل الخاص بك';

  @override
  String get zenfile5 =>
      'اختر خطاً جميلاً لتخصيص المظهر البصري العام لـ ZenFile';

  @override
  String get msg7372efa5 => 'استبدال ملف الخط المخصص';

  @override
  String get msg3186839b => 'فشل تحميل ملف الخط المحدد.';

  @override
  String get opentypeotftruetypettf =>
      'يرجى اختيار ملف خط OpenType (.otf) أو TrueType (.ttf) صالح.';

  @override
  String get msgcf42dedc => 'إزالة الخط المخصص';

  @override
  String get msg2b9abfaa => 'تم إزالة الخط المخصص.';

  @override
  String get msgfdef8c23 => '7 أيام';

  @override
  String get msg25436ba3 => '15 يوماً';

  @override
  String get msg85e7f60c => '30 يوماً (موصى به)';

  @override
  String get msgd61e706f => 'أبداً (مسح يدوي)';

  @override
  String get msgf0ef894a => 'مدة الحذف التلقائي لسلة المحذوفات';

  @override
  String get msg1200d6b7 =>
      'سيتم حذف العناصر في سلة المحذوفات بشكل دائم بعد هذه المدة.';

  @override
  String get msg432fbb31 => 'حذف الاتصال';

  @override
  String msgdeleteconn(Object name) {
    return 'هل أنت متأكد أنك تريد حذف \"$name\"؟';
  }

  @override
  String get msg3358aa10 => 'إضافة اتصال';

  @override
  String get msgc9c900d0 => 'لا توجد اتصالات بعيدة بعد';

  @override
  String get ftpsftpwebdavsmb1 => 'إضافة اتصال FTP أو SFTP أو WebDav أو SMB';

  @override
  String e13(Object e) {
    return 'فشل الاتصال: $e';
  }

  @override
  String get msgb5bc0bf1 => 'جارٍ تحليل عنوان المضيف...';

  @override
  String get msgc3d4e5f6 => 'جارٍ التحقق من حالة المنفذ...';

  @override
  String get msg3005ba4d => 'جارٍ التحقق من بيانات الاعتماد...';

  @override
  String get msgab36a8c6 => 'جارٍ تركيب وحدة التخزين...';

  @override
  String name1(Object name) {
    return 'تمت إضافة \"$name\" بنجاح!';
  }

  @override
  String connectedtype(Object name) {
    return 'تم الاتصال بـ \"$name\" بنجاح!';
  }

  @override
  String get msgdf434415 => 'تطبيق النظام معطل';

  @override
  String get documentsui =>
      'جهازك لا يحتوي على تطبيق النظام الافتراضي للملفات/المستندات (DocumentsUI) مفعل،';

  @override
  String get androidnn => 'هذا مطلوب لنظام Android لاختيار وتركيب الأدلة.\n\n';

  @override
  String get saf_enable_docs => 'أو قم بتمكينه لاستخدام ميزة مجلد SAF.';

  @override
  String get msgb2af4e30 =>
      'يرجى التحقق مما إذا كان تطبيق النظام \'الملفات\' أو \'المستندات\' معطلاً في إعدادات الجهاز،';

  @override
  String safe(Object e) {
    return 'فشل طلب مجلد SAF: $e';
  }

  @override
  String get msg65c7ecb6 => 'يرجى إدخال اسم الاتصال';

  @override
  String get msg69e3963c => 'يرجى إدخال عنوان الخادم/اسم المضيف';

  @override
  String get msgce1ec2ce => 'اتصال بعيد';

  @override
  String get msg25557d1f => 'بروتوكول نقل الملفات القياسي';

  @override
  String get ssh => 'خادم نقل الملفات الآمن عبر SSH';

  @override
  String get http => 'HTTP Web Distributed Authoring';

  @override
  String get androidsd =>
      'إطار الوصول إلى تخزين Android (بطاقة SD / التخزين الخارجي)';

  @override
  String get msg8486035b => 'اختر خدمة الشبكة';

  @override
  String get naszenfile =>
      'تركيب خادم بعيد أو مشاركة NAS كقرص ديناميكي في قائمة تخزين ZenFile.';

  @override
  String selectedtype(Object _selectedType) {
    return 'إعدادات $_selectedType';
  }

  @override
  String get msg5c808d9a =>
      'أدخل تفاصيل الاتصال لربط وحدة التخزين الشبكية هذه.';

  @override
  String get nas => 'مثال: NAS المكتب، مشاركة المنزل';

  @override
  String get dav => 'مثال: 192.168.1.100 أو 192.168.1.100/dav';

  @override
  String get naslocal => 'مثال: 192.168.1.100 أو nas.local';

  @override
  String get dav1 => 'مثال: /dav أو /';

  @override
  String get anonymousadmin => 'مثال: anonymous أو admin';

  @override
  String get msgeec70cd2 => 'كلمة المرور (اختياري)';

  @override
  String get msgf1fa9d44 => 'جارٍ إنشاء نقطة التركيب...';

  @override
  String selectedtype1(Object _selectedType) {
    return 'يرجى الانتظار، نحن نقوم بإنشاء اتصال موثوق بخادم $_selectedType.';
  }

  @override
  String e14(Object e) {
    return 'خطأ في استعادة العنصر: $e';
  }

  @override
  String e15(Object e) {
    return 'خطأ في حذف العنصر: $e';
  }

  @override
  String get msg62187f1b =>
      'هل أنت متأكد أنك تريد حذف جميع العناصر في سلة المحذوفات بشكل دائم؟ هذا الإجراء لا يمكن التراجع عنه.';

  @override
  String get msg8cd6bc18 => 'تفريغ سلة المحذوفات';

  @override
  String get msga4dfc0c6 => 'تم تفريغ سلة المحذوفات بنجاح';

  @override
  String get msg07d80ac5 => 'البحث عن الملفات المحذوفة...';

  @override
  String get msg96d2b75f => 'حذف بشكل دائم';

  @override
  String get msg0d824a24 => 'سلة المحذوفات فارغة';

  @override
  String get msg4c478216 => 'الموقع الأصلي';

  @override
  String get msgc44a57b6 => 'جارٍ تنزيل النص...';

  @override
  String get msgd6d8292d => 'جارٍ تخزين الوسائط مؤقتاً...';

  @override
  String e16(Object e) {
    return 'فشل التنزيل: $e';
  }

  @override
  String get msg66d723c5 =>
      'انتهت مهلة التخزين المؤقت، يرجى التحقق من اتصال الشبكة';

  @override
  String get msg53082c55 => 'لا يمكن اللصق في نفس الموقع';

  @override
  String get msg108feeed => 'جارٍ النسخ...';

  @override
  String get msg2d4b44ec => 'تم لصق العناصر بنجاح';

  @override
  String filenamee(Object e, Object fileName) {
    return 'فشل رفع \"$fileName\": $e';
  }

  @override
  String newname(Object newName) {
    return 'تمت إعادة التسمية إلى \"$newName\"';
  }

  @override
  String get msg4b342999 => 'حذف عنصر';

  @override
  String e17(Object e) {
    return 'فشل الحذف: $e';
  }

  @override
  String get msg79d7fef7 => 'مجلد بعيد جديد';

  @override
  String get msga98473f2 => 'اسم المجلد';

  @override
  String e18(Object e) {
    return 'فشل إنشاء المجلد: $e';
  }

  @override
  String get msg5ca05a9b => 'الدليل البعيد';

  @override
  String get msga636c09d => 'النسخ إلى الجهاز المحلي';

  @override
  String get msga4c461a4 => 'تنزيل الملف إلى الحافظة المحلية';

  @override
  String get msg425502fa => 'تنزيل والحذف من الخادم';

  @override
  String get msgc2b9f4b9 => 'الدليل الجذري';

  @override
  String get msg2f7cd487 => 'رفع الحافظة المحلية إلى الخادم';

  @override
  String get msg905c34fa => 'لصق الحافظة البعيدة';

  @override
  String get msg8439c155 => 'تم قطع الاتصال';

  @override
  String get msgda43df27 => 'إعادة محاولة الاتصال';

  @override
  String get msga21f6ab1 => 'دليل فارغ';

  @override
  String get msge1c538b8 => 'رفع محتوى الحافظة هنا';

  @override
  String e19(Object e) {
    return 'فشل التنزيل: $e';
  }

  @override
  String get msg50eaf94d => 'تأكيد الحذف';

  @override
  String get msgcb0da17b => 'جارٍ الحذف...';

  @override
  String get msg4805c385 => 'إدارة التطبيقات';

  @override
  String get msg93bc1f09 => 'تحديث القائمة';

  @override
  String get msg32e490fe => 'تطبيقات المستخدم المثبتة';

  @override
  String get apk2 => 'ملفات APK المحفوظة احتياطياً';

  @override
  String get msg8936ded6 => 'البحث عن اسم الحزمة أو اسم التطبيق...';

  @override
  String get msgd8b3fc58 => 'فرز حسب الحجم';

  @override
  String get msgbe1399f0 => 'فرز أبجدياً';

  @override
  String get msg9ad67f11 => 'فرز حسب تاريخ النسخ الاحتياطي';

  @override
  String get msgb0681bd4 => 'حساب دقيق للتخزين';

  @override
  String get msg34cd846c => 'منح إذن الوصول إلى الاستخدام';

  @override
  String get msga22ddaae => 'تحليل التخزين';

  @override
  String get msgaae779d4 => 'إعادة مسح التخزين';

  @override
  String get msg7ae97495 => 'جارٍ مسح تخزين الجهاز';

  @override
  String get msga5e5bf71 => 'إجمالي التخزين';

  @override
  String get msg652be256 => 'التفصيل حسب الفئات';

  @override
  String get msgb1a2c3d4 => 'Initializing...';

  @override
  String get msgc2d3e4f5 => 'Reading system memory...';

  @override
  String get msgd3e4f5a6 => 'Calculating app storage...';

  @override
  String get msge4f5a6b7 =>
      'Analyzing files, categorizing assets, and reading installed apps space...';

  @override
  String msgf5a6b7c8(Object size) {
    return '$size free';
  }

  @override
  String msga6b7c8d9(Object size, Object percent) {
    return '$size used ($percent%)';
  }

  @override
  String msgb7c8d9e0(Object percent) {
    return '$percent% of total storage';
  }

  @override
  String get msgc8d9e0f1 => 'System / Other';

  @override
  String ui_drag_archive_created(Object name) {
    return 'Archive \"$name\" created successfully';
  }

  @override
  String ui_drag_archive_failed(Object error) {
    return 'Failed to create archive: $error';
  }

  @override
  String get ui_backup_success =>
      'تم حفظ الإعدادات في ZenFile/Backups/Settings/';

  @override
  String ui_backup_failed(Object error) {
    return 'فشل النسخ الاحتياطي: $error';
  }

  @override
  String get ui_restore_invalid_file =>
      'يرجى تحديد ملف نسخ احتياطي للإعدادات .json صالح';

  @override
  String get ui_restore_success => 'تمت استعادة الإعدادات بنجاح!';

  @override
  String ui_restore_failed(Object error) {
    return 'فشل الاستعادة: $error';
  }

  @override
  String get msgeb3d7d70 => 'إلغاء تثبيت التطبيق';

  @override
  String get msg6eb319a1 => 'جارٍ النسخ الاحتياطي للتطبيق المحدد...';

  @override
  String get msg7fbfdce6 => 'لم يتم العثور على تطبيقات';

  @override
  String get msg753cdb55 => 'تشغيل التطبيق';

  @override
  String get apk3 => 'استخراج APK';

  @override
  String get apk4 => 'جارٍ استخراج APK…';

  @override
  String get apk5 => 'فشل استخراج APK';

  @override
  String get apk6 => 'مشاركة ملف APK';

  @override
  String get copy_package_name => 'نسخ اسم الحزمة';

  @override
  String get msga0b18169 => 'مشاركة ملف النسخ الاحتياطي';

  @override
  String get msgb443cd06 => 'حذف ملف النسخ الاحتياطي';

  @override
  String e20(Object e) {
    return 'خطأ في تحميل الملف: $e';
  }

  @override
  String get ui_text_editor_unopenable =>
      'الملف كبير جدًا أو يحتوي على بيانات ثنائية ولا يمكن فتحه في محرر النصوص. افتحه بطريقة أخرى.';

  @override
  String get msg24c6ab0f => 'تم حفظ الملف بنجاح';

  @override
  String count3(Object count) {
    return 'تم استبدال $count تكرار';
  }

  @override
  String get msgffb01e5b => 'نص عادي';

  @override
  String get msg7902d9c0 => 'اختر الصيغة';

  @override
  String get msgc856a077 => 'بحث / استبدال';

  @override
  String get msg7f2c95cd => 'حفظ الملف';

  @override
  String get msg084e9388 => 'إلغاء قفل التكبير';

  @override
  String get msgf387265a => 'التفاف النص: تشغيل';

  @override
  String get msg1045ba75 => 'التفاف النص: إيقاف';

  @override
  String get msg96f0ad7d => 'قفل التحرير: تشغيل';

  @override
  String get msg349ab61d => 'قفل التحرير: إيقاف';

  @override
  String get msg0cee3cd1 => 'إخفاء أرقام الأسطر';

  @override
  String selectedlanguage(Object _selectedLanguage) {
    return 'الصيغة ($_selectedLanguage)';
  }

  @override
  String get msg0dac421f => 'استبدال بـ...';

  @override
  String get msg52709ae1 => 'استبدال الكل';

  @override
  String get msg4ecba8f6 => 'Tab';

  @override
  String e21(Object e) {
    return 'خطأ في تحميل الخزنة: $e';
  }

  @override
  String get msg4828116a => 'الملفات المخفية';

  @override
  String get msg3bf31dfe => 'أدخل كلمة المرور للفتح';

  @override
  String get pin => 'أدخل رقم التعريف الشخصي لفتح المحفظة';

  @override
  String get pin1 => 'عيّن رقم التعريف الشخصي المكون من 4 أرقام للمحفظة';

  @override
  String get pin2 => 'أكد رقم التعريف الشخصي المكون من 4 أرقام';

  @override
  String get msgbb590f19 => 'الخزنة الخاصة';

  @override
  String get msgaa43fa46 => 'مسح الكل';

  @override
  String get msgc16eed0e => 'سرعة التشغيل';

  @override
  String get msg8f106217 => 'قفل عناصر التحكم';

  @override
  String get msg1f41f25d => 'وضع التكرار';

  @override
  String get msg4d2abc8c => 'تم نسخ مسار الوسائط إلى الحافظة.';

  @override
  String get http1 => 'تم إيقاف خادم مشاركة HTTP المحلي.';

  @override
  String get msg2904d894 => 'جارٍ إنشاء وكيل آمن...';

  @override
  String get msga1b2c3d4 => 'العودة إلى المجلد الأصل';

  @override
  String get msga1b2c3d5 => 'كيفية إعداد Shizuku؟';

  @override
  String get msga1b2c3d6 => 'يلزم إذن التخزين';

  @override
  String get msga1b2c3d7 => 'منح الإذن';

  @override
  String get msg_media_only_permission_title => 'صلاحية ملفات الوسائط فقط';

  @override
  String get msg_media_only_permission_desc =>
      'تم منح حق الوصول إلى ملفات الوسائط فقط حاليًا. لن يتمكن مدير الملفات من استخدام وظائف إعادة التسمية والقص والحذف وغيرها بشكل صحيح. يرجى منح \"الوصول إلى جميع الملفات\" للحصول على الوظائف الكاملة.';

  @override
  String get msg_grant_full_storage_permission => 'منح وصول التخزين الكامل';

  @override
  String get msg_permission_request_title => '授权请求';

  @override
  String get msg_permission_request_desc =>
      '为了访问您设备上的文件，您需要手动为 ZenFile 授予[所有文件访问]权限，点击确定后进入设置界面，选择[ZenFile]并开启授权。';

  @override
  String get ui_open_settings => 'فتح الإعدادات';

  @override
  String get ui_open_settings_desc =>
      'تم رفض إذن التخزين بشكل دائم. يرجى الذهاب إلى إعدادات النظام لمنح إذن إدارة الملفات يدوياً.';

  @override
  String get msg2c146598 =>
      'نفق الإنترنت السحابي متصل! تم تفعيل الرابط المؤقت.';

  @override
  String get msg4a5d26f4 => 'تم نسخ الرابط إلى الحافظة!';

  @override
  String type(Object type) {
    return 'امسح بجهاز آخر لفتح $type فوراً.';
  }

  @override
  String get msgc8390d74 => 'مركز مشاركة الويب';

  @override
  String get msg5345cdce => 'رابط مشاركة الإنترنت';

  @override
  String get http2 => 'خادم مشاركة HTTP المحلي';

  @override
  String get wifi =>
      'السماح للأجهزة الأخرى على نفس شبكة Wi-Fi بالوصول وعرض وبث ملفاتك عبر متصفح الويب.';

  @override
  String get msg73c512df => 'الخادم متصل ويبث';

  @override
  String get url1 => 'نسخ الرابط';

  @override
  String get msg22b03c02 => 'رمز QR';

  @override
  String sharedir(Object shareDir) {
    return 'دليل المشاركة: $shareDir';
  }

  @override
  String get msge6a29aa4 => 'الخادم غير نشط';

  @override
  String get wifi1 =>
      'يرجى التأكد من أن الأجهزة الأخرى على نفس شبكة Wi-Fi، ثم ابدأ الخادم.';

  @override
  String get msg974465c1 => 'بدء خادم الويب';

  @override
  String get msg27d5bd3c =>
      'إنشاء رابط نفق عام مؤقت آمن. شارك هذا الرابط مع أي شخص في أي مكان على الإنترنت لتنزيل الملفات بسرعة عالية، بغض النظر عن حجم الملف.';

  @override
  String get msg66a09a42 => 'رابط مشاركة مؤقت (صالح لمدة 24 ساعة):';

  @override
  String get msg879058ce => 'نسخ الرابط';

  @override
  String get msg7ed199f8 => 'عملاء المتصفح المتصلون';

  @override
  String get msgb77e4adf => 'في انتظار تنزيلات الإنترنت الواردة...';

  @override
  String get msga61778bc => 'مشاركة الإنترنت غير مفعلة';

  @override
  String get msga3c80551 => 'إلغاء تفعيل المشاركة السحابية';

  @override
  String get msg6466e61e => 'تفعيل رابط مشاركة الإنترنت';

  @override
  String web_share_internet_failed(String error) {
    return 'فشل تفعيل رابط المشاركة عبر الإنترنت: $error';
  }

  @override
  String ui_remote_load_failed(String error) {
    return 'فشل تحميل الدليل البعيد: $error';
  }

  @override
  String get msg67bd9375 => 'جارٍ المعالجة...';

  @override
  String get msg3fa72416 => 'جارٍ إعادة تسمية الملفات...';

  @override
  String get msg7dbbef0e => 'يرجى الانتظار، جارٍ تحديث محتويات المجلد';

  @override
  String get msg1a2d9a44 => 'الاسم الأصلي (%)';

  @override
  String get msgcb029197 => 'رقم تسلسلي (#)';

  @override
  String get msgb6d8a14f => 'رقم تسلسلي من ثلاثة أرقام (###)';

  @override
  String n(Object n) {
    return 'اسم الملف بدون امتداد ($n)';
  }

  @override
  String de(Object de) {
    return 'الامتداد مع النقطة ($de)';
  }

  @override
  String e22(Object e) {
    return 'الامتداد بدون النقطة ($e)';
  }

  @override
  String n1(Object N) {
    return 'اسم الملف الكامل مع الامتداد ($N)';
  }

  @override
  String get msg0e9dc63a => 'نمط الاسم';

  @override
  String get msg4a63edba => 'الامتداد';

  @override
  String get msga420ad79 => 'رقم البداية';

  @override
  String get msg9857973d => 'البحث عن نص';

  @override
  String get msg1605701e => 'الاستبدال بـ';

  @override
  String get msgd35f80c8 => 'استبدال المحتوى';

  @override
  String get msg32c61dab => 'معاينة إعادة التسمية';

  @override
  String get msg92642e0e => 'العودة للتحرير';

  @override
  String get msgde88d67a => 'الملف موجود بالفعل';

  @override
  String get msge59e35b5 => 'تطبيق على جميع التعارضات المتبقية';

  @override
  String get msg27dfaae5 => 'الاحتفاظ بالاثنين';

  @override
  String get msg6cfbf05d => 'إعادة تسمية الملف';

  @override
  String get msg25f747ce => 'إنشاء أرشيف';

  @override
  String get msged5f808e => 'تنسيق الضغط';

  @override
  String get mb => 'حجم التقسيم (ميجابايت، اختياري)';

  @override
  String get msgac52af6a => 'اتركه فارغاً لإنشاء أرشيف واحد';

  @override
  String get msgdf2ef7f5 => 'إنشاء أرشيف منفصل لكل ملف';

  @override
  String get msgb52d4a73 => 'علامة تبويب جديدة';

  @override
  String get msg4e9c344a => 'نسخ علامة التبويب';

  @override
  String get msg7716532d => 'إغلاق علامات التبويب الأخرى';

  @override
  String get msgd78603eb => 'نقر مزدوج لإغلاق علامة التبويب';

  @override
  String selectedcount(Object selectedCount) {
    return '$selectedCount عنصر';
  }

  @override
  String e23(Object e) {
    return 'فشل إنشاء الأرشيف: $e';
  }

  @override
  String get msgc4d7eece => 'استخراج الأرشيف';

  @override
  String get msgf15821d0 => 'استخراج إلى المجلد';

  @override
  String get msg_extract_to => 'استخراج إلى…';

  @override
  String get ui_current_directory => 'المجلد الحالي';

  @override
  String get ui_custom_directory => 'مجلد مخصص';

  @override
  String get msgff69affd => 'كلمة المرور (إذا كانت مشفرة)';

  @override
  String get msg67eda5e6 => 'جميع الملفات';

  @override
  String get msg8b2fcb31 => 'إظهار جميع الملفات والمجلدات في هذا الدليل';

  @override
  String get pdfword =>
      'PDF ومستندات Word وجداول البيانات والنصوص والكتب الإلكترونية';

  @override
  String get jpegpngwebp => 'JPEG و PNG و WebP وتنسيقات الصور الخام';

  @override
  String get mp3wavaac => 'MP3 و WAV و AAC وصوت عالي الدقة';

  @override
  String get mp4mkvwebm => 'MP4 و MKV و WebD ومقاطع فيديو عالية الدقة';

  @override
  String get zip7zrar => 'ZIP و 7Z و RAR وملفات مضغوطة أخرى';

  @override
  String get msg6d3e48cc => 'اختر فئة لإظهار الملفات المطابقة فقط';

  @override
  String e24(Object e) {
    return 'فشل تحميل الصورة المصغرة البعيدة: $e';
  }

  @override
  String get msg32a1bd25 => 'عنصر واحد';

  @override
  String count4(Object count) {
    return '$count عنصر';
  }

  @override
  String get msg9d69d7a0 => 'جارٍ نقل الملفات...';

  @override
  String get ui_transferring_files => 'جارٍ نقل الملفات';

  @override
  String get ui_time_remaining => 'متبقي';

  @override
  String get zenfile6 => 'تجربة أصلية مخصصة لـ ZenFile';

  @override
  String get built_in_zenfile_viewer => 'عارض ZenFile المدمج';

  @override
  String get msg42be43e6 => 'تطبيق خارجي للنظام';

  @override
  String get msgd1fca831 => 'فتح بتطبيق طرف ثالث على الجهاز';

  @override
  String get msgdb75b769 => 'مرة واحدة فقط';

  @override
  String get msg959429a5 => 'تصفح ملفات الجهاز';

  @override
  String get msgc31116e3 => 'إضافة اتصال جديد';

  @override
  String get msgf1d4ff50 => 'مخصص';

  @override
  String get msg490ac572 => 'لا توجد اختصارات مثبتة. اضغط تخصيص للإضافة.';

  @override
  String get msg445a43cb =>
      'اسحب المقبض (=) لإعادة ترتيب أيقونات الصفحة الرئيسية.';

  @override
  String get msg944d5ecd => 'إضافة اختصار مجلد/ملف';

  @override
  String get msg4f356348 => 'مسار مخصص';

  @override
  String get msg94733bec => 'حذف الاختصار';

  @override
  String get msg5c29ad2f => 'استعادة الموقع';

  @override
  String get msg21de5dd7 => 'موقع المسح المخصص:';

  @override
  String get msg4bb81f99 => 'لم تتم إضافة مسارات مخصصة.';

  @override
  String get msgf544c399 => 'أكتوبر';

  @override
  String get msgc0615eb3 => 'ديسمبر';

  @override
  String get msg54355dd8 => 'الملفات الأخيرة';

  @override
  String get msgd5eac3a3 => 'المجلدات النظامية المقيدة';

  @override
  String get android11androiddataandroidobbzenfile =>
      'يقيّد Android 11+ الوصول القياسي إلى مجلدات Android/data و Android/obb لحماية بيانات التطبيقات. لعرض وتعديل هذه الملفات، يحتاج ZenFile إلى أذونات متقدمة.';

  @override
  String get root => 'استخدام وصول الجذر (المستخدم المتميز)';

  @override
  String get shizukuroot => 'منح وصول Shizuku (لا يتطلب جذر)';

  @override
  String get fusebypass => '一键兼容访问';

  @override
  String selectedcount1(Object selectedCount) {
    return 'تم تحديد $selectedCount عنصر';
  }

  @override
  String selectedcount2(Object selectedCount) {
    return 'هل أنت متأكد أنك تريد حذف $selectedCount عنصر؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get msga9b87614 => 'تم إلغاء تثبيت العناصر المحددة';

  @override
  String get msg84e4fac9 => 'إلغاء التثبيت';

  @override
  String get msg3be9abab => 'جارٍ حساب الحجم...';

  @override
  String get msg7704aa2c => 'المسار المحدد:';

  @override
  String label1(Object label) {
    return 'تم نسخ $label إلى الحافظة';
  }

  @override
  String selectedcount3(Object selectedCount) {
    return 'تم تحديد $selectedCount عنصر';
  }

  @override
  String get msg8b73264b => 'الملفات (اضغط مطولاً لاختيار الفتح باستخدام)';

  @override
  String get msgc5c0646c => 'نسخ المحدد';

  @override
  String get msg8e6d4604 => 'قص المحدد';

  @override
  String get msg1058354c => 'الخصائص والمعلومات';

  @override
  String usedstoragestr(Object usedStorageStr) {
    return 'مستخدم $usedStorageStr';
  }

  @override
  String freestoragestr(Object freeStorageStr) {
    return '$freeStorageStr متاح';
  }

  @override
  String get msgc823e21b => 'إلغاء تثبيت علامة التبويب';

  @override
  String get msg7d6c1284 => 'لم يتم العثور على أدلة أو ملفات مطابقة';

  @override
  String path(Object path) {
    return 'المسار غير موجود: $path';
  }

  @override
  String get msg6cbbf7d9 => 'أدخل المسار المطلق...';

  @override
  String get msgf13fc21c => 'بعيد';

  @override
  String get msg41e625d1 => 'إضافة اتصال بعيد';

  @override
  String get msg8755e992 => 'الوضع الفاتح';

  @override
  String get msg1cf6fcd3 => 'إعدادات إضافية';

  @override
  String get msgeef7e30c => 'مجموعة الوسائط المميزة';

  @override
  String msg2ad64aa7(Object urlString) {
    return 'لا يمكن فتح الرابط: $urlString';
  }

  @override
  String get msg30d17f96 => 'أبرز الميزات';

  @override
  String get msgaba638c4 => 'أمان الخزنة';

  @override
  String get msgd309e9ea => 'مركز الخوادم';

  @override
  String get msg4a5f936c => 'التواصل والمشاركة';

  @override
  String get msg4d48a010 => 'ZenFile - مدير ملفات جميل';

  @override
  String get msg1f4c0192 => 'اشترِ للكاتب قهوة';

  @override
  String get msg2eceaa85 => 'أترك إكرامية للكاتب';

  @override
  String get msg305734ce => 'سجل التغييرات';

  @override
  String get msg1c80891a =>
      'تمت إضافة معاينة الصور المصغرة للملفات البعيدة في صفحة التصفح';

  @override
  String get msg212f8f9e => 'تم الإصلاح: الملفات البعيدة لا يمكن فتحها/تشغيلها';

  @override
  String get msgd0cf310e =>
      'تم تحسين الإدارة الموحدة لدليل ذاكرة التخزين المؤقت للملفات البعيدة';

  @override
  String get msg072f2022 =>
      'تم تغيير السحب بإصبع واحد إلى السحب بإصبعين (لتجنب إيماءة الرجوع العرضية)';

  @override
  String get msg66517dc4 => 'تمت ترجمة عناوين خيارات الخط بالكامل';

  @override
  String get msgacad92c8 =>
      'تمت إزالة ميزة \'منع فتح القائمة الجانبية بإيماءة الرجوع اليسرى\'';

  @override
  String get msg09d0e1b6 => 'تم الإصلاح: تبديل الأيقونة البديلة لا يعمل';

  @override
  String get msg2d1872c8 => 'تمت ترجمة قائمة محرر النصوص بالكامل';

  @override
  String get msg2e35eef7 => 'متصفح الملفات ذو اللوحة المزدوجة';

  @override
  String get msge96aa2cd => 'مشغل وسائط مدمج';

  @override
  String get msg49a6c41e => 'تبديل أيقونة التطبيق (أنماط متعددة متاحة)';

  @override
  String get msg4d82be7c => 'خطة تحديث الإصدار التالي';

  @override
  String get msg2c8957dd => 'مشاكل معروفة';

  @override
  String get msg11cb01fc => 'تشغيل فيديو الخادم البعيد أثناء التخزين المؤقت';

  @override
  String get msg60a4d643 =>
      'الأيقونة المخصصة لن تغير أيقونة سطح المكتب بعد الرفع (سيتم تحسينها في الإصدار التالي)';

  @override
  String get msg9e68ea42 => 'فشل الحفظ، يرجى المحاولة مرة أخرى';

  @override
  String get cat_images => 'الصور';

  @override
  String get cat_videos => 'الفيديو';

  @override
  String get cat_audios => 'الصوتيات';

  @override
  String get cat_documents => 'المستندات';

  @override
  String get cat_downloads => 'التنزيلات';

  @override
  String get cat_screenshots => 'لقطات الشاشة';

  @override
  String get cat_recent => 'الأخيرة';

  @override
  String get cat_network => 'بعيد';

  @override
  String get cat_apps => 'التطبيقات';

  @override
  String get cat_settings => 'الإعدادات';

  @override
  String get cat_storage => 'المساحة';

  @override
  String get cat_service => 'الخدمة';

  @override
  String get cat_manage => 'الإدارة';

  @override
  String get cat_config => 'التكوين';

  @override
  String get cat_analyze => 'التحليل';

  @override
  String get cat_clean => 'تنظيف';

  @override
  String get junk_clean_title => 'تنظيف';

  @override
  String get junk_clean_scanning => 'جارٍ فحص الملفات غير المرغوبة…';

  @override
  String junk_clean_scannable(Object size) {
    return 'يمكن تحرير $size';
  }

  @override
  String get junk_clean_button => 'تنظيف';

  @override
  String get junk_clean_confirm_title => 'تنظيف الملفات غير المرغوبة';

  @override
  String junk_clean_confirm_body(Object size) {
    return 'سيتم تنظيف ذاكرة التخزين المؤقت والملفات المؤقتة، مما يحرر حوالي $size. لن تُحذف النسخ الاحتياطية وتقارير الأعطال والملفات المستلمة.';
  }

  @override
  String get junk_clean_cache_item =>
      'ذاكرة التطبيق المؤقتة (صور مصغرة، ذاكرة عن بُعد)';

  @override
  String get junk_clean_temp_item => 'ملفات مؤقتة (بقايا التنزيلات)';

  @override
  String junk_clean_done(Object size) {
    return 'تم تحرير $size';
  }

  @override
  String get junk_clean_none => 'لا توجد ملفات غير مرغوبة للتنظيف';

  @override
  String get junk_clean_failed => 'فشل التنظيف، حاول مرة أخرى لاحقًا';

  @override
  String get cat_vault => 'خزنة';

  @override
  String get cat_vault_desc => 'تخزين آمن';

  @override
  String get cat_quick_categories => 'الفئات';

  @override
  String get ui_nav => 'محلي';

  @override
  String e25(Object e) {
    return 'فشل إعادة التسمية: $e';
  }

  @override
  String e26(Object e) {
    return 'فشل الفتح: $e';
  }

  @override
  String get rename_failed => 'فشل إعادة التسمية';

  @override
  String get delete_failed => 'فشل الحذف';

  @override
  String get reload_page => 'إعادة التحميل';

  @override
  String get display_settings => 'إعدادات العرض';

  @override
  String get empty_table => 'جدول فارغ';

  @override
  String get find_hint => 'بحث...';

  @override
  String get volume => 'مستوى الصوت';

  @override
  String get mute => 'كتم الصوت';

  @override
  String get unmute => 'إلغاء كتم الصوت';

  @override
  String get fullscreen => 'ملء الشاشة';

  @override
  String get exit_fullscreen => 'الخروج من ملء الشاشة';

  @override
  String get pin_tab => 'تثبيت علامة التبويب';

  @override
  String paste_here_count(Object count) {
    return 'لصق هنا ($count)';
  }

  @override
  String items_copied_to_clipboard(Object count) {
    return 'تم نسخ $count عنصرًا إلى الحافظة ✓';
  }

  @override
  String preview_image_failed(Object e) {
    return 'تعذّر معاينة الصورة: $e';
  }

  @override
  String get delete_items_failed => 'فشل حذف العناصر';

  @override
  String get restricted_dir_unauthorized =>
      'تعذّر الوصول إلى ملفات الدليل المقيّد المحددة. تأكد من منح إذن الوصول إلى Android/data.';

  @override
  String get tar_zstd_size_warning =>
      'صيغتا TAR.ZSTD و TAR.LZ4 تستهلكان ذاكرة كبيرة ومحسّنتان للملفات الأقل من 600 ميغابايت. استخدم ZIP أو TAR للملفات الأكبر.';

  @override
  String get port_label => 'المنفذ';

  @override
  String get port_range_hint => 'النطاق: 1024 - 65535';

  @override
  String get image_fallback_title => 'صورة';

  @override
  String get video_fallback_title => 'فيديو';

  @override
  String get external_subtitle_track => 'خارجي';

  @override
  String desktop_lyric_overlay_failed(Object e) {
    return 'فشل عرض النافذة العائمة: $e';
  }

  @override
  String get install_status_installed => 'مثبّت';

  @override
  String get install_status_not_installed => 'غير مثبّت';

  @override
  String get ui_backup_passphrase_title => 'كلمة مرور النسخ الاحتياطي';

  @override
  String get ui_backup_passphrase_hint =>
      'أدخل كلمة المرور لتشفير البيانات الحساسة في النسخة الاحتياطية (كلمات مرور الاتصالات البعيدة والخزنة وما إلى ذلك). اتركها فارغة لاستبعادها؛ وستحتاج إلى إعادة تهيئتها بعد الاستعادة.';

  @override
  String get ui_backup_passphrase_optional_hint =>
      'اختياري — اتركه فارغًا لنسخة احتياطية غير مشفرة';

  @override
  String get ui_backup_encrypt_option =>
      'تشفير هذه النسخة الاحتياطية (تعيين كلمة مرور مطلوبة عند الاستعادة)';

  @override
  String get ui_backup_passphrase_empty =>
      'لا يمكن أن تكون كلمة المرور فارغة. أدخل كلمة مرور أو ألغِ خيار التشفير.';

  @override
  String get ui_restore_passphrase_title => 'أدخل كلمة مرور النسخة الاحتياطية';

  @override
  String get ui_restore_passphrase_hint =>
      'تحتوي هذه النسخة الاحتياطية على بيانات حساسة مشفرة. أدخل كلمة المرور لاستعادتها؛ وإلا فستحتاج إلى إعادة تهيئة كلمات المرور يدويًا بعد الاستعادة.';

  @override
  String get ui_backup_passphrase_wrong => 'كلمة المرور خاطئة، حاول مرة أخرى';

  @override
  String get ui_restore_secrets_skipped =>
      'لم تتم استعادة البيانات الحساسة؛ يجب إعادة تهيئة كلمات المرور يدويًا';

  @override
  String get ui_restore_passphrase_required =>
      'تم إلغاء الاستعادة: هذه النسخة الاحتياطية مشفرة وتتطلب كلمة المرور الصحيحة للاستعادة.';

  @override
  String get update_err_network =>
      'تعذّر الاتصال بالخادم. تحقّق من الشبكة ثم أعد المحاولة';

  @override
  String get update_err_timeout =>
      'انتهت مهلة الاتصال. تحقّق من الشبكة أو الوكيل ثم أعد المحاولة';

  @override
  String get update_err_rate_limit =>
      'تم بلوغ حد طلبات GitHub. أعد المحاولة لاحقًا';

  @override
  String update_err_http(String code) {
    return 'أعاد الخادم خطأ (HTTP $code)';
  }

  @override
  String get update_err_malformed =>
      'استجابة غير متوقعة من الخادم. أعد المحاولة لاحقًا';

  @override
  String get update_err_version_unknown =>
      'تعذّر قراءة الإصدار الحالي. أعد تشغيل التطبيق ثم حاول مجددًا';

  @override
  String update_remote_version(String version) {
    return 'الأحدث: $version';
  }

  @override
  String update_checked_at(String time) {
    return 'وقت الفحص: $time';
  }

  @override
  String get update_degraded_hint =>
      'تم التحويل إلى فحص الويب — التنزيل داخل التطبيق غير متاح';

  @override
  String get update_source_label => 'مصدر التحديث';

  @override
  String get update_source_default => 'GitHub الرسمي';

  @override
  String get update_source_custom => 'مصدر مخصّص';

  @override
  String get update_source_dialog_title => 'مصدر تحديث مخصّص';

  @override
  String get update_source_dialog_desc =>
      'اتركه فارغًا لاستخدام واجهة GitHub الرسمية. يمكنك إدخال مرآة أو واجهة خاصة تُعيد JSON بالبنية نفسها؛ REPO في العنوان يعني مسار المستودع.';

  @override
  String get update_source_hint => 'https://example.com/…/releases/latest';

  @override
  String get update_source_invalid =>
      'عنوان غير صالح — يجب أن يبدأ بـ http:// أو https://';

  @override
  String get ui_paste_and_clear => 'لصق ومسح';

  @override
  String get ui_cut_paste_hint => 'القص = نقل؛ تُفرَّغ الحافظة بعد اللصق';

  @override
  String get ui_search_in_settings => 'البحث في الإعدادات';

  @override
  String get ui_search_group_nav => 'التنقل';

  @override
  String get ui_home => 'الرئيسية';

  @override
  String get ui_recycle_bin => 'سلة المحذوفات';

  @override
  String get ui_dark_mode => 'الوضع الداكن';

  @override
  String get ui_personalize_settings => 'إعدادات';

  @override
  String get ui_compress => 'ضغط';

  @override
  String get ui_copy => 'نسخ';

  @override
  String get ui_cut => 'قص';

  @override
  String get ui_move => 'Move';

  @override
  String get ui_apply => 'Apply';

  @override
  String get ui_delete => 'حذف';

  @override
  String get ui_select_all => 'تحديد الكل';

  @override
  String get ui_invert_selection => 'عكس التحديد';

  @override
  String get ui_cancel => 'إلغاء';

  @override
  String get ui_confirm => 'تأكيد';

  @override
  String get ui_move_here => 'النقل هنا';

  @override
  String get ui_properties => 'الخصائص';

  @override
  String get ui_info => 'المعلومات';

  @override
  String get ui_open => 'فتح';

  @override
  String get ui_close => 'إغلاق';

  @override
  String get ui_more => 'المزيد';

  @override
  String get ui_appearance_theme => 'المظهر والسمة';

  @override
  String get ui_list_layout_style => 'نمط القائمة والتخطيط';

  @override
  String get ui_media_preferences => 'تفضيلات الوسائط';

  @override
  String get ui_file_actions_viewers => 'إجراءات الملفات والعارضات';

  @override
  String get ui_no_settings_found => 'لم يتم العثور على إعدادات';

  @override
  String get ui_show_action_bar => 'إظهار شريط الإجراءات';

  @override
  String get ui_show_remote_cloud_badge => 'إظهار شارة السحابة للملفات البعيدة';

  @override
  String get msg_remote_cloud_badge =>
      'إظهار أيقونة سحابة أعلى يسار أيقونات الملفات والمجلدات البعيدة للتمييز بينها وبين المحلية';

  @override
  String get ui_use_24h_format => 'استخدام تنسيق 24 ساعة';

  @override
  String get ui_show_folder_contents_count => 'إظهار محتويات المجلدات';

  @override
  String get ui_set_as_home => 'تعيين كصفحة رئيسية';

  @override
  String get ui_show_folder_size => 'إظهار حجم المجلد';

  @override
  String get ui_show_bottom_action_bar => 'موقع شريط التنقل';

  @override
  String get ui_hide_action_text => 'إخفاء تسميات نص شريط الإجراءات';

  @override
  String get ui_show_media_previews => 'صور مصغرة للوسائط المحلية';

  @override
  String get ui_adaptive_multiline_names =>
      'أسماء ملفات متعددة الأسطر التكيفية';

  @override
  String get ui_hide_action_menu_buttons => 'إخفاء أزرار قائمة الإجراءات';

  @override
  String get ui_show_action_menu_buttons => 'إظهار أزرار قائمة الإجراءات';

  @override
  String get ui_action_menu_subtitle =>
      'اختر وضع العرض لزر القائمة ثلاثي النقاط. عند الإيقاف، لا يظهر زر بجانب الملفات والمجلدات.';

  @override
  String get ui_action_menu_mode_all => 'إظهار في كل الأوضاع';

  @override
  String get ui_action_menu_mode_single => 'وضع النافذة المنفردة فقط';

  @override
  String get ui_action_menu_mode_dual => 'وضع النافذة المزدوجة فقط';

  @override
  String get ui_time_date_format => 'عرض التاريخ والوقت';

  @override
  String get ui_select_time_date_format => 'اختيار تنسيق التاريخ والوقت';

  @override
  String get ui_date_format => 'تنسيق التاريخ';

  @override
  String get ui_time_format => 'تنسيق الوقت';

  @override
  String get ui_date_fmt_dmy => 'يوم/شهر/سنة';

  @override
  String get ui_date_fmt_mdy => 'شهر/يوم/سنة';

  @override
  String get ui_date_fmt_ymd => 'سنة/شهر/يوم';

  @override
  String get ui_time_fmt_12h => '12 ساعة (صباحًا/مساءً)';

  @override
  String get ui_time_fmt_24h => '24 ساعة';

  @override
  String get ui_select_action_menu_mode => 'اختيار وضع العرض';

  @override
  String get ui_enable_drag_drop => 'تمكين السحب والإفلات';

  @override
  String get ui_confirm_drag_drop => 'تأكيد السحب والإفلات';

  @override
  String get ui_enable_multi_tabs => 'تمكين علامات تبويب متعددة';

  @override
  String get ui_multi_tab_scope_title => 'نطاق علامات التبويب المتعددة';

  @override
  String get ui_multi_tab_scope_single_only => 'نافذة واحدة فقط';

  @override
  String get ui_multi_tab_scope_split_only => 'شاشة مقسمة فقط';

  @override
  String get ui_multi_tab_scope_all => 'جميع النوافذ';

  @override
  String get ui_multi_tab_scope_split_only_desc =>
      'تمكين علامات تبويب متعددة في وضع النافذة المزدوجة فقط';

  @override
  String get ui_multi_tab_scope_all_desc =>
      'تمكين علامات تبويب متعددة في وضعي النافذة الواحدة والمزدوجة';

  @override
  String get ui_multi_tab_scope_subtitle =>
      'اختر نطاق عمل علامات التبويب المتعددة';

  @override
  String get ui_enable_split_screen => 'تمكين تقسيم الشاشة';

  @override
  String get ui_password_auth => 'المصادقة بكلمة المرور';

  @override
  String get ui_ssh_key_auth => 'المصادقة بمفتاح SSH';

  @override
  String get ui_private_key_file => 'ملف المفتاح الخاص';

  @override
  String get ui_passphrase => 'عبارة المرور';

  @override
  String get ui_optional => 'اختياري';

  @override
  String get ui_ssh_key_password_hint =>
      'مطلوب فقط إذا كان المفتاح الخاص محميًا بكلمة مرور';

  @override
  String get ui_single_window => 'نافذة واحدة';

  @override
  String get ui_dual_window => 'نافذتان';

  @override
  String get ui_swap_panes => 'تبديل النافذتين';

  @override
  String get ui_filter_by_category => 'تصفية حسب الفئة';

  @override
  String get ui_all_files => 'الكل';

  @override
  String get ui_filter_others => 'أخرى';

  @override
  String get ui_remember_filter => 'تذكر الفلتر';

  @override
  String get msg_remember_filter_desc => 'فعال لهذه الجلسة فقط عند الإيقاف';

  @override
  String get ui_app_icon => 'أيقونة التطبيق';

  @override
  String get ui_emerald_green => 'سماوي نيون';

  @override
  String get ui_deep_red => 'أحمر داكن';

  @override
  String get ui_square => 'مربع';

  @override
  String get ui_circle => 'دائرة';

  @override
  String get ui_1_day_after => 'بعد يوم واحد';

  @override
  String get ui_no_auto_clean => 'بدون مسح تلقائي';

  @override
  String get ui_daily => 'يومياً';

  @override
  String get ui_weekly => 'أسبوعياً';

  @override
  String get ui_monthly => 'شهرياً';

  @override
  String ui_every_n_days(Object days) {
    return 'كل $days أيام';
  }

  @override
  String ui_clear_cache_failed(Object e) {
    return 'فشل مسح ذاكرة التخزين المؤقت: $e';
  }

  @override
  String get ui_clear_remote_cache => 'مسح ذاكرة التخزين المؤقت البعيدة';

  @override
  String get ui_view_cache_dir => 'عرض دليل ذاكرة التخزين المؤقت';

  @override
  String get ui_remote_media_thumbnail => 'صور مصغرة للوسائط البعيدة';

  @override
  String ui_auto_clean_remote_cache(Object label) {
    return 'مسح تلقائي لذاكرة التخزين المؤقت للخادم البعيد دورياً: $label';
  }

  @override
  String ui_custom_font_with_name(Object name) {
    return 'خط مخصص ($name)';
  }

  @override
  String get ui_import_custom_font => 'استيراد ملف خط مخصص (.ttf/.otf)';

  @override
  String ui_custom_font_applied(Object name) {
    return 'تم تطبيق الخط المخصص \"$name\" بنجاح!';
  }

  @override
  String get ui_invalid_file_type => 'نوع ملف غير صالح';

  @override
  String get ui_language => 'اللغة';

  @override
  String get ui_follow_system => 'تلقائي (اتباع النظام)';

  @override
  String get ui_follow_system_font => 'اتبع خط النظام';

  @override
  String get ui_follow_system_font_desc =>
      'يستخدم الخط الذي يعرضه النظام حاليًا، بما في ذلك الخط المحدد في إعدادات النظام أو السمة.';

  @override
  String get ui_hide_nav_labels => 'إخفاء تسميات شريط التنقل';

  @override
  String get ui_reset_default_viewers => 'إعادة تعيين العارضات الافتراضية';

  @override
  String get ui_trailing_info_when_hidden =>
      'المعلومات النهائية عند إخفاء القائمة';

  @override
  String get ui_go_up => 'أعلى';

  @override
  String ui_cut_copy_items(String prefix, int count) {
    return '$prefix · $count عنصر';
  }

  @override
  String get ui_clipboard => 'الحافظة';

  @override
  String get ui_clear => 'مسح';

  @override
  String get ui_paste => 'لصق';

  @override
  String get ui_file_name => 'اسم الملف';

  @override
  String get ui_create => 'إنشاء';

  @override
  String get ui_create_new_directory => 'إنشاء دليل جديد';

  @override
  String get ui_layout_mode => 'وضع التخطيط';

  @override
  String get ui_grid_view => 'عرض الشبكة';

  @override
  String get ui_name_asc => 'الاسم (أ-ي)';

  @override
  String get ui_newest => 'الأحدث';

  @override
  String get ui_oldest => 'الأقدم';

  @override
  String get ui_size_small => 'الحجم (صغير)';

  @override
  String get ui_type => 'النوع';

  @override
  String get ui_storage_volume => 'حجم التخزين';

  @override
  String get ui_browse => 'التصفح';

  @override
  String get ui_new => 'جديد';

  @override
  String ui_folders_count(int count) {
    return 'المجلدات: $count';
  }

  @override
  String ui_files_count(int count) {
    return 'الملفات: $count';
  }

  @override
  String get ui_selection_mode => 'وضع التحديد';

  @override
  String get ui_storage_and_sd => 'التخزين وبطاقة SD';

  @override
  String get ui_images_only => 'الصور فقط';

  @override
  String get ui_videos_only => 'الفيديو فقط';

  @override
  String get ui_show_folders => 'إظهار المجلدات';

  @override
  String get ui_files => 'الملفات';

  @override
  String get ui_delete_file_confirm =>
      'هل أنت متأكد أنك تريد حذف هذا الملف؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get ui_done => 'تم';

  @override
  String get ui_name => 'الاسم';

  @override
  String get ui_path => 'المسار';

  @override
  String get ui_size => 'الحجم';

  @override
  String get ui_permissions => 'الأذونات';

  @override
  String get ui_contains => 'يحتوي';

  @override
  String get ui_extract => 'استخراج';

  @override
  String get ui_pin_to_top => 'تثبيت في الأعلى';

  @override
  String get msg_select_all => 'تحديد الكل';

  @override
  String get ui_pinned_selected => 'تم تثبيت العناصر المحددة';

  @override
  String get ui_filter_by_type => 'تصفية الملفات حسب النوع';

  @override
  String get ui_default_scan_locations => 'مواقع المسح الافتراضية:';

  @override
  String get ui_exclude_location => 'استبعاد الموقع';

  @override
  String get ui_add_custom_path => 'إضافة مسار مخصص';

  @override
  String ui_added_custom_paths(int count) {
    return 'تمت إضافة $count مسار مخصص';
  }

  @override
  String get ui_close_tab => 'إغلاق علامة التبويب';

  @override
  String get ui_close_tab_hint => 'انقر نقرًا مزدوجًا لإغلاق علامة التبويب هذه';

  @override
  String get ui_close_all_tabs => 'إغلاق جميع التبويبات';

  @override
  String get ui_close_current_tab => 'إغلاق علامة التبويب الحالية';

  @override
  String get ui_close_all_tabs_message =>
      'هل تريد إغلاق جميع التبويبات المفتوحة؟ لا يمكن التراجع.';

  @override
  String ui_not_found_title(String title) {
    return 'لم يتم العثور على $title';
  }

  @override
  String get ui_oldest_first => 'الأقدم أولاً';

  @override
  String get ui_sort_options => 'خيارات الفرز';

  @override
  String get ui_show_player_controller => 'إظهار وحدة تحكم المشغل';

  @override
  String get ui_hide_player_controller => 'إخفاء وحدة تحكم المشغل';

  @override
  String get ui_scanning_category =>
      'جارٍ فحص المجلدات الافتراضية… تظل العناصر المحمّلة متاحة';

  @override
  String get ui_refresh => 'تحديث';

  @override
  String get ui_refresh_done => 'اكتمل التحديث';

  @override
  String ui_selected_count(int count) {
    return '$count محدد';
  }

  @override
  String ui_permanently_delete_name(String name) {
    return 'حذف \"$name\" بشكل دائم؟';
  }

  @override
  String ui_copied_count(int count) {
    return 'تم نسخ $count عنصر إلى الحافظة';
  }

  @override
  String ui_cut_count(int count) {
    return 'تم قص $count عنصر إلى الحافظة';
  }

  @override
  String get ui_read => 'قراءة';

  @override
  String get ui_write => 'كتابة';

  @override
  String get ui_file => 'ملف';

  @override
  String get ui_backup_settings => 'بدء النسخ الاحتياطي';

  @override
  String get ui_restore_settings => 'بدء الاستعادة';

  @override
  String get ui_backup_info => 'معلومات النسخ الاحتياطي';

  @override
  String get ui_backup_file => 'ملف النسخ الاحتياطي';

  @override
  String get ui_no_backup_file => 'لا يوجد ملف نسخ احتياطي';

  @override
  String get ui_remote_connection => 'اتصال بعيد';

  @override
  String ui_step_n_of_3(Object step) {
    return 'الخطوة $step / 3';
  }

  @override
  String get ui_choose_network_service => 'اختر خدمة الشبكة';

  @override
  String get ui_connection_name => 'اسم الاتصال';

  @override
  String get ui_protocol => 'البروتوكول';

  @override
  String get ui_port => 'المنفذ';

  @override
  String get ui_path_label => 'المسار';

  @override
  String get ui_username_optional => 'اسم المستخدم (اختياري)';

  @override
  String get ui_share_name_optional => 'اسم المشاركة (اختياري)';

  @override
  String get ui_share_name_hint =>
      'مثال: /Public أو اتركه فارغاً للكشف التلقائي';

  @override
  String get ui_smb_desc => 'شبكة محلية ومشاركة SMB NAS';

  @override
  String get ui_connection_suffix => 'اتصال';

  @override
  String get ui_back => 'رجوع';

  @override
  String get ui_connect => 'اتصال';

  @override
  String get ui_web_share => 'مشاركة الويب';

  @override
  String get ui_network => 'بعيد';

  @override
  String get log_i18n_full => 'تدويل كامل لواجهة الصينية/الإنجليزية';

  @override
  String get log_fix_selection_count =>
      'تم الإصلاح: عدد الملفات المحددة لا يظهر';

  @override
  String get log_fix_remote_title =>
      'تم الإصلاح: مشكلة عرض عنوان صفحة الاتصال البعيد';

  @override
  String get log_svg_thumbnail_category =>
      'الصور المصغرة لـ SVG تعرض الآن في صفحات الفئات';

  @override
  String get log_language_btn_top => 'تم نقل زر تبديل اللغة إلى أعلى الإعدادات';

  @override
  String get log_fix_category_missing =>
      'تم الإصلاح: بعض الفئات لا تظهر في الوضع الإنجليزي';

  @override
  String get log_text_editor =>
      'ميزات جديدة لمحرر النصوص: ملف جديد، حفظ باسم، تراجع/إعادة';

  @override
  String get log_text_editor_settings =>
      'استمرارية إعدادات محرر النصوص (التفاف الكلمات، أرقام الأسطر، وضع القراءة)';

  @override
  String get log_10_languages =>
      'دعم 10 لغات (الصينية، الإنجليزية، اليابانية، الكورية، الألمانية، الفرنسية، الإسبانية، الروسية، العربية)';

  @override
  String get log_fix_l10n_hardcode =>
      'إصلاح مشاكل النصوص الثابتة l10n المتعددة';

  @override
  String get log_language_scroll =>
      'تحسين مربع حوار اختيار اللغة مع دعم التمرير';

  @override
  String get log_remote_media_cache =>
      'يتم فتح الملفات البعيدة فوراً مع تقدم التخزين المؤقت في الخلفية';

  @override
  String get log_remote_to_remote => 'إضافة نسخ/قص بين الخوادم البعيدة';

  @override
  String get log_remote_cut_progress =>
      'إصلاح شريط التقدم لعمليات القص البعيدة';

  @override
  String get log_audio_scan_stable => 'تحسين استقرار فحص فئة الصوت';

  @override
  String get log_extract_dialog_redesign =>
      'إعادة تصميم مربع حوار فك الضغط مع اختيار الدليل الحالي/المخصص';

  @override
  String get log_vault_quick_category =>
      'تمت إضافة اختصار الخزنة إلى الفئات السريعة (إيقاف افتراضي)';

  @override
  String get log_vault_l10n_fix =>
      'إصلاح النصوص الإنجليزية الثابتة وتجميد إضافة ملفات متعددة في الخزنة';

  @override
  String get log_compression_path_fix =>
      'توحيد مسارات الضغط لزر النقاط الثلاث وقائمة الضغط المطول';

  @override
  String get log_compression_progress =>
      'تحسين مربع حوار تقدم الضغط مع عرض متعدد المراحل وإغلاق تلقائي موثوق';

  @override
  String get log_web_share_category =>
      'بوابة مشاركة الويب تعرض الملفات في أقسام مصنفة (مجلدات، فيديو، صوت، صور، مستندات، أخرى)';

  @override
  String get log_web_share_l10n =>
      'بوابة مشاركة الويب تدعم الآن العرض متعدد اللغات بناءً على لغة التطبيق';

  @override
  String get log_music_lyrics_fullscreen_removed =>
      'إزالة لوحة كلمات الأغاني الكاملة من قائمة مشغل الموسيقى';

  @override
  String get log_music_lyrics_centered =>
      'توسيط عرض الكلمات الحالية في مشغل الموسيقى';

  @override
  String get log_music_player_button =>
      'إضافة زر مشغل الموسيقى أعلى فئة الموسيقى';

  @override
  String get log_music_remember_progress =>
      'مشغل الموسيقى يتذكر موضع التشغيل ويستأنف تلقائياً';

  @override
  String get log_image_icon_redesign =>
      'إعادة تصميم أيقونات ملفات الصور مع تسمية التنسيق (jpg, png, إلخ)';

  @override
  String get log_doc_icon_redesign =>
      'إعادة تصميم أيقونات ملفات المستندات مع تسمية التنسيق';

  @override
  String get log_archive_icon_redesign =>
      'إعادة تصميم أيقونات الأرشيف مع تسمية التنسيق (zip, 7z, rar, إلخ)';

  @override
  String get log_music_lrc_lyrics =>
      'دعم التحميل التلقائي لكلمات LRC واختيار ملف الكلمات يدوياً';

  @override
  String get log_remote_copy_paste_fix =>
      'إصلاح مشكلة النسخ من الخادم البعيد: شريط التقدم 0% والملفات لا تظهر';

  @override
  String get log_navbar_position_setting =>
      'Added navigation bar position setting, support top or bottom display';

  @override
  String get log_browse_top_area_optimize =>
      'Optimized browse page top area layout when bottom navigation bar is enabled, increasing file list display space';

  @override
  String get log_thanks_feedback =>
      'شكراً للمستخدمين التاليين على ملاحظاتهم واقتراحاتهم: 越界, 猕猴桃, Sir Jagadeesh Chandra Bose, Silence';

  @override
  String get log_smb_native_rewrite =>
      'إعادة كتابة كاملة لعميل SMB باستخدام مكتبة smbj الأصلية لأندرويد لبروتوكول SMB حقيقي، مع اكتشاف تلقائي لاسم المشاركة';

  @override
  String get log_ftp_sftp_streaming =>
      'إصلاح تشغيل FTP/SFTP بتدفق باستخدام Socket خام مع اتصال بيانات مستقل، دعم التخزين المؤقت التدريجي';

  @override
  String get log_remote_l10n_fix =>
      'إصلاح النصوص الثابتة في صفحة الاتصال البعيد، إضافة مفاتيح l10n لوصف بروتوكول SMB ولاحقة اسم الاتصال';

  @override
  String get log_image_viewer_menu =>
      'تغيير قائمة عارض الصور في الزاوية اليمنى العلوية إلى ورقة سفلية مع 9 عناصر إجراء، خلفية سوداء شبه شفافة لتحسين الرؤية';

  @override
  String get log_breadcrumb_border =>
      'إضافة حدود كاملة على شكل V لأزرار مسار التنقل باستخدام CustomPaint، ضمان اتصال سلس وحدود واضحة';

  @override
  String get log_three_dot_button_position =>
      'نقل أزرار الإجراء ثلاثية النقاط للملفات/المجلدات إلى الزاوية اليمنى العلوية للبطاقات لتجنب اللمس العرضي أثناء السحب';

  @override
  String get log_three_dot_button_setting =>
      'إعادة تسمية إعداد زر ثلاثي النقاط إلى \'إظهار أزرار ثلاثية النقاط\' مع ثلاثة أوضاع: الكل/نافذة واحدة فقط/نافذة مزدوجة فقط';

  @override
  String get log_category_back_select =>
      'في وضع التحديد المتعدد للفئات، زر الرجوع الآن يلغي التحديد بدلاً من الخروج من الفئة';

  @override
  String get log_desktop_lyric =>
      'إضافة نافذة كلمات عائمة مع فحص الإذن، موضع قابل للسحب، والنقر لتبديل التشغيل/الإيقاف المؤقت';

  @override
  String get log_notification_panel =>
      'إصلاح لوحة الإشعارات التي لا تعرض ضوابط التشغيل، الاحتفاظ بالإشعار عند الإيقاف المؤقت، مع مطالبات رفض الإذن';

  @override
  String get log_lyric_word_highlight =>
      'دعم الكلمات العائمة للتظليل كلمة بكلمة باستخدام SpannableStringBuilder لتأثير الكاريوكي';

  @override
  String get log_floating_window_resize =>
      'دعم نافذة الكلمات العائمة للضغط المطول لإظهار مقبض تغيير الحجم، السحب لضبط حجم النافذة والنص';

  @override
  String get log_background_play_fix =>
      'إصلاح إيقاف الموسيقى مؤقتاً عند تمكين التشغيل في الخلفية، إعادة استخدام مثيل المشغل بدون انقطاع';

  @override
  String get log_category_button_sync =>
      'إصلاح زر التشغيل في صفحة الفئات الذي يعرض معلومات صوتية قديمة عند إيقاف التشغيل في الخلفية، يتم التحديث عند العودة';

  @override
  String get log_build_stability =>
      'إصلاح خطأ R8 OOM في التجميع، شاشة بيضاء عند بدء تشغيل x86_64/armv7، ضبط ذاكرة Gradle JVM وتنزيلات ABI';

  @override
  String get log_lyric_scale_animation =>
      'إضافة تأثير التكبير لانتقال الكلمات كلمة بكلمة، إصلاح مشاكل المزامنة، تثبيت مدة الانتقال 300 مللي ثانية';

  @override
  String get log_quick_action_panel => '重新调整了顶部导航栏按钮，新增快捷操作页面，在浏览页可左滑弹出快捷操作面板';

  @override
  String get log_favorites => '新增了收藏夹，用户可以收藏本地或远程文件/文件夹收藏到快捷操作面板的收藏夹中';

  @override
  String get log_drawer_redesign => '重构了抽屉页，抽屉页更加简洁美观，持久化记住抽屉页所有展开/折叠状态，操作更加便捷';

  @override
  String get log_video_player_rotation => '视频播放器新增了顺时针旋转画面，新增缩放比例';

  @override
  String get log_category_reorder =>
      '优化了分类页可长按类别图标拖动调整位置顺序，新增每行 3 列/4 列可选，现在支持重命名类别名称';

  @override
  String get log_compression_fix => '修复了压缩一些问题';

  @override
  String get log_progress_bar_redesign => '重新设计了进度条窗口样式';

  @override
  String get log_dual_pane_status_bar => '双窗口模式顶部新增状态栏，显示激活窗口指示器和剪贴板内容摘要';

  @override
  String get log_transfer_fixes => '修复传输进度条不更新、无法取消、远程列表空白、传输速度不显示等问题';

  @override
  String get log_drawer_font_consistency => '修复了抽屉页「设置」按钮字体与其他栏目不一致的问题';

  @override
  String get log_landscape_layout => '优化平板/车机横屏模式下的文件网格布局';

  @override
  String get log_progress_i18n => '进度条窗口新增完整的多语言翻译支持';

  @override
  String get msg_remember_choice => 'تذكر هذا الاختيار للعمليات المستقبلية';

  @override
  String get ui_caching => 'جاري التخزين المؤقت، يرجى الانتظار...';

  @override
  String get ui_username => 'اسم المستخدم';

  @override
  String get ui_anonymous => 'مجهول';

  @override
  String get ui_start => 'بدء';

  @override
  String get ui_stop => 'إيقاف';

  @override
  String get ui_connected => 'متصل';

  @override
  String get ui_activated => 'مفعّل';

  @override
  String get ui_web_sharing_center => 'مركز مشاركة الويب';

  @override
  String get ui_local_web_share => 'مشاركة الويب المحلية';

  @override
  String get ui_http_local_share_server => 'خادم مشاركة HTTP المحلي';

  @override
  String get ui_server_idle => 'الخادم غير نشط';

  @override
  String get ui_pick_files_folders => 'اختيار الملفات والمجلدات';

  @override
  String get ui_secure_storage => 'تخزين آمن';

  @override
  String get ui_protected_total_space => 'المساحة الإجمالية المحمية';

  @override
  String get ui_hidden_files_count => 'الملفات المخفية';

  @override
  String get ui_search_obfuscated => 'البحث عن الملفات المشفرة...';

  @override
  String get ui_vault_empty => 'خزنتك الآمنة فارغة';

  @override
  String get ui_hide_files => 'إخفاء الملفات';

  @override
  String get ui_global_search => 'بحث شامل';

  @override
  String get ui_all => 'الكل';

  @override
  String get ui_folders => 'المجلدات';

  @override
  String get ui_images => 'الصور';

  @override
  String get ui_videos => 'الفيديو';

  @override
  String get ui_audio => 'الصوتيات';

  @override
  String get ui_documents => 'المستندات';

  @override
  String get ui_no_matching_files => 'لم يتم العثور على ملفات مطابقة';

  @override
  String get ui_try_modify_search =>
      'حاول تعديل نص البحث للعثور على العناصر المخفية.';

  @override
  String get ui_vault_empty_desc =>
      'تشفير AES-256-GCM يجعل الملفات غير قابلة للفتح تماماً من قبل النظام أو التطبيقات الأخرى، ومخفية من ماسح الوسائط. انقر الزر أدناه لحمايتها.';

  @override
  String ui_copied_n_items(Object count) {
    return 'تم نسخ $count عنصر(ات) إلى الحافظة';
  }

  @override
  String ui_cut_n_items(Object count) {
    return 'تم قص $count عنصر(ات) إلى الحافظة';
  }

  @override
  String get ui_copy_tooltip => 'نسخ';

  @override
  String get ui_cut_tooltip => 'قص';

  @override
  String get ui_delete_tooltip => 'حذف';

  @override
  String get ui_search_this_folder => 'البحث في هذا المجلد';

  @override
  String ui_search_files_subfolders_in(Object path) {
    return 'البحث عن الملفات والمجلدات الفرعية في: $path';
  }

  @override
  String get ui_no_results => 'لم يتم العثور على نتائج';

  @override
  String ui_no_match_for(Object query) {
    return 'لم يتم العثور على نتائج لـ \"$query\"';
  }

  @override
  String ui_n_selected(Object count, Object size) {
    return '$count محدد ($size)';
  }

  @override
  String get ui_select_language_title => 'اختر اللغة';

  @override
  String get ui_select_language_desc => 'يرجى اختيار لغتك المفضلة';

  @override
  String get ui_language_chinese => '中文';

  @override
  String get ui_language_english => 'English';

  @override
  String msgDefaultZoom(Object fontSize) {
    return 'التكبير الافتراضي (${fontSize}pt)';
  }

  @override
  String get msgLockZoom => 'قفل التكبير';

  @override
  String get ui_background => 'الخلفية';

  @override
  String get ui_overall_progress => 'التقدم العام';

  @override
  String get ui_archive_name => 'اسم الأرشيف';

  @override
  String get ui_compression_level => 'مستوى الضغط';

  @override
  String get ui_delete_source_after => 'حذف الملفات المصدر بعد الاكتمال';

  @override
  String get ui_no_compression => 'بدون (تخزين فقط)';

  @override
  String get ui_fast => 'سريع';

  @override
  String get ui_standard => 'قياسي';

  @override
  String get ui_maximum => 'أقصى';

  @override
  String get ui_new_txt => 'ملف نصي جديد';

  @override
  String get ui_save_as => 'حفظ باسم';

  @override
  String get ui_undo => 'تراجع';

  @override
  String get ui_redo => 'إعادة';

  @override
  String ui_add_selected(Object count) {
    return 'إضافة المحدد ($count)';
  }

  @override
  String ui_pin_selected(Object count) {
    return 'استخدام المحدد ($count)';
  }

  @override
  String get msg_file_exists => 'الملف موجود بالفعل';

  @override
  String msg_file_exists_desc(String fileName) {
    return 'يوجد ملف بنفس الاسم \"$fileName\" في المجلد الهدف بالفعل. كيف تريد المتابعة؟';
  }

  @override
  String get msg_existing_file => 'الملف الموجود';

  @override
  String get msg_cancel_paste => 'إلغاء اللصق';

  @override
  String get msg_skip_file => 'تخطي';

  @override
  String get msg_overwrite_file => 'استبدال';

  @override
  String get msg_newer => 'أحدث';

  @override
  String get msg_new_file_name => 'اسم الملف الجديد';

  @override
  String get msg_vault_choose_mode => 'اختر وضع الحماية';

  @override
  String get msg_vault_mode_desc =>
      'اختر كيفية حماية ملفاتك المحددة. يتم تشفير الملفات الآمنة باستخدام AES-256-GCM.';

  @override
  String get ui_secure_import => 'استيراد آمن (صندوق عزل)';

  @override
  String get ui_in_place_scramble => 'التشويش في المكان (سريع)';

  @override
  String get msg_scrambling => 'جاري التشويش والحماية...';

  @override
  String msg_protected_count(Object successCount) {
    return 'تم حماية $successCount عنصر بنجاح.';
  }

  @override
  String msg_protect_failed_count(Object failCount) {
    return 'فشل قفل $failCount عنصر.';
  }

  @override
  String msg_restored(Object name) {
    return 'تم استعادة 「$name」 إلى موقعه الأصلي.';
  }

  @override
  String msg_restore_failed(Object error) {
    return 'فشل استعادة الملف: $error';
  }

  @override
  String get msg_decrypting => 'جاري فك التشفير بأمان...';

  @override
  String get msg_security_details => 'تفاصيل الأمان';

  @override
  String get ui_restore_unhide => 'استعادة (إظهار)';

  @override
  String get msg_permanent_delete => 'حذف نهائي؟';

  @override
  String msg_permanent_delete_content(Object name) {
    return 'هل أنت متأكد من أنك تريد حذف 「$name」 نهائيًا؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get msg_file_deleted => 'تم حذف الملف نهائيًا.';

  @override
  String msg_delete_failed(Object error) {
    return 'فشل حذف الملف: $error';
  }

  @override
  String get msg_original_name => 'الاسم الأصلي';

  @override
  String get msg_original_path => 'المسار الأصلي';

  @override
  String get msg_scrambled_path => 'المسار المشفر';

  @override
  String get msg_size_label => 'الحجم';

  @override
  String get msg_locked_at => 'وقت القفل';

  @override
  String get msg_protection_mode => 'وضع الحماية';

  @override
  String get msg_in_place_scrambling => 'التشويش في المكان';

  @override
  String get msg_isolated_move => 'النقل المعزول (صندوق عزل)';

  @override
  String get web_share_search => 'البحث عن الملفات والمجلدات...';

  @override
  String get web_share_upload => 'رفع';

  @override
  String get web_share_drop_title => 'أسحب الملفات هنا للرفع';

  @override
  String get web_share_drop_desc =>
      'سيتم رفع ملفاتك فوراً إلى هذا المجلد المشترك';

  @override
  String get web_share_empty_search => 'لا توجد عناصر تطابق بحثك';

  @override
  String get web_share_empty_desc => 'تحقق من الإملاء أو جرب مصطلح بحث مختلف';

  @override
  String get web_share_copy_link => 'نسخ الرابط';

  @override
  String get web_share_download => 'تحميل';

  @override
  String web_share_uploading(String name) {
    return 'جاري رفع $name...';
  }

  @override
  String get web_share_upload_success => 'اكتمل الرفع بنجاح';

  @override
  String web_share_upload_failed(String name) {
    return 'فشل رفع $name';
  }

  @override
  String get web_share_preview_unsupported =>
      'المعاينة غير مدعومة لنوع الملف هذا';

  @override
  String get web_share_preview_download =>
      'انقر على تحميل أدناه لحفظه على جهازك';

  @override
  String get web_share_footer => 'مشاركة وبث الملفات بأمان عبر ZenFile';

  @override
  String get web_share_parent_dir => 'الدليل الأصلي';

  @override
  String get web_share_go_up => 'الانتقال إلى المستوى الأعلى';

  @override
  String web_share_items_count(int count) {
    return '$count عناصر';
  }

  @override
  String get web_share_link_copied => 'تم نسخ الرابط إلى الحافظة';

  @override
  String get web_share_copy_failed => 'فشل نسخ الرابط';

  @override
  String get web_share_local => 'مشاركة Wi-Fi المحلية';

  @override
  String get web_share_internet => 'مشاركة الإنترنت';

  @override
  String get web_share_category_folders => 'مجلدات';

  @override
  String get web_share_category_videos => 'مقاطع الفيديو';

  @override
  String get web_share_category_audio => 'صوت';

  @override
  String get web_share_category_images => 'صور';

  @override
  String get web_share_category_documents => 'مستندات';

  @override
  String get web_share_category_others => 'أخرى';

  @override
  String get web_share_loading_preview => 'جاري تحميل المعاينة...';

  @override
  String get web_share_preview_error =>
      'تعذر بث المستند. يمكنك still تحميله مباشرة.';

  @override
  String get msg_custom_shortcut => 'أيقونة مخصصة';

  @override
  String get msg_add_custom_shortcut => 'إضافة إلى الشاشة الرئيسية';

  @override
  String get msg_shortcut_added => 'تمت الإضافة إلى الشاشة الرئيسية';

  @override
  String get msg_shortcut_failed => 'فشل الإضافة';

  @override
  String get ui_lyrics_loaded => 'تم تحميل كلمات الأغنية';

  @override
  String get ui_lyrics_load_failed => 'تعذر تحليل ملف كلمات الأغنية';

  @override
  String get ui_select_lyrics_file => 'استيراد كلمات محلية';

  @override
  String get ui_lyrics_menu => 'قائمة كلمات الأغنية';

  @override
  String get lyric_animation_style => 'نمط حركة كلمات الأغاني';

  @override
  String get lyric_style_classic => 'الكتابة الكلاسيكية';

  @override
  String get lyric_style_classic_desc =>
      'كتابة كلمة بكلمة، وتتلاشى الأسطر المجاورة بحسب المسافة';

  @override
  String get lyric_style_typewriter => 'الآلة الكاتبة';

  @override
  String get lyric_style_typewriter_desc =>
      'تظهر الحروف حرفاً حرفاً مع مؤشر وامض، بلا توهج أو تكبير';

  @override
  String get lyric_style_meteor => 'تساقط الشُّهب';

  @override
  String get lyric_style_meteor_desc =>
      'يضيء السطر كله أولاً، ثم يهبط كل حرف مُغنّى وهو يدور ببطء ويتكدس عشوائياً في الأسفل';

  @override
  String get ui_no_lyrics_found => 'لم يتم العثور على كلمات الأغنية';

  @override
  String get ui_lyrics_auto_load_hint =>
      'ضع ملف .lrc في نفس مجلد الملف الصوتي\n(بنفس الاسم) لتحميله تلقائيًا';

  @override
  String get ui_lyrics_panel => 'لوحة كلمات الأغنية';

  @override
  String get ui_show_lyrics => 'إظهار كلمات الأغنية';

  @override
  String get ui_hide_lyrics => 'إخفاء كلمات الأغنية';

  @override
  String get ui_sound_effects_speed => 'المؤثرات الصوتية والسرعة';

  @override
  String get ui_pitch_adjustment => 'ضبط النغمة';

  @override
  String get ui_restore_default => 'استعادة الافتراضي';

  @override
  String get ui_sound_effects => 'المؤثرات الصوتية';

  @override
  String get eq_presets => 'إعدادات المعادل المسبقة';

  @override
  String get eq_custom => 'مخصص';

  @override
  String get eq_system => 'معادل النظام';

  @override
  String get eq_unavailable => 'المعادل غير متوفر على هذا الجهاز';

  @override
  String get eq_open_system => 'فتح معادل النظام';

  @override
  String get eq_system_hint =>
      'المشغل المدمج يستخدم libmpv لإخراج الصوت. لتطبيق تأثيرات المعادل، يرجى استخدام معادل النظام.';

  @override
  String get eq_apply_hint =>
      'اختر إعدادًا مسبقًا أدناه، ثم اضغط على فتح معادل النظام لتطبيقه.';

  @override
  String get eq_preset_flat => 'مسطح';

  @override
  String get eq_preset_vocal => 'صوت عالي الدقة';

  @override
  String get eq_preset_bass => 'جهير';

  @override
  String get eq_preset_live => 'مباشر';

  @override
  String get eq_preset_jazz => 'جاز';

  @override
  String get ui_playback_queue => 'قائمة الانتظار';

  @override
  String get ui_repeat_off => 'التكرار: إيقاف';

  @override
  String get ui_repeat_one => 'التكرار: واحد';

  @override
  String get ui_repeat_all => 'التكرار: الكل';

  @override
  String get ui_shuffle_on => 'العشوائي: تشغيل';

  @override
  String get ui_play_mode_sequential => 'تشغيل تسلسلي';

  @override
  String get ui_play_mode_list_loop => 'تكرار القائمة';

  @override
  String get ui_play_mode_single_loop => 'تكرار المقطوعة';

  @override
  String get ui_play_mode_shuffle => 'تشغيل عشوائي';

  @override
  String get ui_lyrics_mode_off => 'كلمات الأغاني متوقفة';

  @override
  String get ui_lyrics_mode_single_line => 'كلمات أغنية سطر واحد';

  @override
  String get ui_lyrics_mode_multi_line => 'كلمات أغنية متعددة الأسطر';

  @override
  String get ui_lyrics_mode_full_panel => 'لوحة كلمات كاملة';

  @override
  String ui_minutes_format(int minutes) {
    return '$minutes دقيقة';
  }

  @override
  String ui_sleep_timer_set(int minutes) {
    return 'تم ضبط مؤقت النوم على $minutes دقيقة.';
  }

  @override
  String get ui_enter_minutes => 'أدخل الدقائق';

  @override
  String get ui_sleep_timer_end => 'انتهى المؤقت، تم إيقاف التشغيل مؤقتًا';

  @override
  String get ui_close_player => 'إغلاق المشغل';

  @override
  String get ui_open_player => 'فتح المشغل';

  @override
  String get ui_now_playing => 'يتم التشغيل الآن';

  @override
  String get ui_resume_playback => 'استئناف التشغيل';

  @override
  String get ui_single => 'فردي';

  @override
  String get ui_add_remote_path => 'إضافة مسار بعيد';

  @override
  String get ui_select_remote_server => 'تحديد الخادم البعيد';

  @override
  String get ui_no_remote_connections => 'لا توجد اتصالات بعيدة محفوظة';

  @override
  String get ui_retry => 'إعادة المحاولة';

  @override
  String get ui_media_load_failed =>
      'فشل تحميل الوسائط. يرجى التحقق من إذن التخزين وإعادة المحاولة';

  @override
  String get ui_no_subfolders => 'لا توجد مجلدات فرعية';

  @override
  String get ui_select_this_folder => 'اختيار هذا المجلد';

  @override
  String ui_downloading_file(String file) {
    return 'جارٍ التنزيل: $file';
  }

  @override
  String ui_sent(String amount) {
    return 'تم الإرسال: $amount';
  }

  @override
  String ui_recycle_restore_success(int count) {
    return 'تمت استعادة $count عنصر بنجاح';
  }

  @override
  String ui_recycle_restore_failed(String error) {
    return 'خطأ في استعادة العناصر: $error';
  }

  @override
  String get ui_recycle_perm_delete_title => 'حذف نهائي؟';

  @override
  String ui_recycle_perm_delete_message(int count) {
    return 'هل أنت متأكد من أنك تريد حذف هذه العناصر $count بشكل نهائي؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String ui_recycle_perm_delete_success(int count) {
    return 'تم حذف $count عنصر بشكل نهائي';
  }

  @override
  String ui_recycle_perm_delete_failed(String error) {
    return 'خطأ في حذف العناصر: $error';
  }

  @override
  String get ui_recycle_empty_title => 'إفراغ سلة المحذوفات؟';

  @override
  String ui_recycle_empty_failed(String error) {
    return 'خطأ في إفراغ سلة المحذوفات: $error';
  }

  @override
  String ui_recycle_selected_count(int count) {
    return 'تم تحديد $count';
  }

  @override
  String ui_recycle_deleted_at(String date, String size) {
    return 'تم الحذف: $date • $size';
  }

  @override
  String get ui_recycle_restore => 'استعادة';

  @override
  String get ui_recycle_empty_hint =>
      'ستظهر العناصر التي تحذفها عند تمكين سلة المحذوفات هنا. يمكنك استعادتها أو حذفها نهائيًا.';

  @override
  String get ui_recycle_disabled_hint =>
      '回收站已关闭。开启后，删除的文件和文件夹将暂存到这里，可随时恢复或永久删除。';

  @override
  String get ui_recycle_deleted_date => 'تاريخ الحذف';

  @override
  String get ui_recycle_type => 'النوع';

  @override
  String get ui_recycle_file => 'ملف';

  @override
  String get ui_db_browse_data => 'استعراض البيانات';

  @override
  String get ui_db_table_schema => 'بنية الجدول';

  @override
  String get ui_db_sql_console => 'وحدة تحكم SQL';

  @override
  String ui_db_export_success(String fileName) {
    return 'تم التصدير بنجاح إلى $fileName';
  }

  @override
  String ui_db_export_failed(String error) {
    return 'فشل التصدير: $error';
  }

  @override
  String get ui_db_export_csv => 'تصدير الجدول إلى CSV';

  @override
  String get ui_db_primary_key => 'مفتاح أساسي';

  @override
  String get ui_db_not_null => 'غير فارغ';

  @override
  String ui_db_type(String type) {
    return 'النوع: $type';
  }

  @override
  String ui_db_default(String value) {
    return 'الافتراضي: $value';
  }

  @override
  String get ui_db_execute_query => 'تنفيذ الاستعلام';

  @override
  String get ui_db_enter_query => 'أدخل استعلام SELECT هنا...';

  @override
  String ui_db_showing_range(int start, int end) {
    return 'يعرض $start - $end';
  }

  @override
  String ui_db_query_returned(int count) {
    return 'أرجع الاستعلام $count صفاً';
  }

  @override
  String get ui_app_installed_user_apps => 'التطبيقات المستخدمة المثبتة';

  @override
  String get ui_app_system_packages => 'حزم النظام';

  @override
  String get ui_app_backup_apk => 'ملفات APK المحمولة';

  @override
  String get ui_app_precise_storage => 'حساب التخزين الدقيق';

  @override
  String get ui_app_grant_usage_access => 'منح صلاحية الوصول إلى الاستخدام';

  @override
  String get ui_app_usage_access_description =>
      'لعرض الحجم الدقيق لتخزين التطبيقات (APK + البيانات + ذاكرة التخزين المؤقت) بدلاً من حجم المثبت الخام، يرجى تمكين إذن الوصول إلى الاستخدام لـ ZenFile في إعدادات النظام.';

  @override
  String get ui_backup_apk_open_folder => 'فتح مجلد النسخ الاحتياطي';

  @override
  String ui_backup_apk_success_with_path(String path) {
    return 'تم النسخ الاحتياطي إلى $path. فتح المجلد؟';
  }

  @override
  String get ui_backup_apk_open => 'فتح';

  @override
  String get ui_clear_remote_cache_success =>
      'تم مسح ذاكرة التخزين المؤقت البعيدة.';

  @override
  String get ui_clear_remote_cache_failed =>
      'فشل مسح ذاكرة التخزين المؤقت البعيدة.';

  @override
  String get ui_app_system_settings => 'إعدادات النظام / التفاصيل';

  @override
  String get ui_app_restore_install => 'استعادة / تثبيت التطبيق';

  @override
  String get ui_app_size_label => 'الحجم:';

  @override
  String get ui_app_installed_label => 'تاريخ التثبيت:';

  @override
  String get ui_app_backup_date_label => 'تاريخ النسخ:';

  @override
  String get ui_batch_backup_progress =>
      'جارٍ نسخ التطبيقات المحددة احتياطيًا...';

  @override
  String ui_batch_backup_success(int count) {
    return 'تم نسخ $count تطبيق(ات) بنجاح إلى ZenFile/Backups/Apps/';
  }

  @override
  String ui_batch_backup_failed(String error) {
    return 'فشل نسخ بعض التطبيقات احتياطيًا: $error';
  }

  @override
  String get ui_app_search_backup => 'البحث عن نسخ احتياطي...';

  @override
  String get ui_app_sort_by_install_date => 'الفرز حسب تاريخ التثبيت';

  @override
  String get ui_app_no_backup_found => 'لم يتم العثور على نسخ احتياطية';

  @override
  String get ui_app_backup_empty_subtitle =>
      'ستظهر هنا قائمة بملفات APK و APKS التي قمت بنسخها احتياطيًا.';

  @override
  String ui_app_backup_search_not_found(String query) {
    return 'لم نعثر على أي نسخ احتياطية تطابق \"$query\"';
  }

  @override
  String ui_app_backup_size_date(String size, String date) {
    return 'الحجم: $size • تاريخ النسخ الاحتياطي: $date';
  }

  @override
  String get ui_app_split_apk => 'APK مقسم (APKS)';

  @override
  String get ui_app_single_apk => 'APK واحد';

  @override
  String get ui_desktop_lyric => 'كلمات سطح المكتب';

  @override
  String get ui_auto_download_lyrics => 'تنزيل الكلمات تلقائيًا';

  @override
  String get ui_auto_download_lyrics_desc =>
      'البحث تلقائيًا عبر الإنترنت عند عدم وجود كلمات محلية، مع إعطاء الأولوية للكلمات التي تدعم العرض حرفًا بحرف';

  @override
  String get ui_lyric_priority => 'أولوية عرض كلمات الأغاني';

  @override
  String get ui_lyric_priority_desc =>
      'ترتيب القراءة عند وجود كلمات مضمّنة وملف .lrc محلي';

  @override
  String get ui_lyric_priority_embedded => 'الكلمات المضمّنة أولاً';

  @override
  String get ui_lyric_priority_local => 'ملف .lrc المحلي أولاً';

  @override
  String get ui_search_history => 'سجل البحث';

  @override
  String get ui_clear_search_history => 'مسح';

  @override
  String get ui_lyrics_auto_downloaded => 'تم تنزيل الكلمات تلقائيًا';

  @override
  String get msg_overlay_permission_required =>
      'يلزم إذن النافذة العائمة لعرض كلمات سطح المكتب. يرجى منحه في الإعدادات وإعادة المحاولة.';

  @override
  String get msg_notification_permission_denied =>
      'يلزم إذن الإشعارات لعرض لوحة التحكم بالتشغيل. هل تريد فتح الإعدادات لمنحه؟';

  @override
  String get msg_open_settings => 'اذهب إلى الإعدادات';

  @override
  String get msg_notification_not_granted =>
      'إذن الإشعارات غير ممنوح، لذا لا يمكن إظهار إشعار التحكم في التشغيل. يرجى تمكين إذن الإشعارات في الإعدادات.';

  @override
  String get msg_notification_blocked_hint =>
      'الإشعار لا يظهر. قد تكون قناة الإشعارات معطلة أو أن تحسين البطارية يقيّد التشغيل في الخلفية. يرجى التحقق من إذن الإشعارات وإعدادات تحسين البطارية.';

  @override
  String get msg_audio_service_init_failed =>
      'فشل تهيئة خدمة التشغيل في الخلفية، لذا لا يمكن إظهار أزرار التحكم في الإشعارات. يرجى محاولة إعادة تشغيل التطبيق؛ إذا استمرت المشكلة، امسح بيانات التطبيق في إعدادات النظام وأعد الفتح.';

  @override
  String get msg_notification_channel_disabled =>
      'تم تعطيل قناة الإشعارات. انتقل إلى الإعدادات → إدارة التطبيقات → ZenFile → الإشعارات، وابحث عن قناة \"ZenFile Audio Player\" وقم بتمكينها.';

  @override
  String get ui_search_lyrics_online => 'البحث عن كلمات الأغنية عبر الإنترنت';

  @override
  String get ui_lyrics_searching => '正在搜索歌词...';

  @override
  String get ui_lyrics_download_success_enhanced => '增强歌词下载成功！逐字显示已就绪';

  @override
  String get ui_lyrics_download_success => '歌词下载成功';

  @override
  String get ui_lyrics_not_found_online => '未找到匹配的歌词，试试调整歌曲信息后重试';

  @override
  String get ui_lyric_search_source => 'مصدر كلمات الأغاني';

  @override
  String get ui_lyric_source_auto => 'تلقائي';

  @override
  String get ui_lyric_source_qq => 'موسيقى QQ';

  @override
  String get ui_lyric_source_kugou => 'كوغو';

  @override
  String get ui_lyric_source_lrclib => 'LRCLIB';

  @override
  String get ui_lyric_enhanced_tag => 'كلمة بكلمة';

  @override
  String get ui_lyric_plain_tag => 'سطر بسطر';

  @override
  String get ui_lyric_no_result_all_sources =>
      'لم يتم العثور على كلمات في أي مصدر';

  @override
  String get ui_lyric_search_song_title => 'اسم الأغنية';

  @override
  String get ui_lyric_search_artist => 'الفنان';

  @override
  String get msg_rotate_video => 'تدوير الفيديو';

  @override
  String get msg_aspect_fit => 'نسبة العرض الأصلية';

  @override
  String get msg_aspect_fill => 'تمديد للتعبئة';

  @override
  String get msg_aspect_center => 'توسيط';

  @override
  String get msg_aspect_16_9 => '16:9';

  @override
  String get msg_aspect_4_3 => '4:3';

  @override
  String get msg_aspect_custom => 'مخصص';

  @override
  String get msg_aspect_fill_screen => 'ملء الشاشة';

  @override
  String get msg_custom_aspect_ratio => 'نسبة العرض المخصصة';

  @override
  String get drawer_tools => 'أدوات';

  @override
  String get open_with_native => 'فتح بهذا التطبيق';

  @override
  String get open_with_external => 'فتح بالتطبيق الخارجي';

  @override
  String get open_once => 'مرة واحدة فقط';

  @override
  String get open_always => 'دائمًا';

  @override
  String get video_reset_zoom => 'إعادة ضبط التكبير';

  @override
  String get gesture_settings => 'إعدادات الإيماءات';

  @override
  String get long_press_speed => 'سرعة الضغط المطوّل';

  @override
  String get vertical_sides => 'التمرير العمودي';

  @override
  String get brightness_on_left => 'يسار: السطوع، يمين: الصوت';

  @override
  String get volume_on_left => 'يسار: الصوت، يمين: السطوع';

  @override
  String get pick_file_type => 'اختر نوع الملف';

  @override
  String get file_type_text => 'نص';

  @override
  String get file_type_audio => 'صوت';

  @override
  String get file_type_video => 'فيديو';

  @override
  String get file_type_image => 'صورة';

  @override
  String get file_type_text_desc => 'افتح كنص';

  @override
  String get file_type_audio_desc => 'تشغيل كصوت';

  @override
  String get file_type_video_desc => 'تشغيل كفيديو';

  @override
  String get file_type_image_desc => 'عرض كصورة';

  @override
  String get drawer_edit_connection => 'تحرير';

  @override
  String get cat_system => 'النظام';

  @override
  String get cat_backup_restore => 'نسخ احتياطي/استعادة';

  @override
  String get cat_backup_restore_desc => 'نسخ احتياطي';

  @override
  String get cat_storage_volume => 'التخزين';

  @override
  String get ui_columns_per_row => 'الأعمدة لكل صف';

  @override
  String get ui_category_card_style => 'نمط البطاقات';

  @override
  String get ui_category_card_style_filled => 'إطار';

  @override
  String get ui_category_card_style_minimal => 'بسيط';

  @override
  String get ui_category_card_style_list => 'قائمة';

  @override
  String get ui_2columns => '2 أعمدة';

  @override
  String get ui_3columns => '3 أعمدة';

  @override
  String get ui_4columns => '4 أعمدة';

  @override
  String get ui_show_custom_entry => 'مخصص';

  @override
  String get msge8b8e9b3 => 'إجراءات سريعة';

  @override
  String get msg04b7de53 => 'وصول سريع للوظائف الشائعة';

  @override
  String get prop_read => 'Read';

  @override
  String get prop_write => 'Write';

  @override
  String get prop_folder_directory => 'Folder / Directory';

  @override
  String get prop_file => 'File';

  @override
  String prop_contains_format(int folderCount, int fileCount) {
    return '$folderCount subfolder(s), $fileCount file(s)';
  }

  @override
  String get prop_bytes => 'bytes';

  @override
  String prop_items_selected(int count) {
    return '$count items selected';
  }

  @override
  String prop_items_summary(int count, int folderCount, int fileCount) {
    return '$count items ($folderCount folder(s), $fileCount file(s))';
  }

  @override
  String get prop_calc_hash => 'حساب التجزئة';

  @override
  String get prop_md5 => 'MD5';

  @override
  String get prop_sha256 => 'SHA-256';

  @override
  String get prop_hashing => 'جارٍ حساب التجزئة…';

  @override
  String get prop_hash_failed => 'فشل حساب التجزئة';

  @override
  String get prop_tab_checksum => 'المجموع الاختباري';

  @override
  String get prop_sha1 => 'SHA-1';

  @override
  String get prop_checksum_note =>
      'يتم حساب البصمات محليًا على جهازك. لا يتم إرسال أي شيء.';

  @override
  String get prop_verify_hint => 'الصق البصمة الرسمية للمقارنة';

  @override
  String get prop_verify_match => 'مطابق — الملف سليم';

  @override
  String get prop_verify_mismatch =>
      'غير مطابق — قد يكون الملف تالفًا أو معدَّلًا';

  @override
  String get prop_verify_unknown =>
      'تنسيق بصمة غير معروف (المتوقع 32 / 40 / 64 حرفًا سادس عشريًا)';

  @override
  String get msg_add_subtitle => 'إضافة ترجمة';

  @override
  String get msg_subtitle_menu => 'الترجمات';

  @override
  String get msg_subtitle_size => 'حجم الترجمة';

  @override
  String get msg_subtitle_position => 'موضع الترجمة';

  @override
  String get msg_subtitle_pos_top => 'أعلى';

  @override
  String get msg_subtitle_pos_bottom => 'أسفل';

  @override
  String get msg_subtitle_no_background => 'إزالة خلفية الترجمة';

  @override
  String get msg_auto_clean_cache => 'تنظيف ذاكرة التخزين المؤقت تلقائيًا';

  @override
  String get msg_auto_clean_cache_hint => 'اضغط لضبط الفاصل الزمني للتنظيف';

  @override
  String get msg_auto_clean_cache_picker_hint =>
      'اسحب لتحديد الفاصل الزمني للتنظيف';

  @override
  String get msg_cache_clean_unit_day => 'أيام';

  @override
  String get msg_cache_clean_unit_hour => 'ساعات';

  @override
  String get msg_cache_clean_unit_minute => 'دقائق';

  @override
  String get msg_cache_clean_confirm => 'تأكيد';

  @override
  String get msg_quick_actions => 'إجراءات سريعة';

  @override
  String get msg_hwdec => 'HW';

  @override
  String get msg_swdec => 'SW';

  @override
  String get msg_toggle_decode => 'تبديل فك التشفير بالأجهزة/البرمجيات';

  @override
  String get msg_subtitle_on => 'تشغيل الترجمة';

  @override
  String get msg_subtitle_off => 'إيقاف الترجمة';

  @override
  String get msg_no_subtitle => 'لا توجد ترجمة';

  @override
  String get msg_audio_track => 'المسار الصوتي';

  @override
  String get msg_subtitle_track => 'مسار الترجمة';

  @override
  String get msg_no_audio_track => 'لا توجد مسارات صوتية';

  @override
  String get msg_no_subtitle_track => 'لا توجد مسارات ترجمة';

  @override
  String get msg_playlist => 'قائمة التشغيل';

  @override
  String get msg_no_playlist => 'لا توجد قائمة تشغيل';

  @override
  String get msg_slide_to_unlock => 'اسحب / اضغط للفتح';

  @override
  String get msg_seconds_short => 'ث';

  @override
  String msg_long_press_speed(String speed) {
    return 'السرعة ${speed}x';
  }

  @override
  String get log_v1_1_1_line1 => '📹 视频播放器';

  @override
  String get log_v1_1_1_line2 =>
      '支持外挂字幕：自动识别与视频同目录、同文件名的字幕文件（如 .srt、.ass），同时保留手动加载字幕文件的入口。';

  @override
  String get log_v1_1_1_line3 => '新增自定义画面缩放比例，可灵活适配各类异形屏及非标准比例屏幕。';

  @override
  String get log_v1_1_1_line4 => '🎵 音频播放器';

  @override
  String get log_v1_1_1_line5 => '修复了在平板、车机等横屏设备上的界面显示异常问题，提升大屏体验。';

  @override
  String get log_v1_1_1_line6 => '📂 文件浏览与操作';

  @override
  String get log_v1_1_1_line7 => '优化侧滑菜单与快捷操作弹窗的宽度一致性，视觉更统一。';

  @override
  String get log_v1_1_1_line8 => '快捷操作面板中的常用功能现支持折叠/展开，且状态会持久记忆，下次打开保留您的偏好。';

  @override
  String get log_v1_1_1_line9 =>
      '调整文件打开逻辑：点击文件默认使用本应用直接打开；如需切换其他应用，可在选中文件后，通过顶部三点菜单或底部操作栏的\"更多\"选项选择\"打开方式\"。';

  @override
  String get log_v1_1_1_line10 => '🗂️ 分类页界面';

  @override
  String get log_v1_1_1_line11 => '默认布局改为每行4列，显示更紧凑高效。';

  @override
  String get log_v1_1_1_line12 => '您可在\"自定义快捷方式\"设置中自由切换每行3列或4列。';

  @override
  String get log_v1_1_1_line13 => '支持长按分类图标并拖拽，随意调整类别排列顺序。';

  @override
  String get ui_close_category => 'إيقاف الفئة';

  @override
  String get ui_open_category => 'تفعيل الفئة';

  @override
  String get msg_custom_scan_paths => 'مسوحات مخصصة';

  @override
  String get notification_web_share_local_title =>
      'ZenFile مشاركة الويب المحلية';

  @override
  String get notification_web_share_internet_title =>
      'ZenFile مشاركة الويب عبر الإنترنت';

  @override
  String notification_web_share_running(Object url) {
    return 'يعمل على $url';
  }

  @override
  String get notification_ftp_title => 'ZenFile خادم FTP';

  @override
  String notification_ftp_running(Object ip, Object port) {
    return 'يعمل على ftp://$ip:$port';
  }

  @override
  String get ui_download_links => 'روابط التحميل';

  @override
  String get msg_editor_lines => 'سطر';

  @override
  String get msg_editor_modified => 'تم التعديل';

  @override
  String get go_to_path => 'الانتقال إلى المسار';

  @override
  String get copy_path => 'نسخ المسار';

  @override
  String get enter_path_hint => 'أدخل المسار المطلق...';

  @override
  String get breadcrumb_context_title => 'خيارات مسار التصفح';

  @override
  String get ui_instrumental_track_hint =>
      'هذا المسار لا يحتوي على كلمات، استمتع بالموسيقى.';

  @override
  String get changelog_section_new => '✨ New Features';

  @override
  String get changelog_section_optimizations => '🔧 Optimizations';

  @override
  String get changelog_section_fixes => '🐛 Bug Fixes';

  @override
  String get changelog_section_known_issues => '⚠️ Known Issues';

  @override
  String get changelog_v1127_new_1 =>
      'المفضلة: إضافة زر \'+\' لإضافة مسارات/أسماء مخصصة يدويًا إلى المفضلة، مجمعة حسب الفئة.';

  @override
  String get changelog_v1127_new_2 =>
      'المفضلة: أصبح يمكن الآن تحرير عناصر المفضلة (الاسم/المسار/المجموعة)؛ وتدعم المجموعات الطي/التوسيع مع الحفظ.';

  @override
  String get changelog_v1127_new_3 =>
      'المفضلة: أصبح بإمكان جميع نقاط الإضافة (قائمة النقاط الثلاث / الضغط المطول / زر \'+\' العلوي) اختيار مجموعة؛ اضغط مطولاً على مجموعة لإعادة تسميتها/حذفها، واضغط مطولاً على عنصر لتحريره/حذفه.';

  @override
  String get changelog_v1127_opt_1 =>
      'إصلاح منهجي لبطء الواجهة على Android 15/16 (تجنب الرجوع إلى Impeller في طبقة العرض + طبقة الإدخال/الإخراج + طبقة فك التشفير، تحسين ثلاثي الأبعاد).';

  @override
  String get changelog_v1127_fix_1 =>
      'إصلاح عدم ظهور منتقي المجموعة عند إجراء \'إضافة إلى المفضلة\' في وضع التحديد.';

  @override
  String get changelog_v1127_known_1 =>
      'قد لا يزال تشغيل الفيديو عن بُعد عبر SMB / FTP / SFTP متقطعاً في بعض الحالات؛ التحسين مستمر.';

  @override
  String get batch_rename_title => 'Batch Rename';

  @override
  String batch_rename_subtitle(Object count) {
    return 'Configuring $count items';
  }

  @override
  String get batch_rename_empty_preview => '(Empty)';

  @override
  String batch_rename_tooltip_basename(Object n) {
    return 'Filename without extension ($n)';
  }

  @override
  String batch_rename_tooltip_ext_with_dot(Object de) {
    return 'Extension with dot ($de)';
  }

  @override
  String batch_rename_tooltip_ext_no_dot(Object e) {
    return 'Extension without dot ($e)';
  }

  @override
  String batch_rename_tooltip_full_name(Object N) {
    return 'Full filename with extension ($N)';
  }

  @override
  String get batch_rename_hint_pattern => 'e.g.: Image_#';

  @override
  String get batch_rename_hint_extension => 'txt';

  @override
  String get batch_rename_label_padding => 'Padding';

  @override
  String get batch_rename_hint_padding => 'e.g.: 3';

  @override
  String get batch_rename_hint_start => 'e.g.: 1';

  @override
  String get batch_rename_hint_find => 'Search term';

  @override
  String get batch_rename_label_fewer_options => 'Fewer options';

  @override
  String get batch_rename_btn_preview => 'Preview';

  @override
  String get batch_rename_btn_cancel => 'Cancel';

  @override
  String get batch_rename_btn_confirm => 'Confirm';

  @override
  String batch_rename_preview_subtitle(Object count) {
    return 'Viewing $count items';
  }

  @override
  String get batch_rename_btn_apply => 'Apply Changes';

  @override
  String get msg_pdf_quick_presets => 'إعدادات الأداء السريعة';

  @override
  String get msg_pdf_smooth_mode => 'الوضع السلس';

  @override
  String get msg_pdf_detail_tuning => 'خيارات الضبط التفصيلي';

  @override
  String get msg_pdf_large_title => 'ملف PDF كبير الحجم';

  @override
  String msg_pdf_large_body(String size) {
    return 'حجم الملف حوالي $size. يتعيّن على العارض المدمج تحليل المستند بالكامل وقد يُعتبر غير مستجيب. يُنصح بفتحه بتطبيق آخر.';
  }

  @override
  String get msg_pdf_large_try_inline => 'المحاولة بالعارض المدمج على أي حال';

  @override
  String get msg_pdf_large_render_failed =>
      'التحميل المدمج غير متاح، افتح باستخدام تطبيق آخر';

  @override
  String get msg_pdf_large_empty =>
      'لا يحتوي هذا الملف PDF على صفحات قابلة للقراءة';

  @override
  String get msg_pdf_single_page_scroll => 'صفحة واحدة (تمرير صفحة بصفحة)';

  @override
  String get msg_pdf_horizontal_scroll => 'أفقي (تمرير من اليسار إلى اليمين)';

  @override
  String get msg_pdf_continuous => 'متواصل';

  @override
  String get msg_pdf_single_page => 'واحدة';

  @override
  String get msg_pdf_vertical => 'عمودي';

  @override
  String get msg_pdf_horizontal => 'أفقي';

  @override
  String get changelog_v1125_new_1 =>
      'زر كلمات الأغاني في مشغّل الصوت يتنقّل الآن بين أربع حالات، وتم دمج التشغيل العشوائي في زر وضع التشغيل.';

  @override
  String get changelog_v1125_opt_1 =>
      'تحسين جدولة فحص الوسائط عند بدء التشغيل (التزامن والتقييد) لتخفيف تجمّد التطبيق بعد ثوانٍ من فتحه على بعض الأجهزة.';

  @override
  String get changelog_v1125_opt_2 =>
      'تعرض فئة «الشبكة» الآن عدد الخوادم المحفوظة في الوقت الفعلي.';

  @override
  String get changelog_v1125_opt_3 =>
      'تمت ترجمة نص العدد في صفحات الفئات وعنوان «اختيار محرك التخزين».';

  @override
  String get changelog_v1125_fix_1 =>
      'إصلاح عدم ظهور نافذة إذن «الوصول إلى جميع الملفات» مجددًا بعد مسح بيانات التطبيق، مما كان يسبب انهيار التطبيق عند فتح ملفات الصوت.';

  @override
  String get changelog_v1125_fix_2 =>
      'إصلاح عدم ظهور بطاقة التحكم بالوسائط في الإشعارات على Android 13+ و Android 11 (إنشاء قناة الإشعارات مبكرًا وتفريع منطق حالة التشغيل حسب إصدار النظام).';

  @override
  String get changelog_v1125_fix_3 =>
      'إصلاح تعذّر إلغاء تحديد العناصر المحددة في عرض الشبكة بصفحة الفئات بالنقر مرة أخرى.';

  @override
  String get changelog_v1125_fix_4 =>
      'تحسين استقرار بث الفيديو عن بُعد عبر SMB / FTP / SFTP، وإصلاح تجمّد الصورة بعد ثوانٍ من التشغيل وانهيار التطبيق في النهاية.';

  @override
  String get changelog_v1125_known_1 =>
      'قد يظل تشغيل الفيديو عن بُعد عبر SMB / FTP / SFTP متقطعًا في بعض الحالات؛ التحسين مستمر.';

  @override
  String get changelog_v1126_opt_1 =>
      'تسريع تنزيلات SMB: إزالة الجلب المسبق المزدوج المخزن مؤقتاً والانتقال إلى قراءة/كتابة متسلسلة أحادية المسار، مما حسّن بشكل كبير سرعة نقل الملفات الكبيرة.';

  @override
  String get changelog_v1126_opt_2 =>
      'أُزيلت مجموعة الأيقونات الاحتياطية، مما قلّل بشكل ملحوظ من حجم تثبيت التطبيق (APK).';

  @override
  String get changelog_v1126_opt_3 =>
      'تحسينات طفيفة: زر النقاط الثلاث في قائمة «الشبكة» بالدرج أصبح الآن بمحاذاة اليمين، وعناوين صفحة الإجراءات السريعة تلتف تلقائياً.';

  @override
  String get changelog_v1126_fix_1 =>
      'أصلحنا مشكلة اقتصار سرعة تنزيل FTP خطأً على 30-40 ميجابايت/ث (بسبب فاصل تفريغ الكتابة القصير جداً).';

  @override
  String get changelog_v1126_fix_2 =>
      'أصلحنا ثلاث مشكلات في العملاء البعيدين (SMB/FTP/SFTP): إلغاء النقل، وتلعثم القائمة، وتحديث الصفحة.';

  @override
  String get changelog_v1126_fix_3 =>
      'أصلحنا الأخطاء الناتجة عن مراجع openlist المتبقية.';

  @override
  String get changelog_v1126_known_1 =>
      'قد لا يزال تشغيل الفيديو عن بُعد عبر SMB / FTP / SFTP متقطعاً في بعض الحالات؛ التحسين مستمر.';

  @override
  String get ui_select_backup_path => 'مسار نسخ احتياطي مخصص';

  @override
  String get ui_backup_path_local => 'محلي';

  @override
  String get ui_backup_path_remote => 'بعيد';

  @override
  String get ui_select_remote_connection => 'اختيار اتصال بعيد';

  @override
  String get ui_no_backup_files => 'لا توجد ملفات نسخ احتياطي';

  @override
  String get ui_please_select_backup_file =>
      'يرجى اختيار ملف نسخ احتياطي للاستعادة';

  @override
  String get ui_restore_restart_title => 'إعادة التشغيل مطلوبة';

  @override
  String get ui_restore_restart_message =>
      'بعض الإعدادات تتطلب إعادة تشغيل التطبيق لتصبح نافذة. هل تريد إعادة التشغيل الآن؟';

  @override
  String get ui_restart => 'إعادة التشغيل';

  @override
  String get ui_later => 'لاحقاً';

  @override
  String get ui_parent_directory => 'المجلد الأعلى';

  @override
  String get ui_compress_progress => '正在压缩';

  @override
  String get ui_extract_progress => '正在解压';

  @override
  String get ui_speed => 'السرعة';

  @override
  String get ui_file_size => 'حجم الملف';

  @override
  String get changelog_v1128_new_1 =>
      'إضافة زر تبديل نافذة واحدة/مزدوجة في الإجراءات السريعة، متزامن مع الإعدادات ← متصفح الملفات ← الشاشة المقسمة';

  @override
  String get changelog_v1128_new_2 =>
      'خيارات الفرز والتصفية تدعم التصفية متعددة الفئات (صور/فيديو/صوت/مستندات/أرشيف/حزم/أخرى قابلة للدمج) مع تذكر التصفية';

  @override
  String get changelog_v1128_new_3 =>
      'إضافة اختصار النسخ الاحتياطي/الاستعادة في صفحة الفئات، مفعّل افتراضياً';

  @override
  String get changelog_v1128_new_4 =>
      'عرض شارة سحابية على الملفات والمجلدات البعيدة؛ إضافة مفتاح \'إظهار شارة السحابة البعيدة\'';

  @override
  String get changelog_v1128_opt_1 =>
      'ضغط الملفات الكبيرة أو المتعددة لا يتعطل بعد الآن: ضغط/فك تدفقي (~1MB ذاكرة) مع حماية حد الذاكرة وتقسيم/دمج الأجزاء';

  @override
  String get changelog_v1128_opt_2 =>
      'تشغيل فيديو بعيد (SMB/FTP/SFTP) أكثر سلاسة، دون تقطّع';

  @override
  String get changelog_v1128_opt_3 =>
      'في وضع النافذة المزدوجة، الفرز والحجم/التباعد والتصفية تُطبّق على كلا الجزأين';

  @override
  String get changelog_v1128_opt_4 =>
      'توحيد أيقونات الفئات بلون سمة التطبيق؛ كل فئة تعرض الحجم المستخدم';

  @override
  String get changelog_v1128_opt_5 =>
      'البحث العام يبدأ من المجلد الحالي (يتحول إلى عام عند جذر التخزين)';

  @override
  String get changelog_v1128_fix_1 =>
      'إصلاح بقاء التصفية محفوظة بعد إيقاف \'تذكّر التصفية\'';

  @override
  String get changelog_v1128_known_1 =>
      'تعديل الحجم/التباعد غير فعّال بعد في وضع النافذة المزدوجة (سيتحسّن لاحقاً)';

  @override
  String get changelog_v1129_opt_1 =>
      'Merged the separate \"Categories\" and \"Browse\" buttons in the category/browse page navigation into a single centered toggle (shows \"Browse\" on the categories page, \"Categories\" on the browse page).';

  @override
  String get changelog_v1129_opt_2 =>
      'When renaming a file, the filename body (without extension) is now auto-selected with the cursor placed before the extension, preventing accidental extension changes. Covers all entry points: 3-dot menu, long-press menu, image viewer, global search, selection mode, remote, and conflict dialog.';

  @override
  String get changelog_v1129_opt_3 =>
      'Fixed preview of large archive images (>4MB) and added swipe-to-switch between images; a single failed preview no longer breaks the whole group.';

  @override
  String get changelog_v1129_opt_4 =>
      'Remote media thumbnails now use concurrency throttling and unique temp filenames for more stable loading without cross-mixing.';

  @override
  String get changelog_v1129_opt_5 =>
      'Hide the remote cloud badge in split-screen (dual-pane) mode for a cleaner UI.';

  @override
  String get changelog_v1129_opt_6 =>
      'Swapped the icons of the \"Images\" and \"Screenshots\" categories (Images now shows a camera icon, Screenshots shows an image icon).';

  @override
  String get changelog_v1129_fix_1 =>
      'Fixed thumbnails not refreshing for same-named files, and cross-mixing of thumbnails between remote and local same-named files.';

  @override
  String get changelog_v1129_fix_2 =>
      'Fixed the issue where tapping \"OK\" after extracting an archive did not navigate to the extracted folder.';

  @override
  String get changelog_v1129_fix_3 =>
      'Fixed the remote folder \"item count\" always showing 0.';

  @override
  String get changelog_v1129_fix_4 =>
      'Fixed single-pane mode overwriting an already-open remote connection when opening a new one, and the remote tab title not being fixed to the connection name.';

  @override
  String get changelog_v1129_fix_5 =>
      'Fixed breadcrumb horizontal swipe accidentally triggering page switching in the browse page.';

  @override
  String get changelog_v1129_fix_6 =>
      'Fixed long-press dragging of category tiles accidentally triggering left/right page switching.';

  @override
  String get changelog_v1129_fix_7 =>
      'Fixed screenshots disappearing after drilling into a folder under the Images category\'s folder view.';

  @override
  String get changelog_v1129_fix_8 =>
      'Fixed archive image preview failing entirely due to name normalization mismatch, and missing feedback on extraction failure.';

  @override
  String get changelog_v1129_fix_9 =>
      'Global search empty state and delete confirmation texts now support multiple languages (removed hardcoded English).';

  @override
  String get changelog_v1129_known_1 =>
      'SMB / FTP / SFTP remote video playback may still stutter in some scenarios; optimization is ongoing.';

  @override
  String get ui_global_search_hint => 'البحث عن الملفات والتطبيقات والإعدادات';

  @override
  String get ui_delete_item_confirm =>
      'هل أنت متأكد أنك تريد حذف هذا العنصر؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String ui_delete_items_confirm(int count) {
    return 'هل أنت متأكد أنك تريد حذف $count عناصر محددة؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get changelog_v1130_new_1 =>
      'رمز حماية الاتصالات البعيدة: بعد تعيين رمز PIN من 4 أرقام، يتطلب الوصول إلى الخوادم البعيدة المحفوظة ودخول صفحة التحرير وتبديل الفئة إلى النطاق البعيد إلغاء القفل أولاً، حمايةً لخصوصية البيانات البعيدة';

  @override
  String get changelog_v1130_new_2 =>
      'مفتاح تبديل «محلي/بعيد» في صفحة الفئات: جميع الفئات التي تدعم المجلدات البعيدة يمكنها التبديل بشكل مستقل بين المحتوى المحلي والبعيد';

  @override
  String get changelog_v1130_new_3 =>
      'ميزة النسخ الاحتياطي (محلي→بعيد): تدعم «النسخ التلقائي» و«النسخ الآن»؛ يُفعَّل اكتشاف الملفات الجديدة تلقائياً، وتُنسخ ملفات الفئة نفسها فقط';

  @override
  String get changelog_v1130_new_4 =>
      'معالج الاتصال البعيد يضيف زر «اختبار» للتحقق من الاتصال قبل حفظ الإعدادات';

  @override
  String get changelog_v1130_new_5 =>
      'قائمة فئات الفيديو/الصوت: مفتاح جديد «إظهار أدوات التحكم بالمشغل»';

  @override
  String get changelog_v1130_new_6 =>
      'توحيد نافذة «فتح باستخدام»: تعرض صفحات التصفح/الأحدث/الفئات منتقي التطبيق المدمج من قوائم النقاط الثلاث والضغط الطويل';

  @override
  String get changelog_v1130_new_7 =>
      'للملفات ذات التنسيق غير المعروف، يعرض «فتح بهذا التطبيق» منتقي نوع (نص/صوت/فيديو/صورة) ثم يفتح بالعارض المدمج';

  @override
  String get changelog_v1130_opt_1 =>
      'تم دمج زرّي «الفئات» و«تصفح»؛ التبديل بالنقر على الوسط';

  @override
  String get changelog_v1130_opt_2 =>
      'عند إعادة التسمية يُحدد اسم الملف تلقائياً (بدون الامتداد) ويوضع المؤشر قبل الامتداد';

  @override
  String get changelog_v1130_opt_3 =>
      'دمج مفتاح تبديل الشبكة/القائمة في قائمة الترتيب';

  @override
  String get changelog_v1130_opt_4 =>
      'تتذكر كل فئة على حدة وضع عرض «المجلدات/كل العناصر»؛ الفيديو/الصوت افتراضياً بعرض المجلدات';

  @override
  String get changelog_v1130_opt_5 =>
      'فئة التنزيلات تدعم النسخ الاحتياطي البعيد';

  @override
  String get changelog_v1130_opt_6 =>
      'تحميل الصور المصغرة البعيدة للصور/الفيديو عند الحاجة';

  @override
  String get changelog_v1130_opt_7 =>
      'يستثني الفحص المحلي مجلدات ذاكرة التخزين المؤقت؛ إصلاح تكرار الصور المحلية بعد عرض الصور المصغرة البعيدة';

  @override
  String get changelog_v1130_opt_8 =>
      'قائمة النقاط الثلاث والضغط الطويل للملفات البعيدة: الحذف/إعادة التسمية/النسخ/القص/تحديد الموقع بالجملة تعمل';

  @override
  String get changelog_v1130_opt_9 =>
      'التنقل في المجلدات البعيدة يحافظ على هيكل المجلدات (المجلدات الجذر مثل DCIM/Pictures)';

  @override
  String get changelog_v1130_fix_1 =>
      'إصلاح: سوء تقييم أذونات التخزين في MIUI كان يسبب حلقة نافذة عند بدء التشغيل';

  @override
  String get changelog_v1130_fix_2 =>
      'إصلاح: السحب بالضغط الطويل في صفحة الفئات كان يبدل الصفحات دون قصد';

  @override
  String get changelog_v1130_fix_3 =>
      'إصلاح: اختفاء لقطات الشاشة بعد التنقل «حسب المجلدات» في فئة الصور';

  @override
  String get ui_remote_guard => 'الحماية عن بُعد';

  @override
  String get ui_remote_guard_desc =>
      'Set a password to protect remote server access. Enter it after app launch or manual lock.';

  @override
  String get ui_remote_guard_enabled => 'مُفعّل';

  @override
  String get ui_remote_guard_disabled => 'معطّل';

  @override
  String get ui_remote_guard_set_pin => 'تعيين رمز PIN';

  @override
  String get ui_remote_guard_enter_pin => 'أدخل رمز PIN';

  @override
  String get ui_remote_guard_confirm_pin => 'تأكيد رمز PIN';

  @override
  String get ui_remote_guard_pin_mismatch =>
      'رمزا PIN غير متطابقين. حاول مرة أخرى.';

  @override
  String get ui_remote_guard_wrong_pin => 'رمز PIN غير صحيح. حاول مرة أخرى.';

  @override
  String get ui_remote_guard_change_pin => 'تغيير كلمة المرور';

  @override
  String get ui_remote_guard_pin_hint => 'كلمة مرور (أحرف أو أرقام أو رموز)';

  @override
  String get ui_remote_guard_lock_now => 'قفل الآن';

  @override
  String get ui_remote_guard_lock_now_desc =>
      'بعد القفل، يجب إدخال رمز PIN للوصول إلى الخوادم البعيدة.';

  @override
  String get ui_security_settings => 'إعدادات الأمان';

  @override
  String get ui_remote_guard_switch_desc =>
      'الخوادم البعيدة المحفوظة محمية; يلزم رمز PIN قبل الوصول';

  @override
  String get ui_app_lock => 'حماية تشغيل التطبيق';

  @override
  String get ui_app_lock_desc =>
      'Require your password to unlock the app each time it launches';

  @override
  String get ui_app_lock_set_pin_first => 'Set a password before enabling';

  @override
  String get ui_remote_guard_enter_current_pin => 'أدخل رمز PIN الحالي';

  @override
  String get ui_remote_guard_reencrypting => 'إعادة تشفير الملفات المخفية…';

  @override
  String get ui_remote_guard_pin_changed => 'تم تغيير رمز PIN';

  @override
  String get ui_remote_guard_change_pin_failed =>
      'تعذّرت إعادة تشفير بعض الملفات، لم يتغير رمز PIN';

  @override
  String get ui_change_vault_pin_desc =>
      'تغيير كلمة مرور الأمان وفتح الخزنة. لا تتأثر الملفات المشفرة';

  @override
  String get ui_auto_backup => 'النسخ الاحتياطي التلقائي';

  @override
  String get ui_backup => 'نسخ احتياطي';

  @override
  String get ui_backup_now => 'نسخ احتياطي الآن';

  @override
  String get ui_local => 'محلي';

  @override
  String get ui_no_remote_path => 'لم تتم إضافة مسار مخصص للخادم البعيد';

  @override
  String get ui_remote => 'بعيد';

  @override
  String get ui_sync_done => 'اكتمل النسخ الاحتياطي';

  @override
  String get ui_syncing => 'جارٍ النسخ الاحتياطي...';

  @override
  String get ui_test => 'اختبار';

  @override
  String get ui_test_failed => 'فشل الاختبار';

  @override
  String get ui_test_failed_reason => 'سبب الفشل';

  @override
  String get ui_test_success => 'نجح الاختبار';

  @override
  String get ui_test_success_desc => 'تم الاتصال بنجاح، إعدادات الخادم صحيحة';

  @override
  String get ui_show_remote_files => 'إظهار الملفات البعيدة';

  @override
  String get ui_hide_remote_files => 'إخفاء الملفات البعيدة';

  @override
  String get changelog_v1130_new_8 =>
      'أضاف مشغل الفيديو مفتاح تبديل للفك البرمجي/العتادي، مما يتيح لك الموازنة بين الجودة والأداء حسب قدرات فك الجهاز.';

  @override
  String get changelog_v1130_new_9 =>
      'تعرض صفحة الفئة الآن إشعارًا «اكتمل التحديث» بعد التحديث، مع دعم متعدد اللغات.';

  @override
  String get changelog_v1130_opt_10 =>
      'تستخدم الصور/الفيديو/لقحات الشاشة الآن ذاكرة تخزين مؤقت على القرص: تظهر الفئات فورًا عند التشغيل دون إعادة مسح مكتبة الوسائط في كل مرة (يحل مشكلة الانتظار ~1 دقيقة على الأجهزة ذات التخزين الكبير والملفات الكثيرة).';

  @override
  String get changelog_v1130_opt_11 =>
      'أصبحت أعداد الفئات دقيقة فورًا: يتم تحديث الأعداد والقوائم مباشرة بعد استعادة الذاكرة المؤقتة، دون عرض أرقام قديمة من التشغيل السابق.';

  @override
  String get changelog_v1130_opt_12 =>
      'أصبح تحميل الصوت حصريًا أولًا: يُحمّل الصوت قبل الفيديو/الصور، لتجنب تنافس مكتبة الوسائط على الأجهزة الكبيرة الذي يؤدي إلى إفراغ الصوت إلى صفر.';

  @override
  String get changelog_v1130_opt_13 =>
      'أصبحت ذاكرة فهرس الصوت تُكتب كتابة ذرية + فك في مؤشر منعزل: المقاطعة أثناء الكتابة لا تترك ملفًا تالفًا، والخيط الرئيسي لم يعد يعلق أو يواجه OOM مع الذاكرات الضخمة.';

  @override
  String get changelog_v1130_opt_14 =>
      'تحافظ محاولات إعادة تحميل الصوت الآن على أكبر مجموعة نتائج، لمنع نتيجة جزئية (أثناء انشغال مكتبة الوسائط) من الكتابة فوق المحتوى المعروض.';

  @override
  String get changelog_v1130_fix_4 =>
      'أصلحنا على الأجهزة ذات التخزين الكبير (مثل 512 جيجابايت وآلاف الملفات الوسائطية) حيث كانت فئة الصوت تُفرغ بعد التشغيل وتختفي بعد اكتمال تحميل الفيديو/الصور.';

  @override
  String get changelog_v1130_fix_5 =>
      'أصلحنا أخطاء ترجمة بناء الإصدار (طريقة استدعاء SongModel.getMap، VideoController ليس له dispose()).';

  @override
  String get changelog_v1131_fix_1 =>
      'Fixed residual blank icons on category page after deleting files from browse page or other apps (new pruneDeletedMediaPaths + pruneDeletedMedia instant pruning mechanism)';

  @override
  String get changelog_v1131_fix_2 =>
      'Fixed residual blank icons for non-media categories (Documents/Archives/Downloads/APKs) after delete or move in browse page';

  @override
  String get changelog_v1131_fix_3 =>
      'Fixed category total size \"shows ~1 second → zeros out → reload restores\" flicker on startup';

  @override
  String get changelog_v1131_fix_4 =>
      'Fixed category \"Select All\" mixing remote/local files (local page selects local only, remote page selects remote only)';

  @override
  String get changelog_v1131_fix_5 =>
      'Fixed remote file deletion not refreshing the list';

  @override
  String get changelog_v1131_fix_6 =>
      'Fixed image viewer residual siblingItems preview after delete, list not refreshing after 3-dot menu delete, and local delete thumbnail cache invalidation';

  @override
  String get changelog_v1131_fix_7 =>
      'Fixed remote image residual thumbnail after delete, \"Show in Location\" navigating to local cache path instead of remote, and delete only removing local cache not remote original';

  @override
  String get changelog_v1131_fix_8 =>
      'Fixed image viewer 3-dot menu \"Show in Location\" not navigating';

  @override
  String get changelog_v1131_fix_9 =>
      'Fixed long-press batch backup APK SnackBar not showing, progress dialog stuck (multiple iterations, final solution uses rootNavigator + backupDialogOpen flag), and unable to cancel via back key';

  @override
  String get changelog_v1131_fix_10 =>
      'Added \"Open Location\" button to backed-up APK popup; fixed issue requiring manual back press to see navigation (now popUntil(isFirst) then switch Tab)';

  @override
  String get changelog_v1131_fix_11 =>
      'Changed batch action bar \"Clear\" button to \"Cancel\"; backup/share/uninstall buttons now use multilingual translations instead of hardcoded Chinese';

  @override
  String get changelog_v1131_fix_12 =>
      'Fixed refresh button not scanning non-media files (APK not loading), corrected category branch logic and added onlyApk parameter for supplementary scan';

  @override
  String get changelog_v1131_fix_13 =>
      'Simplified \"Change PIN\" entry: tap on vault home goes directly to number pad, removed redundant \"Remote Guard\" toggle and \"Lock Now\" from remote guard page';

  @override
  String get changelog_v1131_fix_14 =>
      'Fixed auto-backup toggle not taking effect (new _autoSyncTriggered guard); fixed remote delete-then-backup falsely reporting success';

  @override
  String get changelog_v1131_fix_15 =>
      'Fixed browse page Tab bar horizontal swipe accidentally triggering page switch (new tabBarInteracting flag + Listener protection)';

  @override
  String get changelog_v1131_fix_16 =>
      'Added ui_app_open_location, ui_batch_backup, ui_batch_share, ui_batch_uninstall, ui_batch_uninstall_confirm translation keys, all 10 languages covered';

  @override
  String get changelog_v1132_new_1 =>
      'Wake on LAN (WOL): New entry in Drawer → Tools. Add/Edit/Delete devices (name, MAC address, broadcast address, port), send magic packets to wake devices on LAN. Device list persisted locally. Full 10-language localization.';

  @override
  String get changelog_v1132_new_2 =>
      'Image Editor: New \'Edit\' button on image viewer page (top toolbar + 3-dot menu). 5 editing tabs: Adjust (brightness/contrast/saturation), Filters (original/B&W/sepia/vintage/cool/warm), Resize (exact dimensions + lock aspect ratio + 6 ID-photo presets: Passport 413×531, 1-inch 295×413, 2-inch 413×579, Small 1-inch 260×378, Large 1-inch 390×567, US Visa 600×600), Rotate & Flip (90°/180°/270° + horizontal/vertical), Crop (handle gestures + aspect ratio constraints).';

  @override
  String get changelog_v1132_new_3 =>
      'One-tap Metadata Removal: New \'Remove Metadata\' option in image viewer 3-dot menu. Re-encodes image stripping EXIF/GPS/ICC metadata, saves as new file.';

  @override
  String get changelog_v1132_new_4 =>
      'Immersive Info Bar: Image viewer shows filename·dimensions·size·format on touch; Properties dialog adds Dimensions row.';

  @override
  String get changelog_v1132_fix_1 =>
      'Fixed Select All button in category page cross-selecting files from other folders when browsing by folder: Images/Videos/Audios/Screenshots/Documents/Archives/Downloads/APKs — 8 categories now only select files within the current folder when in folder view; Select All selects all files only in \'All Items\' view.';

  @override
  String get changelog_v1132_fix_2 =>
      'Fixed Select All button failing to select files in the Screenshots folder (DCIM/Screenshots) when browsing by folder in the Images category.';

  @override
  String get changelog_v1132_fix_3 =>
      'Fixed \'Show in Location\' not navigating to the browse page for images/screenshots (works for both local and remote paths).';

  @override
  String get changelog_v1132_fix_4 =>
      'Fixed batch operation backup button title showing \'Backing up...\' (changed to \'Backup\', updated across all 10 languages).';

  @override
  String get changelog_v1132_fix_5 =>
      'Fixed image viewer Dismissible widget missing closing bracket causing compile errors.';

  @override
  String get changelog_v1132_fix_6 =>
      'Fixed Select All in category page mixing remote/local files (now filters by current scope).';

  @override
  String get changelog_v1132_fix_7 =>
      'Fixed residual blank icons on category page after deleting or moving files in non-media categories (Documents/Archives/Downloads/APKs).';

  @override
  String get changelog_v1132_fix_8 =>
      'Fixed residual thumbnails and unsynchronized siblingItems after deleting remote images.';

  @override
  String get changelog_v1132_fix_9 =>
      'Fixed category total size flickering \'shows ~1s → zeros out → reload restores\' on startup.';

  @override
  String get changelog_v1132_fix_10 =>
      'Fixed tab bar horizontal swipe accidentally triggering page switch (new tabBarInteracting flag).';

  @override
  String get changelog_v1132_fix_11 =>
      'Fixed auto-backup toggle not taking effect (new _autoSyncTriggered guard + isLoaded check).';

  @override
  String get changelog_v1132_fix_12 =>
      'Fixed backup logic errors (re-uploads missing remote files instead of discarding records).';

  @override
  String get changelog_v1132_fix_13 =>
      'Fixed \'Open Location\' requiring manual back press to see navigation (now uses popUntil(isFirst) to navigate home directly).';

  @override
  String get changelog_v1132_fix_14 =>
      'Fixed refresh button not scanning non-media files (APKs not loading), corrected category branch logic and added onlyApk parameter.';

  @override
  String get changelog_v1132_fix_15 =>
      'Fixed batch backup progress dialog stuck and not dismissing (switched to rootNavigator mode + backupDialogOpen flag).';

  @override
  String get ui_batch_backup => 'نسخ احتياطي';

  @override
  String get ui_batch_share => 'مشاركة';

  @override
  String get ui_batch_uninstall => 'إلغاء التثبيت';

  @override
  String ui_batch_uninstall_confirm(Object count) {
    return 'هل تريد إلغاء تثبيت $count تطبيقات المحددة؟';
  }

  @override
  String get ui_app_open_location => 'تحديد الموقع';

  @override
  String get img_dimensions => 'الأبعاد';

  @override
  String get edit_image => 'Edit Image';

  @override
  String get editor_adjust => 'Adjust';

  @override
  String get editor_filters => 'Filters';

  @override
  String get editor_resize => 'Resize';

  @override
  String get editor_crop => 'Crop';

  @override
  String get ui_draw => 'رسم';

  @override
  String get ui_edit => 'تحرير';

  @override
  String get ui_color => 'لون';

  @override
  String get ui_width => 'السماكة';

  @override
  String get ui_text => 'نص';

  @override
  String get ui_rect => 'مستطيل';

  @override
  String get ui_ellipse => 'بيضاوي';

  @override
  String get ui_line => 'خط';

  @override
  String get ui_mosaic => 'فسيفساء';

  @override
  String get ui_pen => 'قلم';

  @override
  String get ui_arrow => 'سهم';

  @override
  String get ui_brush_size => 'حجم الفرشاة';

  @override
  String get editor_rotate_flip => 'Rotate & Flip';

  @override
  String get editor_flip => 'قلب';

  @override
  String get editor_brightness => 'Brightness';

  @override
  String get editor_contrast => 'Contrast';

  @override
  String get editor_saturation => 'Saturation';

  @override
  String get editor_exact_dimensions => 'Exact Dimensions';

  @override
  String get editor_width => 'Width';

  @override
  String get editor_height => 'Height';

  @override
  String get editor_lock_ratio => 'Lock aspect ratio';

  @override
  String get editor_passport_413_531 => 'جواز سفر';

  @override
  String get editor_preset_1inch => '1 بوصة';

  @override
  String get editor_preset_2inch => '2 بوصة';

  @override
  String get editor_preset_small_1inch => '1 بوصة صغيرة';

  @override
  String get editor_preset_large_1inch => '1 بوصة كبيرة';

  @override
  String get editor_preset_us_visa => 'تأشيرة أمريكية';

  @override
  String get editor_id_presets => 'إعدادات الصور';

  @override
  String get editor_quality => 'الجودة (حجم الملف)';

  @override
  String get editor_mode_pixel => 'بكسل';

  @override
  String get editor_mode_physical => 'الحجم الفعلي';

  @override
  String get editor_physical_title => 'الحجم الفعلي → بكسل (تحويل DPI)';

  @override
  String get editor_width_mm => 'العرض (مم)';

  @override
  String get editor_height_mm => 'الارتفاع (مم)';

  @override
  String get editor_dpi => 'DPI';

  @override
  String get editor_preset_id_photo => 'صورة شخصية 35×25mm';

  @override
  String get editor_preset_passport => 'جواز سفر 35×45mm';

  @override
  String get editor_preset_us_visa_mm => 'تأشيرة أمريكية 51×51mm';

  @override
  String editor_pixel_auto(int w, int h) {
    return '→ $w × $h px';
  }

  @override
  String get editor_pixel_result => 'بكسل (تلقائي)';

  @override
  String get editor_width_px => 'العرض (px)';

  @override
  String get editor_height_px => 'الارتفاع (px)';

  @override
  String get editor_file_size_limit_title => 'حد حجم الملف (JPEG)';

  @override
  String get editor_file_size_limit_label =>
      'الحجم المستهدف (KB)، فارغ = غير محدود';

  @override
  String get editor_strip_metadata => 'Remove all metadata (EXIF / GPS / ICC)';

  @override
  String get editor_save_as_copy => 'Save as copy';

  @override
  String get editor_overwrite_original => 'Overwrite original';

  @override
  String get editor_reset => 'إعادة تعيين';

  @override
  String get editor_exit_confirm_title => 'الخروج من التحرير؟';

  @override
  String get editor_exit_confirm_message => 'ستفقد التغييرات غير المحفوظة';

  @override
  String get editor_exit_discard => 'خروج';

  @override
  String get editor_filter_original => 'Original';

  @override
  String get editor_filter_bw => 'B&W';

  @override
  String get editor_filter_sepia => 'Sepia';

  @override
  String get editor_filter_vintage => 'Vintage';

  @override
  String get editor_filter_cool => 'Cool';

  @override
  String get editor_filter_warm => 'Warm';

  @override
  String get editor_strip_only => 'Strip metadata only';

  @override
  String get editor_saved => 'Image saved';

  @override
  String editor_save_failed(Object e) {
    return 'Save failed: $e';
  }

  @override
  String get editor_processing => 'Processing...';

  @override
  String get editor_aspect_free => 'Free';

  @override
  String get editor_aspect_square => 'Square';

  @override
  String get editor_aspect_4_3 => '4:3';

  @override
  String get editor_aspect_3_4 => '3:4';

  @override
  String get editor_scale => 'Scale';

  @override
  String get menu_edit_image => 'Edit';

  @override
  String get img_rotate => 'تدوير';

  @override
  String get img_info_format => 'تنسيق';

  @override
  String get img_info_file_time => 'وقت';

  @override
  String get img_info_file_info => 'معلومات الملف';

  @override
  String get img_info_save_path => 'مسار الحفظ';

  @override
  String get img_info_shoot_location => 'موقع التصوير';

  @override
  String get img_info_camera_params => 'معلمات الكاميرا';

  @override
  String get img_info_device => 'الجهاز';

  @override
  String get img_info_shutter => 'الغالق';

  @override
  String get img_info_iso => 'ISO';

  @override
  String get img_info_ev => 'EV';

  @override
  String get img_info_aperture => 'فتحة العدسة';

  @override
  String get img_info_focal_length => 'البعد البؤري';

  @override
  String get img_info_flash => 'الفلاش';

  @override
  String get img_info_histogram => 'الرسم البياني';

  @override
  String get img_info_no_exif => 'لا توجد معلومات EXIF';

  @override
  String get img_info_no_location => 'لا توجد معلومات موقع';

  @override
  String get menu_remove_metadata => 'Remove Metadata';

  @override
  String get editor_downloading => 'Downloading image...';

  @override
  String get editor_unsupported => 'This image format cannot be edited';

  @override
  String editor_output_size(Object size) {
    return 'Output: $size';
  }

  @override
  String get quick_transfer => 'نقل سريع';

  @override
  String get quick_transfer_send => 'إرسال';

  @override
  String get quick_transfer_receive => 'استلام';

  @override
  String get quick_transfer_send_hint =>
      'اختر مجلدًا للمشاركة؛ يمكن للأجهزة على نفس الواي فاي فتح العنوان في المتصفح للتنزيل.';

  @override
  String get quick_transfer_receive_hint =>
      'اختر مجلدًا للحفظ؛ يمكن للأجهزة على نفس الواي فاي فتح العنوان في المتصفح لرفع الملفات إلى هذا الجهاز.';

  @override
  String get quick_transfer_share_dir => 'مجلد المشاركة';

  @override
  String get quick_transfer_save_dir => 'حفظ في';

  @override
  String get quick_transfer_default_share => 'الافتراضي: جذر التخزين الداخلي';

  @override
  String get quick_transfer_default_save => 'الافتراضي: جذر التخزين الداخلي';

  @override
  String get quick_transfer_online => 'نشط';

  @override
  String get quick_transfer_address => 'عنوان هذا الجهاز';

  @override
  String get quick_transfer_copy => 'نسخ';

  @override
  String get quick_transfer_copied => 'تم نسخ العنوان';

  @override
  String get quick_transfer_send_tip =>
      'أرسل العنوان أعلاه للطرف الآخر؛ يفتحه في المتصفح لتنزيل الملفات من المجلد المحدد.';

  @override
  String get quick_transfer_receive_tip =>
      'أرسل العنوان أعلاه للطرف الآخر؛ يفتحه في المتصفح لرفع الملفات إلى المجلد المحدد على هذا الجهاز.';

  @override
  String get quick_transfer_connected => 'الأجهزة المتصلة';

  @override
  String quick_transfer_started(Object url) {
    return 'بدأ النقل السريع: $url';
  }

  @override
  String get quick_transfer_stopped => 'تم إيقاف النقل السريع';

  @override
  String get quick_transfer_running =>
      'النقل السريع قيد التشغيل، يرجى إيقافه أولاً';

  @override
  String quick_transfer_running_at(Object url) {
    return 'قيد التشغيل: $url';
  }

  @override
  String quick_transfer_failed(Object error) {
    return 'تعذر بدء النقل السريع: $error';
  }

  @override
  String get wol_title => 'التشغيل عبر الشبكة المحلية';

  @override
  String get wol_add_device => 'إضافة جهاز';

  @override
  String get wol_edit_device => 'تعديل الجهاز';

  @override
  String get wol_name => 'اسم الجهاز';

  @override
  String get wol_name_hint => 'مثال: حاسوبي';

  @override
  String get wol_mac => 'عنوان MAC';

  @override
  String get wol_broadcast => 'عنوان البث';

  @override
  String get wol_port => 'المنفذ';

  @override
  String get wol_wake => 'تشغيل';

  @override
  String get wol_sent => 'تم إرسال حزمة التنبيه';

  @override
  String get wol_send_failed => 'فشل الإرسال، تحقق من اتصال الشبكة';

  @override
  String get wol_invalid_mac => 'تنسيق عنوان MAC غير صالح';

  @override
  String get wol_empty => 'لا توجد أجهزة. اضغط الزر للإضافة';

  @override
  String wol_delete_confirm(Object name) {
    return 'حذف الجهاز \"$name\"؟';
  }

  @override
  String get editor_undo => 'تراجع';

  @override
  String get editor_text_hint => 'أدخل نصًا';

  @override
  String get editor_font_bold => 'عريض';

  @override
  String get editor_font_italic => 'مائل';

  @override
  String get editor_font_underline => 'تحته خط';

  @override
  String get wol_port_hint => 'اختياري';

  @override
  String get quick_transfer_nearby_devices => 'الأجهزة القريبة';

  @override
  String get quick_transfer_pair_show => 'إظهار رمز الاقتران';

  @override
  String get quick_transfer_pair_scan => 'مسح رمز الاقتران';

  @override
  String get quick_transfer_pair_hint =>
      'امسح الطرف الآخر هذا الرمز عبر الماسح للاقتران تلقائياً';

  @override
  String get quick_transfer_pair_invalid =>
      'رمز الاقتران غير صالح أو منتهي الصلاحية. يُرجى إنشاء رمز جديد.';

  @override
  String get quick_transfer_scanning => 'جارٍ البحث عن الأجهزة القريبة…';

  @override
  String get quick_transfer_scan_hint =>
      'يجب أن يفتح كلا الجهازين النقل السريع ويبقي هذه الصفحة في المقدمة';

  @override
  String get quick_transfer_tap_to_connect => 'اضغط على اسم جهاز للاتصال';

  @override
  String quick_transfer_connecting(Object name) {
    return 'جارٍ الاتصال بـ $name…';
  }

  @override
  String quick_transfer_connected_as(Object role) {
    return 'متصل (هذا الجهاز هو $role)';
  }

  @override
  String get quick_transfer_role_owner => 'المرسل';

  @override
  String get quick_transfer_role_client => 'المستلم';

  @override
  String get quick_transfer_select_files => 'اختر الملفات / المجلدات لإرسالها';

  @override
  String quick_transfer_selected_summary(Object count, Object size) {
    return '$count عناصر، إجمالي $size';
  }

  @override
  String get quick_transfer_begin_send => 'بدء الإرسال';

  @override
  String quick_transfer_incoming(Object name) {
    return 'طلب إرسال وارد من $name';
  }

  @override
  String quick_transfer_incoming_files(Object count, Object size) {
    return '$count ملفات، $size';
  }

  @override
  String get quick_transfer_accept => 'قبول';

  @override
  String get quick_transfer_reject => 'رفض';

  @override
  String get quick_transfer_sending => 'جارٍ الإرسال…';

  @override
  String get quick_transfer_receiving => 'جارٍ الاستلام…';

  @override
  String get quick_transfer_complete => 'اكتمل النقل';

  @override
  String get quick_transfer_waiting_peer => 'في انتظار اتصال الجهاز الآخر…';

  @override
  String get quick_transfer_connected_waiting_files =>
      'متصل. في انتظار إرسال الملفات من الطرف الآخر…';

  @override
  String get quick_transfer_permission_why =>
      'يتطلب فحص WiFi Direct إذن الموقع/الأجهزة القريبة. لا يتم جمع موقعك.';

  @override
  String get quick_transfer_permission_required =>
      'يحتاج النقل السريع إلى إذن الموقع / الأجهزة القريبة لاكتشاف الأجهزة';

  @override
  String get quick_transfer_not_supported =>
      'لا يدعم هذا الجهاز النقل السريع عبر WiFi Direct';

  @override
  String get quick_transfer_disconnect => 'قطع الاتصال';

  @override
  String get quick_transfer_cancel => 'إلغاء';

  @override
  String get quick_transfer_save_to => 'حفظ في';

  @override
  String get quick_transfer_send_mode => 'إرسال';

  @override
  String get quick_transfer_receive_mode => 'استلام';

  @override
  String get quick_transfer_device_name => 'هذا الجهاز';

  @override
  String get quick_transfer_retry => 'إعادة المحاولة';

  @override
  String get quick_transfer_permission_grant => 'منح والمتابعة';

  @override
  String get quick_transfer_open_settings => 'فتح الإعدادات';

  @override
  String get quick_transfer_wifi_required =>
      'يرجى تشغيل WLAN (WiFi). النقل السريع يحتاج إلى WiFi Direct.';

  @override
  String get quick_transfer_create_group_failed =>
      'فشل إنشاء اتصال النقل السريع. يرجى التأكد من تشغيل WLAN ومنح الإذن.';

  @override
  String get quick_transfer_receive_path => 'مسار الاستلام';

  @override
  String get quick_transfer_change_path => 'تغيير';

  @override
  String get quick_transfer_back => 'رجوع';

  @override
  String get quick_transfer_send_button => 'إرسال';

  @override
  String get quick_transfer_receive_button => 'استلام';

  @override
  String get quick_transfer_open_location => 'فتح موقع الملف';

  @override
  String get quick_transfer_receive_complete => 'اكتمل الاستلام';

  @override
  String quick_transfer_files_saved_to(Object path) {
    return 'تم حفظ الملفات في $path';
  }

  @override
  String get quick_transfer_connect_btn => 'اتصل';

  @override
  String get quick_transfer_connected_btn => 'متصل';

  @override
  String get quick_transfer_forget_device => 'إزالة الجهاز';

  @override
  String get quick_transfer_peer_unreachable =>
      'تعذر الاتصال بهذا الجهاز. تأكد من أن الطرف الآخر فتح نقل سريع وهو بالقرب منك.';

  @override
  String get quick_transfer_available_peers => 'الأجهزة المتاحة';

  @override
  String quick_transfer_selected_count(Object count) {
    return 'تم تحديد $count';
  }

  @override
  String get changelog_v1133_new_1 =>
      'النقل السريع (شبكة LAN): وضعان مستقلان للإرسال/الاستقبال، اكتشاف راداري للأجهزة القريبة، حالات الاتصال، تأكيد قبل النقل، فتح بنقرة واحدة في متصفح التطبيق بعد الاستلام، مع إشعارات الأذونات. مدعوم بالكامل بـ 10 لغات.';

  @override
  String get changelog_v1133_new_2 => 'تبديل ظهور تسميات أيقونات الفئات.';

  @override
  String get changelog_v1133_new_3 => 'سمة AMOLED سوداء بالكامل لكامل الصفحة.';

  @override
  String get changelog_v1133_new_4 =>
      'تشغيل في الخلفية دون نوم (قائمة استثناءات تحسين البطارية + قفل الاستيقاظ).';

  @override
  String get changelog_v1133_new_5 =>
      'محرر الصور: الأبعاد الفيزيائية (مم + DPI)، قوالب جاهزة (صورة شخصية / جواز سفر / تأشيرة أمريكية)، حد لحجم الملف.';

  @override
  String get changelog_v1133_new_6 =>
      'معادل صوت بـ 5 إعدادات مسبقة (الأصل / صوت HD / باس / حي / جاز).';

  @override
  String get changelog_v1133_new_7 =>
      'مشغل الفيديو: اختيار مدمج لعدة مسارات صوت/ترجمة؛ تحسين الإيماءات (نقرة مزدوجة للإيقاف/التشغيل، ضغط مطول للسرعة، تمرير يسار/يمين للتقديم/التأخير).';

  @override
  String get changelog_v1133_new_8 =>
      'الدرج / الاختصارات المخصصة: إضافة مدخل النقل السريع.';

  @override
  String get changelog_v1133_opt_1 =>
      'عارض الصور: إعادة بناء شريط المعلومات العلوي (الأبعاد/الوقت/الصيغة/الحجم/EXIF)، تدوير أصبح معاينة فقط (دون حفظ)، عرض EXIF مباشر، استعادة عنوان اسم الملف.';

  @override
  String get changelog_v1133_opt_2 =>
      'مشغل الفيديو: تخطيط/ترتيب الأزرار السفلية، إصلاح تجاوز الشاشة العمودية، دوران تلقائي أفقي عند دوران النظام، المقياس (ملء الشاشة / cover)، إصلاح الحواف السوداء للكاميرا في الوضع الأفقي ملء الشاشة.';

  @override
  String get changelog_v1133_opt_3 =>
      'مشغل الصوت: تفعيل تبديل إعدادات المعادل، إصلاح تشويه الباس/الأصوات.';

  @override
  String get changelog_v1133_opt_4 =>
      'مستوى صوت الفيديو: يتزامن شريط التمرير الآن لحظياً مع مستوى صوت النظام.';

  @override
  String get changelog_v1133_opt_5 =>
      'وضع تشغيل الصوت: أصبح يُحفظ الآن بعد إعادة تشغيل التطبيق.';

  @override
  String get changelog_v1133_opt_6 =>
      'تحرير الصور: إصلاح نسبة الاقتصاص (مربع / 4:3 / 3:4 / صورة شخصية).';

  @override
  String get changelog_v1133_fix_1 =>
      'محرر النصوص: رسالة الخطأ الثابتة عند فتح ملفات غير معروفة عبر «فتح كنص» أصبحت مترجمة الآن.';

  @override
  String get changelog_v1133_fix_2 =>
      'كلمات الأغاني على سطح المكتب: إشعار (Toast) الأذونات الصيني الثابت أصبح مترجماً الآن.';

  @override
  String get changelog_v1133_fix_3 =>
      'منتقي المجلد: زر «تثبيت التحديد» الصيني الثابت أصبح مترجماً الآن.';

  @override
  String get changelog_v1133_fix_4 =>
      'المجلدات المقيّدة (Android/data | obb): إصلاح أخطاء النسخ إلى المحلي/البعيد (إصلاح ثانٍ).';

  @override
  String get changelog_v1133_fix_5 =>
      'قائمة الضغط المطول: استعادة بنية العرض من v1.1.32 مع خلفية عالية التباين وإطار.';

  @override
  String get changelog_v1134_fix_1 =>
      'Fixed the app UI freezing when Web Sharing was accessed by another device — the whole-storage scan is now asynchronous and no longer blocks the UI thread.';

  @override
  String get changelog_v1134_fix_2 =>
      'Fixed FTP failing to connect or picking the wrong network interface — local IP selection now prefers wlan/eth and skips Docker/VPN/virtual adapters.';

  @override
  String get changelog_v1134_fix_3 =>
      'FTP sharing now supports a custom port — configurable and persisted in settings, with live apply and auto-restart of the listener while running.';

  @override
  String get changelog_v1134_fix_4 =>
      'Fixed FTP control-port binding & PASV: the control port is now bound to the concrete LAN IP and PASV resolution is simplified, fixing connection failures behind VPN/proxy.';

  @override
  String get changelog_v1134_fix_5 =>
      'Added an \'FTP server stopped\' notification that replaces the previous incorrect \'port changed / not active\' message when the server stops.';

  @override
  String get changelog_v1134_fix_6 =>
      'Text editor save/save-as merged into a single Save button that opens a menu to choose Save or Save As.';

  @override
  String get changelog_v1134_new_1 =>
      'Added a Toolbox entry on the Categories page.';

  @override
  String get changelog_v1134_new_2 =>
      'Consolidated the Encrypted Vault, Wake-on-LAN, and Quick Transfer into the Toolbox for centralized access.';

  @override
  String get changelog_v1134_new_3 =>
      'Quick Transfer now remembers connected devices — reconnect with one tap next time, and remove a remembered device individually from the list.';

  @override
  String get changelog_v1134_opt_1 =>
      'Quick Transfer is now symmetric — after connecting, either side can initiate sending; the send/receive mode toggle and top switch button were removed.';

  @override
  String get changelog_v1134_opt_2 =>
      'Quick Transfer UI fully refreshed — section cards, device-row cards, icon badges, filled selection boxes, and a circular progress badge for a more unified look.';

  @override
  String get changelog_v1134_opt_3 =>
      'Quick Transfer main screen tightened — reduced card padding and spacing to minimize first-screen scrolling so the radar/device list is visible immediately.';

  @override
  String get ftp_server_stopped => 'تم إيقاف خادم FTP';

  @override
  String get cat_toolbox => 'صندوق الأدوات';

  @override
  String get cat_toolbox_desc => 'أدوات';

  @override
  String quick_transfer_waiting_for_x(Object name) {
    return 'بانتظار أن يضغط $name على اتصال…';
  }

  @override
  String get quick_transfer_ask_peer_connect =>
      'اطلب من الجهاز الآخر أيضًا الضغط على زر الاتصال لهذا الجهاز في النقل السريع';

  @override
  String get ui_scan_shares => 'مسح المشاركات';

  @override
  String get ui_scanning_shares => 'جارٍ مسح المشاركات…';

  @override
  String get ui_select_share_to_fill => 'انقر على اسم مشاركة لإدخاله';

  @override
  String get ui_no_shares_found => 'لم يتم العثور على مشاركات';

  @override
  String get ui_anonymous_login => 'تسجيل الدخول المجهول';

  @override
  String ui_share_scan_failed(Object error) {
    return 'فشل مسح المشاركات: $error';
  }

  @override
  String get ui_scan_lan_devices => 'مسح أجهزة الشبكة المحلية';

  @override
  String get ui_scanning_lan => 'جارٍ مسح أجهزة الشبكة…';

  @override
  String get ui_lan_no_devices => 'لم يتم العثور على أجهزة SMB على الشبكة';

  @override
  String get ui_lan_scan_hint => 'اضغط على جهاز لملء عنوانه واسم المشاركة';

  @override
  String get ui_lan_no_server_devices =>
      'لم يتم العثور على خوادم ملفات في الشبكة المحلية';

  @override
  String ui_lan_scan_failed(Object error) {
    return 'فشل مسح أجهزة الشبكة المحلية: $error';
  }

  @override
  String get ui_lan_tap_to_fill => 'اضغط على جهاز لملء عنوانه ومنفذه';

  @override
  String get ui_enter_host_first => 'أدخل عنوان المضيف والمنفذ أولاً';

  @override
  String get vault_enter_password => 'أدخل كلمة المرور لفتح القفل';

  @override
  String get vault_set_password => 'تعيين كلمة مرور';

  @override
  String get vault_confirm_password => 'أعد الإدخال للتأكيد';

  @override
  String get vault_pins_mismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get vault_incorrect_password => 'كلمة المرور غير صحيحة';

  @override
  String get vault_password_set => 'تم تعيين كلمة المرور';

  @override
  String get vault_next => 'التالي';

  @override
  String get vault_unlock => 'فتح';

  @override
  String get vault_use_keypad => 'استخدام لوحة المفاتيح الرقمية';

  @override
  String get vault_use_text_input => 'استخدام أبجدي رقمي';

  @override
  String get vault_fingerprint => 'فتح ببصمة الإصبع';

  @override
  String get vault_fingerprint_failed => 'فشلت مصادقة البصمة';

  @override
  String get vault_min_length => 'يجب ألا تقل كلمة المرور عن 4 أحرف';

  @override
  String get vault_pwd_alphanumeric => 'كلمة مرور (أحرف أو أرقام أو رموز)';

  @override
  String get vault_enable_fingerprint => 'تمكين فتح البصمة';

  @override
  String get vault_biometric_desc => 'استخدم بصمتك لفتح الخزنة بسرعة';

  @override
  String get vault_export_backup => 'تصدير النسخة الاحتياطية';

  @override
  String get vault_export_backup_desc =>
      'تصدير نسخة احتياطية مشفرة من الخزنة (.zip)';

  @override
  String get vault_import_backup => 'استيراد النسخة الاحتياطية';

  @override
  String get vault_backup_restore => 'نسخ احتياطي / استعادة';

  @override
  String get vault_import_backup_desc =>
      'استعادة الخزنة من نسخة احتياطية (.zip)';

  @override
  String get vault_uninstall_warning_title => 'تحذير إلغاء التثبيت';

  @override
  String get vault_uninstall_warning =>
      'إزالة التطبيق تمحو تشفير الصندوق الرملي. صدّر نسخة احتياطية أولاً.';

  @override
  String get vault_backup_exported => 'تم تصدير النسخة الاحتياطية إلى';

  @override
  String get vault_backup_imported => 'تم استيراد عناصر';

  @override
  String get vault_export_failed => 'فشل تصدير النسخة الاحتياطية';

  @override
  String get vault_import_failed => 'فشل استيراد النسخة الاحتياطية';

  @override
  String get ui_font_size => 'الخط';

  @override
  String get ui_line_width => 'سمك الخط';

  @override
  String archive_open_failed_with_reason(String e) {
    return 'تعذر الفتح: $e';
  }

  @override
  String archive_extract_failed_with_reason(String e) {
    return 'فشل الاستخراج: $e';
  }

  @override
  String get archive_unsupported_format =>
      'الملف فارغ أو تعذر فك ضغطه (قد يكون كبيرًا جدًا أو تالفًا أو يستخدم تنسيق ضغط غير مدعوم)';

  @override
  String get vault_export_backup_confirm =>
      'سيتم حفظ ملف النسخة الاحتياطية في الموقع التالي:';

  @override
  String get vault_import_only_zip => 'تدعم ملفات النسخ الاحتياطي .zip فقط';

  @override
  String get vault_import_password_hint =>
      'تستخدم هذه النسخة كلمة مرور مختلفة. أعد فتح قفل الخزنة بكلمة المرور المستخدمة عند إنشائها';

  @override
  String get vault_open_backup_location =>
      'فتح المجلد الذي حُفظت فيه النسخة الاحتياطية؟';

  @override
  String get open_file => 'Open';

  @override
  String get open_in_location => 'Open file location';

  @override
  String get open_with_title => 'Open with';

  @override
  String get open_with_no_apps =>
      'لم يتم العثور على تطبيقات يمكنها فتح هذا الملف';

  @override
  String get share_permission_title => 'Permission required';

  @override
  String get share_permission_message =>
      'ZenFile does not have permission to access this file. Please share it again or grant permission and retry.';

  @override
  String get qqGroup => 'مجموعة QQ: 792408214';

  @override
  String get emailCopied => 'تم نسخ البريد الإلكتروني إلى الحافظة';

  @override
  String get vt_scanning => 'جارٍ الفحص عبر VirusTotal (استعلام التجزئة)...';

  @override
  String get vt_uploading =>
      'جارٍ رفع الملف إلى VirusTotal وانتظار التحليل، حوالي 1-2 دقيقة...';

  @override
  String get vt_safe_title => 'نتيجة الفحص: آمن';

  @override
  String get vt_risk_title => 'نتيجة الفحص: تم اكتشاف خطر';

  @override
  String get vt_unknown_title => 'نتيجة الفحص: غير مسجل';

  @override
  String vt_malicious_count(Object n) {
    return 'المحركات الخبيثة: $n';
  }

  @override
  String vt_suspicious_count(Object n) {
    return 'المحركات المشبوهة: $n';
  }

  @override
  String vt_harmless_count(Object n) {
    return 'المحركات الآمنة: $n';
  }

  @override
  String vt_undetected_count(Object n) {
    return 'المحركات غير المكتشفة: $n';
  }

  @override
  String get vt_not_found_msg =>
      'هذا الملف غير مسجل بعد في قاعدة بيانات VirusTotal. يمكنك رفعه لإجراء فحص كامل، أو تخطي ذلك ومتابعة التثبيت.';

  @override
  String vt_scan_failed(Object error) {
    return 'فشل الفحص: $error';
  }

  @override
  String get vt_no_key_msg =>
      'لم يتم تكوين مفتاح API لـ VirusTotal، تم تخطي الفحص والتثبيت مباشرة. قم بتكوينه في الإعدادات لتفعيل الفحص قبل التثبيت.';

  @override
  String get vt_continue_install => 'التثبيت على أي حال';

  @override
  String get vt_upload_scan => 'رفع لإجراء فحص كامل';

  @override
  String get vt_open_report => 'عرض التقرير الكامل';

  @override
  String get vt_apikey_title => 'مفتاح API لـ VirusTotal';

  @override
  String get vt_apikey_subtitle =>
      'فحص أمان APK قبل التثبيت (مفتاح مجاني من virustotal.com)';

  @override
  String get vt_apikey_dialog_title => 'تكوين مفتاح API لـ VirusTotal';

  @override
  String get vt_apikey_hint =>
      'الصق مفتاح API الخاص بك (الإصدار المجاني: 4 طلبات/دقيقة)';

  @override
  String get vt_save => 'حفظ';

  @override
  String get vt_key_saved => 'تم حفظ مفتاح API لـ VirusTotal';

  @override
  String get vt_key_invalid => 'مفتاح API غير صالح، تحقق منه وأعد المحاولة';

  @override
  String vt_key_masked(Object mask) {
    return 'تم التكوين ($mask)';
  }

  @override
  String get vt_scan_before_install => 'جارٍ فحص ملف APK عبر VirusTotal...';

  @override
  String get vt_skip => 'تخطي';

  @override
  String get vt_retry => 'إعادة المحاولة';

  @override
  String get vt_cancel => 'إلغاء';

  @override
  String get vt_analyzing => 'في انتظار نتيجة تحليل VirusTotal...';

  @override
  String get vt_settings_title => 'فحص أمان تثبيت ملفات APK';

  @override
  String get vt_settings_subtitle =>
      'يكتشف البرامج الضارة تلقائيًا قبل تثبيت ملف APK (مدعوم من VirusTotal)';

  @override
  String get vt_what_is_title => 'ما هذا؟';

  @override
  String get vt_what_is_desc =>
      'عند التفعيل، يتم فحص الملفات تلقائيًا عبر VirusTotal للبحث عن البرامج الضارة قبل تثبيت ملف APK. بدون مفتاح API، يعمل التثبيت كما كان من قبل ولا يتأثر.';

  @override
  String get vt_api_key_label => 'مفتاح API';

  @override
  String get vt_current_key_configured => 'تم التكوين';

  @override
  String get vt_not_configured => 'غير مكوّن';

  @override
  String get vt_api_key_hint => 'الصق مفتاح VirusTotal API الخاص بك';

  @override
  String get vt_save_key => 'حفظ والتحقق';

  @override
  String get vt_how_to_get_title => 'كيفية الحصول على مفتاح API؟';

  @override
  String get vt_step_1 =>
      '1. افتح virustotal.com وسجّل الدخول (تسجيل مجاني بحساب Google)';

  @override
  String get vt_step_2 =>
      '2. اضغط على صورتك في الزاوية العلوية اليمنى، ثم اختر \"API key\"';

  @override
  String get vt_step_3 => '3. اضغط على أيقونة النسخ لنسخ مفتاح API الخاص بك';

  @override
  String get vt_step_4 => '4. ارجع إلى هذه الصفحة والصقه في الحقل أعلاه';

  @override
  String get vt_step_5 =>
      '5. اضغط على \"حفظ والتحقق\"؛ سيتم تمييز المفتاح غير الصالح';

  @override
  String get vt_open_vt => 'فتح الموقع';

  @override
  String get vt_limit_note =>
      'حد الحساب المجاني: 4 طلبات/دقيقة، يكفي لفحوصات التثبيت اليومية.';

  @override
  String get vt_privacy_note =>
      'ملاحظة الخصوصية: بشكل افتراضي، يتم إرسال تجزئة الملف فقط للاستعلام، وليس الملف نفسه؛ لا يتم رفع الملفات إلا عندما تختار بنشاط \"رفع لإجراء فحص كامل\".';

  @override
  String get vt_silent_install => 'التثبيت الصامت';

  @override
  String get vt_silent_install_ready =>
      'تم اكتشاف صلاحية Root أو Shizuku — ستتم التثبيتات دون تأكيد';

  @override
  String get vt_silent_install_requires =>
      'يتطلب صلاحية Root أو Shizuku للتفعيل';

  @override
  String get vt_install_success => 'نجح التثبيت';

  @override
  String get vt_keep_apk => 'الاحتفاظ بملف APK بعد التثبيت';

  @override
  String get vt_keep_apk_desc =>
      'إنشاء نسخة مؤقتة قبل التثبيت لمنع مثبت النظام من حذف ملف APK الأصلي تلقائيًا';

  @override
  String get apk_open_mode_title => 'طريقة فتح ملفات APK';

  @override
  String get apk_open_mode_desc =>
      'استخدم منتقي النظام لفتح ملفات APK بحيث يمكن لأدوات التثبيت الخارجية مثل InstallerX التعامل معها؛ عند التعطيل يُستخدم المثبّت المدمج.';

  @override
  String get vt_install => 'تثبيت';

  @override
  String get vt_direct_install => 'تثبيت مباشر';

  @override
  String get biometric_verify_hint => 'تحقق من بصمتك للمتابعة';

  @override
  String get biometric_reason_vault => 'تحقق من بصمتك لفتح الخزنة';

  @override
  String get biometric_reason_remote_guard =>
      'تحقق من بصمتك لاجتياز الحماية عن بُعد';

  @override
  String get biometric_reason_app_lock => 'تحقق من بصمتك للدخول إلى التطبيق';

  @override
  String get vt_install_settings_title => 'إعدادات تثبيت APK';

  @override
  String get vt_install_settings_subtitle =>
      'التثبيت الصامت، الاحتفاظ بالمثبت، الفحص الأمني';

  @override
  String get ui_noise_filter_images_subtitle =>
      'إخفاء الرموز والصور الصغيرة جدًا (<30 كيلوبايت)';

  @override
  String get ui_noise_filter_videos_subtitle =>
      'إخفاء المقاطع القصيرة والفتات (<1 ميغابايت)';

  @override
  String get ui_noise_filter_screenshots_subtitle =>
      'إخفاء أيقونات الإشعارات/الاختصارات (<5 كيلوبايت)';

  @override
  String get ui_noise_filter_audios_subtitle =>
      'إخفاء المؤثرات والتنبيهات والتسجيلات (<60 ثانية)';

  @override
  String get ui_noise_filter_documents_subtitle =>
      'إخفاء المستندات التالفة/الفارغة (0 كيلوبايت)';

  @override
  String get ui_noise_filter_archives_subtitle =>
      'إخفاء الأرشيفات التالفة/الفارغة (<100 بايت)';

  @override
  String get ui_noise_filter_downloads_subtitle =>
      'إخفاء التنزيلات التالفة/الفارغة (0 كيلوبايت)';

  @override
  String get ui_noise_filter_apks_subtitle =>
      'إخفاء حزم APK التالفة/الصغيرة (<100 كيلوبايت)';

  @override
  String get ui_media_filter_title => 'إعدادات التصفية';

  @override
  String get ui_media_filter_description =>
      'تخصيص شروج تصفية الملفات لهذه الفئة';

  @override
  String get ui_media_filter_master_switch => 'تمكين الفلتر الذكي';

  @override
  String get ui_media_filter_master_hint =>
      'عند التمكين، سيتم تصفية الملفات الصغيرة ومقاطع الفيديو/الصوت القصيرة والضوضاء الأخرى حسب القواعد أدناه';

  @override
  String get ui_media_filter_rules => 'قواعد التصفية';

  @override
  String get ui_media_filter_restore_default => 'استعادة الافتراضي';

  @override
  String get ui_category_settings_title => 'إعدادات الفئة';

  @override
  String get ui_category_settings_description =>
      'إدارة قواعد التصفية ومواقع الفحص لهذه الفئة';

  @override
  String get ui_excluded_folders_title => 'Blocked folders';

  @override
  String get ui_excluded_folders_empty =>
      'No blocked folders yet. After adding, this category will no longer scan files in that folder';

  @override
  String get ui_add_excluded_folder => 'Add blocked folder';

  @override
  String get ui_remove_excluded_folder => 'Remove block';

  @override
  String get vt_extracting => 'جارٍ الاستخراج…';

  @override
  String get vt_no_apk_in_bundle =>
      'لم يتم العثور على APK قابل للتثبيت في الحزمة';

  @override
  String get vt_split_installer_launch_failed => 'تعذر تشغيل مثبت APK المجزأة';

  @override
  String get vt_extract_failed => 'فشل استخراج الحزمة: ';

  @override
  String get vt_open_report_failed => 'تعذر فتح رابط التقرير';

  @override
  String get vt_silent_fallback =>
      'تمت محاولة التثبيت الصامت لكن دون إذن؛ سيتم استخدام مثبّت النظام';

  @override
  String get ui_nav_back => 'رجوع';

  @override
  String get ui_nav_forward => 'التالي';

  @override
  String get ui_custom_theme => 'مخصص';

  @override
  String get ui_preset_colors => 'ألوان مسبقة';

  @override
  String get crypt_settings_title => 'إعداد كلمة المرور';

  @override
  String get vault_config_password => 'إعداد كلمة المرور';

  @override
  String get ui_playback_resume_group => 'التشغيل والاستئناف';

  @override
  String get ui_show_player_controller_desc =>
      'إظهار شريط الاستئناف أعلى القائمة';

  @override
  String get ui_remember_playback_position => 'تذكر موضع التشغيل';

  @override
  String get ui_remember_playback_position_desc =>
      'عند الإيقاف لن يتم تذكر الموضع، لكن سيتم الاحتفاظ بآخر ملف تم تشغيله (التشغيل من البداية)';

  @override
  String get dual_host_test_direct => 'مباشر';

  @override
  String get dual_host_test_fallback => 'احتياطي';

  @override
  String get transfer_mode_title => 'نقل الملفات المتزامن';

  @override
  String get transfer_mode_desc =>
      'عند التفعيل تُرفع عدة ملفات بشكل متزامن لأقصى سرعة؛ عند الإيقاف تُرفع الملفات واحدا تلو الآخر ويُحفظ كل ملف فور اكتماله، فتبقى الملفات المكتملة محفوظة عند انقطاع الاتصال (مناسب للبيانات الخلوية / أنفاق VPN)';

  @override
  String get more_transfer_short => 'متزامن';

  @override
  String get more_summary_none => 'لا شيء';

  @override
  String get multi_thread_title => 'نقل متعدد المسارات';

  @override
  String get multi_thread_desc =>
      'يقسّم ملفًا كبيرًا واحدًا إلى مقاطع وينزّلها عبر اتصالات متوازية؛ أسرع مع زمن الوصول العالي أو تحديد السرعة لكل اتصال. يعود WebDAV/FTP إلى اتصال واحد تلقائيًا إذا لم يدعم التقسيم.';

  @override
  String get multi_thread_short => 'متعدد المسارات';

  @override
  String get remote_download_progress =>
      'جارٍ التنزيل إلى ذاكرة التخزين المؤقت المحلية';

  @override
  String get dual_host_title => 'مسار مزدوج (وصول عن بُعد)';

  @override
  String get dual_host_desc =>
      'يتصل العنوان الأساسي مباشرة عبر الشبكة المحلية (LAN). إذا لم يكن متاحا خلال 1.2 ثانية، ينتقل ZenFile تلقائيا إلى العنوان الاحتياطي أدناه';

  @override
  String get dual_host_fallback_host =>
      'العنوان البعيد الاحتياطي (مثل IP Tailscale)';

  @override
  String get dual_host_fallback_port => 'المنفذ الاحتياطي';

  @override
  String get dual_host_use_proxy => 'استخدام بروكسي SOCKS5 للعنوان الاحتياطي';

  @override
  String get dual_host_route_indicator => 'إظهار مؤشر حالة المسار';

  @override
  String get dual_host_route_indicator_desc =>
      'يظهر مؤشر حالة الاتصال في شريط التنقل على أيقونة الاتصال المزدوج المُنشأ - منزل أخضر (LAN)، نفق أزرق (SOCKS5)، بحث أصفر (لا يوجد اتصال).';

  @override
  String get dual_host_vpn_indicator => 'إظهار شارة VPN عند نشاط VPN نظامي';

  @override
  String get dual_host_vpn_indicator_desc =>
      'شارة VPN مدمجة أعلى يسار أيقونة الاتصال';

  @override
  String get dual_host_ping_interval => 'فاصل فحص NAS';

  @override
  String get dual_host_seconds => 'ث';

  @override
  String get remote_shortcut_pin_title => 'إضافة إلى الشاشة الرئيسية';

  @override
  String remote_shortcut_pin_sent(String name) {
    return 'تم إرسال طلب إنشاء اختصار لـ \"$name\" إلى الشاشة الرئيسية';
  }

  @override
  String get remote_intent_dialog_title => 'Intent للأتمتة (MacroDroid)';

  @override
  String get remote_intent_dialog_body_intent =>
      '1. استخدم إجراء \"إرسال Intent\":\n• الهدف: Activity\n• الحزمة والفئة: اتركهما فارغين\n• البيانات الإضافية (Extras) — النوع \"سلسلة\":';

  @override
  String get remote_intent_dialog_body_url => '2. أو عبر \"فتح URL\":';

  @override
  String get remote_intent_label_action => 'الإجراء (Action)';

  @override
  String get remote_intent_label_conn_id =>
      'Extra 1: connection_id (الاسم أو المعرّف)';

  @override
  String get remote_intent_label_remote_path =>
      'Extra 2: remote_path (مسار المجلد الهدف)';

  @override
  String get remote_intent_label_uri => 'رابط URI';

  @override
  String remote_shortcut_open_failed(String name, String error) {
    return 'تعذر فتح $name: $error';
  }

  @override
  String get cl211_features => 'جديد';

  @override
  String get cl211_feat_1 =>
      'أيقونة تطبيق من صورتك الخاصة: الإعدادات → المظهر والسمة → أيقونة التطبيق. بعد اختيار صورة، يمكنك إضافتها إلى الشاشة الرئيسية كاختصار أو كأداة بحجم 1×1. وأصلحنا أيضاً حالة الإبلاغ بـ «تمت الإضافة» دون إضافة شيء؛ إن كان مشغّل الشاشة يمنع الاختصارات، استخدم الأداة.';

  @override
  String get cl211_feat_2 =>
      'أصبح بإمكانك تعطيل تأكيد الحذف: يوجد في نافذة الحذف خيار «لا تسأل مجدداً»، وفي الإعدادات → عمليات الملفات والعارضات يوجد مفتاح «تأكيد قبل الحذف».';

  @override
  String get cl211_ui => 'الواجهة والتفاعل';

  @override
  String get cl211_ui_1 =>
      'كل نوافذ التقدّم تستخدم الآن حلقة مزدوجة: الحلقة الخارجية للتقدّم الكلي والداخلية الخضراء للملف الحالي. تشمل النسخ/القص، والضغط/الفك، والتشفير/فك التشفير، واستيراد واستعادة الخزنة، والنسخ الاحتياطي حسب الفئة.';

  @override
  String get cl211_ui_2 =>
      'أزرار تشغيل الفيديو أصغر حجماً وأُسقطت للأسفل فوق شريط التقدّم مباشرةً، فلم تعد تغطي مركز الصورة.';

  @override
  String get cl211_ui_3 =>
      'حصلت قائمة التشفير الموضعي في الخزنة على إجراء «إزالة» — يخفي الإدخال فقط، ولا يتأثر الملف المشفّر على القرص.';

  @override
  String get cl211_fixes => 'إصلاحات';

  @override
  String get cl211_fix_1 =>
      'أصلحنا الشاشة السوداء (صوت فقط بلا صورة) عند تشغيل الفيديو على بعض الأجهزة، بسبب مشكلة توافق في العارض وُرِدت في 1.1.42. يستخدم العرض الآن المسار المتوافق عالمياً، ويتحول تلقائياً إلى فك التشفير البرمجي عند فشل فك التشفير العتادي.';

  @override
  String get cl211_fix_2 =>
      'أصلحنا تشغيل الفيديو عن بُعد عبر SMB / FTP / SFTP الذي كان يتوقف كل بضع ثوانٍ، وارتداد شريط التقدّم إلى البداية بعد السعي.';

  @override
  String get cl211_fix_3 =>
      'أصلحنا بطء FTP أحياناً عند فتح مجلد أو العودة لمجلد أعلى.';

  @override
  String get cl211_fix_4 =>
      'أصلحنا توقّف ضغط الملفات الكبيرة أو الكثيرة عند 100%: أصبح ضغط ZIP تدفقياً ملفاً بملف، ما يقلل استخدام الذاكرة كثيراً مع استمرار التقدّم.';

  @override
  String get cl211_fix_5 =>
      'أصلحنا عرض مشغّل الموسيقى لكل المسارات كـ «FLAC • 24-bit»؛ يظهر الآن التنسيق الفعلي، مع عمق البت الفعلي للتنسيقات غير المفقودة.';

  @override
  String get cl211_fix_6 =>
      'أصلحنا طلب ملفات غير مشفّرة لكلمة مرور الخزنة بشكل خاطئ بعد إعداد الخزنة أو التشفير الموضعي.';

  @override
  String get cl211_fix_7 =>
      'أصلحنا خطأين في رسائل الخزنة: عند إدخال كلمة مرور خاطئة كان يظهر «عيّن كلمة المرور الرئيسية أولاً»؛ وبقيت إشعارات نتيجة التشفير/فك التشفير بالصينية في اللغات غير الصينية.';

  @override
  String get cl212_features => 'ميزات جديدة';

  @override
  String get cl212_feat_1 =>
      'طريقة فتح APK قابلة للتبديل: الإعدادات ← إعدادات تثبيت APK تضيف «طريقة فتح APK» للاختيار بين المثبّت المدمج ومنتقي النظام. عند استخدام منتقي النظام، لا يعترض ZenFile فتح ملفات APK، ما يتيح لأدوات تثبيت خارجية مثل InstallerX وInstallWithOptions معالجتها — دون الحاجة للضغط مطولاً على كل ملف لاختيار «فتح باستخدام» عند التثبيت بالجملة.';

  @override
  String get cl212_ui => 'الواجهة والتفاعل';

  @override
  String get cl212_ui_1 =>
      'نطاق أوسع لـ «الحجم والمسافات»: خُفّض الحد الأدنى لمنزلق المسافة بين البطاقات من 40% إلى -50%؛ عند 0% تلتصق حدود البطاقات، والقيم السالبة تجعل حدود البطاقات المتجاورة تتداخل في خط واحد. كما أصبحت القيمة الافتراضية 0% (التثبيتات الجديدة متلاصقة من البداية؛ وتبقى الإعدادات الحالية كما هي).';

  @override
  String get cl212_ui_2 =>
      'مربع حوار الاختصارات المخصصة: أصبح «شكل الأيقونة» و«الأعمدة لكل صف» قوائم منسدلة بدلاً من أزرار متجاورة، لتصميم أكثر إحكاماً.';

  @override
  String get cl212_fixes => 'إصلاحات';

  @override
  String get cl212_fix_1 =>
      'أصبح فتح بصمة الإصبع معطلاً افتراضياً: بعد التثبيت يبقى فتح البصمة في الإعدادات ← الأمان معطلاً حتى تقوم بتفعيله، فلا يُفعّل فتح البصمة تلقائياً بعد التثبيت أو الترقية.';

  @override
  String get cl212_fix_2 =>
      'إصلاح عدم إمكانية إعادة ضبط مفتاح API لفحص أمان APK: سابقاً، بعد حفظ المفتاح، كان إطفاء المفتاح وتشغيله مجدداً لا يفتح صفحة الإعدادات. الآن تُفتح الصفحة من المفتاح ومن النقر على البطاقة.';

  @override
  String get cl212_fix_3 =>
      'إصلاح خطأ «صلاحية غير كافية» في التثبيت الصامت رغم السماح بـ Shizuku: مسار Shizuku يثبّت الآن عبر جلسة PackageInstaller للنظام بدلاً من أمر shell المحظور على بعض الأنظمة؛ ولا يمرّ مسار root بعلامة تخفيض إصدار غير ضرورية.';

  @override
  String get cl213_fixes => 'إصلاحات';

  @override
  String get cl213_feat_2 =>
      'تُحفظ طريقة فتح الملفات البعيدة الآن: بعد اختيار «الفتح دائماً بهذا التطبيق» أو بتطبيق خارجي، تُفتح الملفات من النوع نفسه مباشرة دون تكرار السؤال.';

  @override
  String get cl213_fix_1 =>
      'تم الإصلاح: في عارض الصور البعيد، كان التمرير ينتقل فقط بين الصور التي تم تنزيلها مسبقاً. أصبح الآن يتنقل بين بقية صور المجلد البعيد وينزلها عند الحاجة.';

  @override
  String get cl213_fix_2 =>
      'تم الإصلاح: كانت بعض الشاشات (مثل نافذة اختبار الاتصال) تعرض نصاً صينياً بالكورية واليابانية والألمانية وغيرها لأن هذه القيم لم تُترجم قط. تمت ترجمتها الآن.';

  @override
  String get cl213_fix_3 =>
      'تم الإصلاح: في الصينية التقليدية (تايوان)، كانت العديد من النصوص تظهر بالصينية المبسطة.';

  @override
  String get cl213_features => 'التصفح عن بُعد ورسائل الخطأ';

  @override
  String get cl213_feat_1 =>
      'تُظهر أخطاء العملاء عن بُعد (FTP / WebDAV / SFTP / SMB) الآن رسائل مترجمة وواضحة بدلاً من الاستثناءات الإنجليزية الخام - مثل فشل الاتصال، فشل تسجيل الدخول، انتهاء المهلة، تم رفض الإذن، الملف غير موجود.';

  @override
  String get remote_err_cancelled => 'تم إلغاء العملية';

  @override
  String get remote_err_auth =>
      'فشل تسجيل الدخول: اسم المستخدم أو كلمة المرور غير صحيحين. عند استخدام مفتاح، تحقق من المفتاح الخاص وكلمة المرور الخاصة به.';

  @override
  String get remote_err_not_connected =>
      'غير متصل بالخادم. اتصل أولاً ثم حاول مجدداً.';

  @override
  String get remote_err_not_found =>
      'الملف أو المجلد غير موجود (ربما تم نقله أو حذفه).';

  @override
  String get remote_err_timeout =>
      'انتهت مهلة الاتصال: استجابة الخادم بطيئة جداً أو الشبكة غير مستقرة. حاول لاحقاً.';

  @override
  String get remote_err_connection =>
      'تعذر الاتصال بالخادم: تحقق من العنوان والمنفذ والشبكة وأن الخادم يعمل.';

  @override
  String get remote_err_reconnect =>
      'انقطع الاتصال بالخادم ويجري محاولة إعادة الاتصال.';

  @override
  String get remote_err_download => 'فشل التنزيل. تحقق من الشبكة وحاول مجدداً.';

  @override
  String get remote_err_upload => 'فشل الرفع. تحقق من الشبكة وحاول مجدداً.';

  @override
  String get remote_err_delete => 'فشل الحذف. حاول مجدداً.';

  @override
  String get remote_err_rename => 'فشل إعادة التسمية. حاول مجدداً.';

  @override
  String get remote_err_create_dir => 'فشل إنشاء المجلد. حاول مجدداً.';

  @override
  String get remote_err_dir_open =>
      'تعذر فتح هذا المجلد. تأكد أن لديك حق الوصول.';

  @override
  String remote_err_server(Object code) {
    return 'أرجع الخادم خطأً (رمز الحالة $code). تواصل مع مسؤول الخادم.';
  }

  @override
  String get remote_err_generic => 'فشلت العملية. حاول مجدداً.';

  @override
  String get app_icon_add_title => 'إضافة إلى الشاشة الرئيسية';

  @override
  String get app_icon_add_body =>
      '‏لا يسمح Android باستبدال أيقونة التطبيق بصورة خارجية. استخدم أحد الخيارات التالية لوضع صورتك المخصصة على الشاشة الرئيسية:';

  @override
  String get app_icon_add_shortcut => 'اختصار';

  @override
  String get app_icon_add_shortcut_desc => 'يضيف أيقونة تشغيل بصورتك المخصصة';

  @override
  String get app_icon_add_widget => 'أداة الشاشة الرئيسية';

  @override
  String get app_icon_add_widget_desc =>
      '‏أداة بحجم 1×1، متوافقة مع جميع المشغّلات';

  @override
  String get app_icon_add_change_image => 'تغيير الصورة';

  @override
  String get app_icon_add_change_image_desc =>
      'اختيار صورة أخرى لتكون الأيقونة';

  @override
  String get app_icon_add_cancelled => 'لم تتم الإضافة: تم الإلغاء';

  @override
  String get app_icon_add_unsupported =>
      '‏لا يدعم مشغّل الشاشة الإضافة التلقائية — اضغط مطولاً على الشاشة الرئيسية للإضافة يدويًا';

  @override
  String get vault_encrypt_done => 'تم التشفير بنجاح';

  @override
  String get vault_decrypt_done => 'تم فك التشفير بنجاح';

  @override
  String vault_encrypt_partial(Object failed, Object success) {
    return 'اكتمل التشفير: نجح $success، فشل $failed';
  }

  @override
  String vault_decrypt_partial(Object failed, Object success) {
    return 'اكتمل فك التشفير: نجح $success، فشل $failed';
  }

  @override
  String get vault_no_encrypted_selected => 'لا توجد عناصر مشفرة محددة';

  @override
  String vault_decrypt_confirm_multi_desc(Object count) {
    return 'هل تريد فك تشفير $count ملفاً محدداً؟ ستصبح الملفات ملفات عادية بعد فك التشفير.';
  }

  @override
  String get vault_removed_from_list => 'تمت الإزالة من القائمة';

  @override
  String get cl210_feat_6 =>
      'مقياس مستوى الصوت: افتحه من صندوق الأدوات أو القائمة الجانبية لقياس الضجيج المحيط في الوقت الفعلي، مع منحنى الضجيج وتقييم البيئة وإرشادات عن تأثيره على السمع.';

  @override
  String get cl210_features => 'ميزات جديدة';

  @override
  String get cl210_feat_1 =>
      'تشغيل الفيديو في الخلفية: خيار جديد يُبقي التشغيل مستمرًا بعد مغادرة المشغّل، ويتيح الإشعار التشغيل والإيقاف المؤقت وتغيير الموضع.';

  @override
  String get cl210_feat_2 =>
      'مؤقت إيقاف الفيديو: إيقاف التشغيل بعد 15 أو 30 أو 45 أو 60 دقيقة، ويمكن إلغاء المؤقت المضبوط في أي وقت.';

  @override
  String get cl210_feat_3 =>
      '«فتح بواسطة» للمجلدات: كان هذا الخيار متاحًا للملفات فقط، ويعمل الآن في عرض الشبكة والقائمة واللوحين.';

  @override
  String get cl210_feat_4 =>
      'الخصائص في كل مكان: قائمة النقاط الثلاث في المتصفح و«الأخيرة» والفئات تعرض خصائص الملفات والمجلدات.';

  @override
  String get cl210_feat_5 =>
      'يمكن إلغاء مجلد البداية: المجلد المعيّن كبداية يعرض «إلغاء التعيين كبداية» في قائمته.';

  @override
  String get cl210_ui => 'الواجهة والاستخدام';

  @override
  String get cl210_ui_1 =>
      'أصبحت قائمة النقاط الثلاث شبكة أيقونات: الأيقونة في الأعلى والنص أسفلها، والنصوص الطويلة تمتد على سطرين، وتُرتّب العناصر في ثلاثة أو أربعة أعمدة حسب عددها.';

  @override
  String get cl210_ui_2 =>
      'تتشارك قوائم المتصفح والفئات الترتيب نفسه، ويحتل «تعيين كبداية» الموضع نفسه الذي يشغله «إظهار في المجلد».';

  @override
  String get cl210_ui_3 =>
      'تحسين محاذاة شبكة الأيقونات: حتى عند التفاف النص المترجم الطويل، تبقى أيقونات الصف على الخط الأفقي نفسه.';

  @override
  String get cl210_ui_4 =>
      'أصبح زر النقاط الثلاث للملفات والمجلدات عموديًا، في عروض الشبكة والقائمة والمدمج.';

  @override
  String get cl210_ui_5 =>
      'تحسين تشغيل الفيديو: لم يعد السحب للتنقل يقطع التشغيل، وانتقل زر القفل إلى منتصف الحافة اليسرى حيث يبقى ظاهرًا.';

  @override
  String get cl210_fixes => 'إصلاحات';

  @override
  String get cl210_fix_1 =>
      'تم الإصلاح: تعذّر إنشاء الملفات والمجلدات والأرشيفات داخل المجلدات المقيدة Android/data وAndroid/obb. صُحّح أسلوب مسار الكتابة، وأصبح منح الإذن يتم لكل مجلد تطبيق على حدة.';

  @override
  String get cl210_fix_2 =>
      'لم يعد فشل الإنشاء يمر بصمت: يظهر السبب، وعند الإنشاء مباشرة في Android/data يُطلب منك فتح مجلد التطبيق أولًا.';

  @override
  String get cl210_fix_3 =>
      'تم الإصلاح: خيار «تثبيت في الأعلى» في قائمة التحديد المتعدد بصفحة الفئات لم يعمل (حُفظ التثبيت لكن القائمة لم تُعَد ترتيبها)، وصُحّح نص القائمة إلى «إلغاء التثبيت».';

  @override
  String get cl210_fix_4 =>
      'تم الإصلاح: خيار «إلغاء التعيين كبداية» لم يعمل لأن الإعداد لم يُحذف فعليًا.';

  @override
  String get cl210_fix_5 =>
      'تم الإصلاح: خيار «الخصائص» لم يستجب في بعض الصفحات.';

  @override
  String get cl200_notice => 'تغيير الإصدار واسم الحزمة (يُرجى القراءة)';

  @override
  String get cl200_notice_1 =>
      'تمت ترقية الإصدار إلى 2.0.0، وتغيّر اسم الحزمة (معرّف التطبيق) من com.sequl.zenfile إلى com.sequl.zenfile2. يُثبَّت الإصدار 2.0 كتطبيق مستقل ولا يستبدل الإصدار 1.x.';

  @override
  String get cl200_notice_2 =>
      'السبب: أُعيد تصميم بنية تشفير الخزنة ولم تعد متوافقة مع بيانات الخزنة في الإصدارات القديمة. اسم الحزمة الجديد يسمح بوجود الإصدارين معًا ويمنع التثبيت فوق الإصدار القديم من إتلاف بياناتك.';

  @override
  String get cl200_notice_3 =>
      'قم بالنسخ الاحتياطي بنفسك أولًا: في الإصدار القديم افتح «الخزنة → النسخ الاحتياطي / الاستعادة → تصدير نسخة»، ثم في الإصدار الجديد افتح «الخزنة → النسخ الاحتياطي / الاستعادة → استيراد نسخة».';

  @override
  String get cl200_notice_4 =>
      'لا تُزِل الإصدار القديم إلا بعد التأكد من اكتمال البيانات في الإصدار الجديد. الملفات المشفَّرة في وضع الحماية موجودة في مجلد التطبيق الخاص وتُمحى عند إزالة التطبيق، فلا تُزِله أولًا أبدًا.';

  @override
  String get cl200_notice_5 =>
      'بسبب تغيّر اسم الحزمة، يجب منح الأذونات الممنوحة لكل حزمة مثل Shizuku من جديد في الإصدار الجديد.';

  @override
  String get cl200_vault => 'الخزنة';

  @override
  String get cl200_vault_1 =>
      'ملفات كلمات مرور متعددة: يمكنك ربط ملف كلمة مرور مختلف بكل مجلد. يتم التشفير وفك التشفير بالكامل على الجهاز، ولا تخرج كلمة المرور الرئيسية والملح منه أبدًا.';

  @override
  String get cl200_vault_2 =>
      'المجلدات المشفَّرة عن بُعد: اربط مجلد rclone crypt في السحابة مباشرة، فيُفك تشفيره على الجهاز ويُعرض بأسماء واضحة، مع تشغيل الصوت والفيديو بالبث المباشر دون تنزيل الملف كاملًا.';

  @override
  String get cl200_vault_3 =>
      'التشفير في مكانه: تُشفَّر الملفات حيث توجد، فيبقى الموقع وهيكل المجلدات كما هو. يعرض المتصفح شارة قفل، ولا ترى التطبيقات الأخرى سوى أسماء مشفَّرة.';

  @override
  String get cl200_vault_4 =>
      'صفحة المساعدة: استُبدلت شارة «مفعّل» أعلى يمين الخزنة بزر «مساعدة» يشرح أبرز المزايا والعمليات الأساسية والتوافق.';

  @override
  String get cl200_settings => 'تغييرات في الإعدادات';

  @override
  String get cl200_settings_1 =>
      'نُقلت «إعدادات الأمان» التي كانت في الصفحة الرئيسية للخزنة إلى صفحة «الإعدادات».';

  @override
  String get cl200_fixes => 'إصلاحات وتحسينات';

  @override
  String get cl200_fix_1 =>
      'تم الإصلاح: في المتصفح كانت جميع ملفات المجلد المشفَّر عن بُعد تظهر بأيقونة تنسيق غير معروف.';

  @override
  String get cl200_fix_2 =>
      'تم الإصلاح: تعذّر تشغيل الصوت والفيديو المشفَّرين عن بُعد بالبث وعرض الصور، ويحدث ذلك عندما لا تُبلّغ الخدمة السحابية عن حجم الملف فيصبح الحجم بعد فك التشفير صفرًا.';

  @override
  String get cl200_fix_3 =>
      'تم الإصلاح: لم تكن الصور المصغّرة تُحمَّل في المجلدات المشفَّرة عن بُعد.';

  @override
  String get cl200_fix_4 =>
      'تحسين أداء البث بإزالة طلب شبكة غير ضروري لكل كتلة، ما يجعل تشغيل الوسائط المشفَّرة عن بُعد والتنقل فيها أكثر سلاسة.';

  @override
  String get vault_help => 'مساعدة';

  @override
  String get vault_help_title => 'مساعدة الخزنة';

  @override
  String get vault_help_intro =>
      'تستخدم الخزنة تنسيق crypt نفسه المستخدم في rclone. يتم التشفير وفك التشفير بالكامل على الجهاز، ولا يخرج المفتاح منه أبدًا.';

  @override
  String get vault_help_highlights => 'أبرز المزايا';

  @override
  String get vault_help_hl1_title => 'تشفير بدون معرفة مسبقة';

  @override
  String get vault_help_hl1_desc =>
      'تبقى كلمة المرور الرئيسية والملح على هذا الجهاز فقط، فلا يمكن لأي خدمة سحابية أو طرف ثالث فك تشفير ملفاتك.';

  @override
  String get vault_help_hl2_title => 'متوافق مع rclone و OpenList';

  @override
  String get vault_help_hl2_desc =>
      'يستخدم نفس تنسيق crypt، لذلك يمكن لـ rclone على الكمبيوتر فك تشفير الملفات نفسها.';

  @override
  String get vault_help_hl3_title => 'كلمات مرور متعددة وقراءة عن بُعد';

  @override
  String get vault_help_hl3_desc =>
      'يمكن ربط ملف كلمة مرور مختلف بكل مجلد، ويمكن تصفح المجلدات المشفّرة عن بُعد وتشغيلها دون تنزيلها كاملة.';

  @override
  String get vault_help_basics => 'العمليات الأساسية';

  @override
  String get vault_help_b1_title => '١. اضبط كلمة المرور الرئيسية أولًا';

  @override
  String get vault_help_b1_desc =>
      'اضبط كلمة المرور الرئيسية والملح في «ملفات كلمات المرور» واحفظهما جيدًا؛ فهما مستقلتان عن كلمة مرور فتح الخزنة.';

  @override
  String get vault_help_b2_title => '٢. تشفير الملفات';

  @override
  String get vault_help_b2_desc =>
      'حدد الملفات في المتصفح، ثم اضغط تشفير واختر التشفير في مكانه أو في وضع الحماية.';

  @override
  String get vault_help_b3_title => '٣. العرض والفتح';

  @override
  String get vault_help_b3_desc =>
      'تُدرج العناصر المشفّرة في الخزنة، وعند الضغط عليها تُفك تشفيرها مؤقتًا للمعاينة.';

  @override
  String get vault_help_b4_title => '٤. فك التشفير';

  @override
  String get vault_help_b4_desc =>
      'حدد عنصرًا واضغط فك التشفير لإعادته ملفًا عاديًا إلى مكانه الأصلي.';

  @override
  String get vault_help_b5_title => '٥. النسخ الاحتياطي والاستعادة';

  @override
  String get vault_help_b5_desc =>
      'صدّر من «النسخ الاحتياطي / الاستعادة» نسخة تتضمن ملفات التشفير قبل إزالة التطبيق.';

  @override
  String get vault_help_compat => 'التوافق';

  @override
  String get vault_help_c1_title => 'تنسيق التشفير';

  @override
  String get vault_help_c1_desc =>
      'يستخدم المحتوى XSalsa20-Poly1305، وتُشفَّر الأسماء عبر EME ثم تُرمَّز بـ base32/base64، ويمكن إضافة اللاحقة .bin.';

  @override
  String get vault_help_c2_title => 'السحابة والمزامنة';

  @override
  String get vault_help_c2_desc =>
      'تتم مزامنة النص المشفّر مع أي سحابة أو أداة مزامنة؛ والخادم لا يرى سوى النص المشفّر ولا يعرف الأسماء الحقيقية.';

  @override
  String get vault_help_c3_title => 'القيود المعروفة';

  @override
  String get vault_help_c3_desc =>
      'الأسماء المشفّرة أطول بكثير، وقد تفشل الأسماء الطويلة جدًا؛ أعد التسمية داخل التطبيق فقط، فتعديل الاسم المشفّر يجعل الملف غير قابل لفك التشفير.';

  @override
  String get vault_help_inplace => 'التشفير في مكانه';

  @override
  String get vault_help_inplace_intro =>
      'يشفّر التشفير في مكانه الملفات حيث توجد: يستبدل المحتوى والاسم بنص مشفّر، ويبقى الملف في مجلده الأصلي دون الانتقال إلى مجلد الخزنة الخاص.';

  @override
  String get vault_help_ip1_title => 'العلاقة بالمجلد الأصلي';

  @override
  String get vault_help_ip1_desc =>
      'يبقى الموقع وهيكل المجلدات كما هو، وتظهر على الملفات المشفّرة شارة قفل في المتصفح.';

  @override
  String get vault_help_ip2_title => 'ما تراه التطبيقات الأخرى';

  @override
  String get vault_help_ip2_desc =>
      'ترى برامج إدارة الملفات والمشغلات الأخرى أسماءً مشفّرة بلا معنى ولا يمكنها فتحها، وهذا هو المقصود من الحماية.';

  @override
  String get vault_help_ip3_title => 'متى تستخدمه';

  @override
  String get vault_help_ip3_desc =>
      'عند الرغبة في الحفاظ على هيكل المجلدات مع استمرار تطبيقات السحابة الخارجية في مزامنة هذه الملفات.';

  @override
  String get vault_help_ip4_title => 'المخاطر والنصائح';

  @override
  String get vault_help_ip4_desc =>
      'يستبدل التشفير الملف الأصلي مباشرة، وقد يترك الانقطاع ملفات ناقصة. احتفظ بنسخة احتياطية أولًا وتحقق من صلاحية الكتابة عند فك التشفير.';

  @override
  String get vault_help_notice => 'ملاحظات';

  @override
  String get vault_help_n1 =>
      'لا يمكن تغيير كلمة المرور والملح اللذين استُخدما بالفعل في التشفير؛ أنشئ ملفًا جديدًا عند الحاجة.';

  @override
  String get vault_help_n2 =>
      'تخزَّن الملفات المشفّرة في وضع الحماية داخل مجلد التطبيق الخاص وتُحذف عند إزالة التطبيق.';

  @override
  String get vault_help_n3 =>
      'في حال نسيان كلمة المرور الرئيسية لن يمكن استعادة أي ملف مشفّر، لذا صدّر نسخة احتياطية دائمًا.';

  @override
  String get vault_remote_encrypt => 'تشفير بعيد';

  @override
  String get vault_import_source_title => 'اختر مصدر التشفير';

  @override
  String get vault_import_source_remote => 'بعيد';

  @override
  String get vault_import_source_remote_desc =>
      'ربط مجلد مشفّر بعيد أو تشفير الملفات المحلية ورفعها';

  @override
  String get vault_link_remote_crypt_desc =>
      'ربط مجلد rclone crypt موجود على الخادم (فك التشفير على الجهاز)';

  @override
  String get vault_encrypt_upload => 'تشفير ورفع إلى الخادم البعيد';

  @override
  String get vault_encrypt_upload_desc =>
      'اختيار ملفات محلية وتشفيرها ورفعها إلى الخادم البعيد';

  @override
  String get vault_encrypt_uploading => 'جارٍ التشفير والرفع…';

  @override
  String get vault_encrypt_upload_done => 'اكتمل الرفع المشفّر';

  @override
  String get vault_encrypt_upload_failed => 'فشل الرفع المشفّر';

  @override
  String get crypt_remote_upload => 'تشفير ورفع';

  @override
  String get crypt_remote_download => 'فك التشفير والتنزيل';

  @override
  String get crypt_remote_downloading => 'جارٍ فك التشفير والتنزيل…';

  @override
  String get crypt_remote_download_done => 'اكتمل التنزيل مع فك التشفير';

  @override
  String get crypt_remote_download_failed => 'فشل التنزيل مع فك التشفير';

  @override
  String get vault_remote_crypt_open_failed => 'فشل فتح الملف المشفّر البعيد';

  @override
  String get vault_remote_crypt_unsupported =>
      'هذا النوع من الملفات غير مدعوم للبث المشفّر عن بُعد';

  @override
  String get vault_link_remote_crypt => 'ربط مجلد مشفّر بعيد';

  @override
  String get vault_link_remote_crypt_success => 'تم ربط المجلد المشفّر البعيد';

  @override
  String get vault_unlink_remote_crypt => 'إلغاء الربط';

  @override
  String get vault_exporting => 'جارٍ التصدير...';

  @override
  String get vault_importing => 'جارٍ الاستيراد...';

  @override
  String get vault_importing_backup => 'جارٍ استيراد النسخة الاحتياطية...';

  @override
  String get vault_restoring => 'جارٍ الاستعادة...';

  @override
  String get vault_decrypting => 'جارٍ فك التشفير...';

  @override
  String get vault_decrypt_open_progress => 'جارٍ فك التشفير والفتح...';

  @override
  String get crash_report_saved =>
      'تم اكتشاف خروج غير طبيعي سابق. تم حفظ تقرير التشخيص في ZenFile/crash';

  @override
  String get vault_import_backup_confirm =>
      'سيؤدي الاستيراد إلى الكتابة فوق صندوق الخزنة الحالي وإعدادات التشفير بمحتوى النسخة الاحتياطية (كلمة مرور فتح القفل غير متأثرة). المتابعة؟';

  @override
  String vault_load_error(Object error) {
    return 'فشل تحميل الخزنة: $error';
  }

  @override
  String get vault_restore_folder_hint =>
      'للمجلدات، اضغط مطولاً واختر «استعادة» لعرضها في الموقع الأصلي';

  @override
  String vault_decrypt_open_failed(Object error) {
    return 'فشل فك التشفير والفتح: $error';
  }

  @override
  String get vault_badge_inplace => 'في المكان';

  @override
  String get vault_badge_sandbox => 'صندوق الحماية';

  @override
  String get vault_item_folder => 'مجلد';

  @override
  String get crypt_need_master_title =>
      'لم يتم تعيين كلمة المرور الرئيسية للتشفير';

  @override
  String get crypt_need_master_body =>
      'يستخدم التشفير في المكان وصندوق الحماية كلاهما كلمة المرور الرئيسية من إعدادات التشفير. يرجى تعيينها أولاً.';

  @override
  String get crypt_master_banner =>
      'كلمة المرور الرئيسية والملح المُعدَّان هنا يُستخدمان للتشفير في المكان وصندوق الحماية. احفظهما جيداً؛ فهما مستقلان عن كلمة مرور فتح قفل الخزنة.';

  @override
  String get crypt_profile_name => 'اسم التشفير';

  @override
  String get crypt_profile_name_hint => 'مثال: العمل / شخصي';

  @override
  String get crypt_profile_name_required => 'يرجى إدخال اسم التشفير';

  @override
  String get crypt_profile_name_duplicate => 'هذا الاسم موجود بالفعل';

  @override
  String get crypt_profile_title_new => 'ملف تعريف تشفير جديد';

  @override
  String get crypt_profile_title_edit => 'تحرير ملف تعريف التشفير';

  @override
  String get crypt_profile_section => 'إعداد كلمة المرور';

  @override
  String get crypt_profile_add => 'ملف تعريف جديد';

  @override
  String get crypt_profile_default => 'الافتراضي';

  @override
  String get crypt_profile_set_default => 'تعيين كافتراضي';

  @override
  String get crypt_profile_set_default_desc =>
      'الملفات بدون ملف تعريف مرتبط تستخدم هذا';

  @override
  String get crypt_profile_default_done => 'تم تحديث الملف الافتراضي';

  @override
  String get crypt_profile_delete_message =>
      'حذف ملف التعريف هذا يجعل الملفات المشفرة به غير قابلة للفك.';

  @override
  String get crypt_profile_empty => 'لا يوجد ملف تعريف تشفير بعد';

  @override
  String get crypt_profile_action_config => 'ملف التعريف';

  @override
  String get crypt_profile_select_title => 'اختيار ملف تعريف التشفير';

  @override
  String get crypt_profile_bound_done => 'تم ربط ملف التعريف';

  @override
  String get crypt_profile_credential_locked => 'مقفل';

  @override
  String get crypt_profile_credential_locked_desc =>
      'كلمة المرور والملح يحددان المفتاح. تغييرهما يجعل الملفات المشفرة غير قابلة للفك — أنشئ ملف تعريف جديدًا بدلًا من ذلك.';

  @override
  String get crypt_profile_suffix_none => 'بدون لاحقة';

  @override
  String get crypt_profile_sandbox_title => 'تغيير ملف تعريف Sandbox';

  @override
  String get crypt_profile_sandbox_message =>
      'تستخدم Sandbox ملف تعريف واحدًا ككل. بعد التغيير قد تظهر ملفات أخرى كنص مشفر. المتابعة؟';

  @override
  String get crypt_mount_section => 'المواقع المشفرة';

  @override
  String get crypt_settings_subtitle => 'إدارة المجلدات المشفرة ونقاط التثبيت';

  @override
  String get crypt_add_mount => 'إضافة مجلد مشفر';

  @override
  String get crypt_edit_mount => 'تعديل المجلد المشفر';

  @override
  String get crypt_no_mounts_title => 'لا توجد مجلدات مشفرة';

  @override
  String get crypt_no_mounts_subtitle => 'اضغط الزر أدناه لإضافة أول مجلد مشفر';

  @override
  String get crypt_field_name => 'الاسم';

  @override
  String get crypt_field_name_hint =>
      'اختياري؛ يُستخدم اسم المجلد إذا تُرك فارغاً';

  @override
  String get crypt_field_path => 'مسار المجلد';

  @override
  String get crypt_field_path_hint => 'اختر المجلد لتشفيره';

  @override
  String get crypt_field_password => 'كلمة المرور';

  @override
  String get crypt_field_confirm_password => 'تأكيد كلمة المرور';

  @override
  String get crypt_error_path_required => 'يرجى اختيار مسار المجلد';

  @override
  String get crypt_error_password_required => 'يرجى إدخال كلمة المرور';

  @override
  String get crypt_error_password_short => 'يجب ألا تقل كلمة المرور عن 4 أحرف';

  @override
  String get crypt_error_password_mismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get crypt_section_mode => 'وضع التشفير';

  @override
  String get crypt_mode_inplace => 'التشفير في المكان';

  @override
  String get crypt_mode_inplace_desc =>
      'تبقى الملفات في مكانها؛ تُشفَّر الأسماء والمحتويات';

  @override
  String get crypt_mode_sandbox => 'تشفير صندوق الحماية';

  @override
  String get crypt_mode_sandbox_desc =>
      'تُنقل الملفات إلى صندوق الحماية؛ أكثر أماناً لكن أبطأ قليلاً';

  @override
  String get crypt_section_advanced => 'خيارات متقدمة';

  @override
  String get crypt_advanced_toggle => 'إظهار خيارات التشفير المتقدمة';

  @override
  String get crypt_field_filename_enc => 'تشفير أسماء الملفات';

  @override
  String get crypt_field_dirname_enc => 'تشفير أسماء المجلدات';

  @override
  String get crypt_field_filename_encoding => 'ترميز أسماء الملفات';

  @override
  String get crypt_field_suffix => 'لاحقة التشفير';

  @override
  String get crypt_field_salt => 'الملح (اختياري)';

  @override
  String get crypt_field_salt_hint => 'يُنشأ تلقائياً إذا تُرك فارغاً';

  @override
  String get crypt_action_browse => 'تصفح';

  @override
  String get crypt_delete_title => 'حذف المجلد المشفر';

  @override
  String crypt_delete_message(Object name) {
    return 'حذف إعدادات التشفير لـ«$name»؟ لن يتم حذف الملفات.';
  }

  @override
  String get crypt_filename_enc => 'أسماء الملفات';

  @override
  String get crypt_share_title => 'مشاركة المجلد المشفر';

  @override
  String get crypt_share_hint =>
      'امسح رمز QR لاستيراد إعدادات التشفير. كلمة المرور مطلوبة لفك تشفير الملفات.';

  @override
  String get crypt_action_share => 'مشاركة';

  @override
  String get crypt_share_password_note =>
      'كلمة المرور غير مضمَّنة في رمز QR. شاركها بشكل منفصل عبر قناة آمنة.';

  @override
  String get crypt_action_encrypt => 'تشفير الآن';

  @override
  String get crypt_action_decrypt => 'فك التشفير';

  @override
  String get crypt_encrypt_title => 'تأكيد التشفير';

  @override
  String get crypt_encrypt_message =>
      'سيتم تشفير جميع الملفات والمجلدات الفرعية. لن تتمكن أدوات إدارة الملفات الأخرى من رؤية المحتوى أو الأسماء. المتابعة؟';

  @override
  String get crypt_encrypting => 'جارٍ التشفير...';

  @override
  String get crypt_encrypt_success => 'اكتمل التشفير';

  @override
  String crypt_encrypt_failed(Object error) {
    return 'فشل التشفير: $error';
  }

  @override
  String get crypt_decrypt_title => 'تأكيد فك التشفير';

  @override
  String get crypt_decrypt_message =>
      'سيتم فك تشفير جميع الملفات والمجلدات الفرعية وستعود إلى حالتها الطبيعية. المتابعة؟';

  @override
  String get crypt_decrypting => 'جارٍ فك التشفير...';

  @override
  String get crypt_decrypt_success => 'اكتمل فك التشفير';

  @override
  String crypt_decrypt_failed(Object error) {
    return 'فشل فك التشفير: $error';
  }

  @override
  String get crypt_filename_enc_off => 'إيقاف';

  @override
  String get crypt_filename_enc_standard => 'قياسي';

  @override
  String get crypt_filename_enc_obfuscate => 'تشويش';

  @override
  String get crypt_filename_enc_base64 => 'Base64';

  @override
  String get crypt_filename_enc_base32 => 'Base32';

  @override
  String get crypt_filename_enc_base32768 => 'Base32768';

  @override
  String get crypt_dirname_enc_yes => 'نعم';

  @override
  String get crypt_dirname_enc_no => 'لا';

  @override
  String get crypt_params_locked_hint =>
      'تُقفل معلمات التشفير بعد الإنشاء. تغييرها يجعل الملفات المشفّرة الحالية غير قابلة للقراءة، لأن الأسماء على القرص أُنشئت بهذه الإعدادات. أنشئ ملفًا شخصيًا جديدًا إذا احتجت معلمات مختلفة.';

  @override
  String get vault_encrypt_new_files => 'تشفير الملفات الجديدة';

  @override
  String get vault_encrypt_new_files_none => 'لا توجد ملفات جديدة للتشفير';

  @override
  String get vault_encrypt_new_files_done =>
      'تم تشفير الملفات الجديدة ودمجها في هذا المجلد';

  @override
  String get vault_encrypt_files => '+ تشفير الملفات';

  @override
  String get vault_select_encryption_method => 'اختر طريقة التشفير';

  @override
  String get vault_inplace_encrypt => 'التشفير في المكان';

  @override
  String get vault_inplace_encrypt_desc =>
      'تبقى الملفات في المجلد الأصلي، وتُشفَّر أسماؤها بعد التشفير، مع شعار 🔐 في المتصفح';

  @override
  String get vault_sandbox_encrypt => 'تشفير صندوق الحماية';

  @override
  String get vault_sandbox_encrypt_desc =>
      'تُنقل الملفات إلى مجلد الخزنة الخاص، وتُخفى الأسماء، وتظهر فقط في صفحة الخزنة';

  @override
  String get vault_need_set_password => 'يجب تعيين كلمة المرور الرئيسية أولاً';

  @override
  String get vault_need_set_password_desc =>
      'يرجى أولاً إعداد كلمة المرور الرئيسية والملح في إعدادات التشفير، ثم يمكنك التشفير في المكان.';

  @override
  String get vault_go_set_password => 'تعيين كلمة المرور';

  @override
  String get vault_encrypting => 'جارٍ التشفير...';

  @override
  String get vault_encrypting_desc =>
      'جارٍ تشفير الملفات/المجلدات المحددة، يرجى الانتظار...';

  @override
  String vault_inplace_encrypt_done(Object count) {
    return 'اكتمل التشفير في المكان، تم تشفير $count ملف/مجلد';
  }

  @override
  String vault_encrypt_failed(Object error) {
    return 'فشل التشفير: $error';
  }

  @override
  String get vault_inplace_section => 'التشفير في المكان';

  @override
  String get vault_open_location => 'فتح الموقع';

  @override
  String get vault_decrypt_action => 'فك التشفير';

  @override
  String get vault_decrypt_confirm_title => 'فك تشفير الملف';

  @override
  String vault_decrypt_confirm_desc(Object name) {
    return 'هل تريد فك تشفير «$name»؟ سيعود الملف إلى حالته الطبيعية بعد فك التشفير.';
  }

  @override
  String get vault_decrypt_success => 'تم فك التشفير بنجاح';

  @override
  String vault_decrypt_failed(Object error) {
    return 'فشل فك التشفير: $error';
  }

  @override
  String get crypt_set_master_password => 'تعيين كلمة المرور الرئيسية للتشفير';

  @override
  String get vault_section_unencrypted => 'ملفات غير مشفرة';

  @override
  String get vault_section_inplace_files => 'ملفات مشفرة في مكانها';

  @override
  String get vault_section_sandbox_files => 'ملفات مشفرة في وضع الحماية';

  @override
  String get vault_import_files => 'استيراد ملفات/مجلدات';

  @override
  String get vault_action_encrypt => 'تشفير';

  @override
  String vault_import_done(Object enc, Object plain) {
    return 'تم الاستيراد: $plain غير مشفرة، $enc مشفرة';
  }

  @override
  String vault_import_partial(Object enc, Object failed, Object plain) {
    return 'تم الاستيراد: $plain غير مشفر، $enc مشفر، $failed فاشل';
  }

  @override
  String vault_import_failed_detail(Object error) {
    return 'فشل الاستيراد: $error';
  }

  @override
  String get vault_no_files => 'لا توجد ملفات';

  @override
  String get vault_decrypt_password_mismatch =>
      'لا يمكن لكلمة المرور أو الملح المكوّنين فك تشفير هذا الملف. يرجى إدخال كلمة المرور الرئيسية والملح الصحيحين.';

  @override
  String get vault_remove_from_list => 'إزالة';

  @override
  String get security_vault_switch_desc => 'تفعيل ميزة الخزنة الخاصة';

  @override
  String get security_verify_password_desc =>
      'أدخل كلمة المرور لفتح إعدادات الأمان';

  @override
  String get vault_verify_password_title => 'تحقق من كلمة المرور';

  @override
  String get vault_verify_password_hint => 'أدخل كلمة مرور الأمان';

  @override
  String get vault_go_security_settings => 'الانتقال إلى إعدادات الأمان';

  @override
  String get security_settings_subtitle =>
      'الخزنة، الحارس عن بُعد، حماية التطبيق وفتح القفل ببصمة الإصبع';

  @override
  String get vault_disabled_hint =>
      'الخزنة معطّلة. فعّلها في الإعدادات ← إعدادات الأمان';

  @override
  String get security_set_password_desc =>
      'عيّن كلمة مرور أمان للوصول إلى إعدادات الأمان وفك قفل الخزنة';

  @override
  String get security_confirm_password => 'أدخل كلمة المرور مرة أخرى للتأكيد';

  @override
  String get biometric_reason_security_settings =>
      'تحقّق من البصمة للوصول إلى إعدادات الأمان';

  @override
  String get toolbox_scan => 'مسح';

  @override
  String get scan_result_title => 'نتيجة المسح';

  @override
  String get scan_copy => 'نسخ';

  @override
  String get scan_copied => 'تم النسخ إلى الحافظة';

  @override
  String get scan_open_link => 'فتح الرابط';

  @override
  String get scan_continue => 'متابعة';

  @override
  String get scan_torch => 'الكشاف';

  @override
  String get scan_switch_camera => 'تبديل الكاميرا';

  @override
  String get scan_camera_error =>
      'تعذّر الوصول إلى الكاميرا. يرجى التحقق من إذن الكاميرا.';

  @override
  String get scan_hint =>
      'ضع رمز الاستجابة السريعة/الباركود داخل الإطار للمسح التلقائي';

  @override
  String get scan_from_gallery => 'من المعرض';

  @override
  String get scan_no_barcode => 'لم يتم اكتشاف رمز QR أو باركود في الصورة';

  @override
  String get ui_backup_confirm_title => 'تأكيد النسخ الاحتياطي';

  @override
  String ui_backup_confirm_message(String path) {
    return 'سيتم النسخ الاحتياطي إلى المسار التالي:\n$path\n\nهل تريد المتابعة؟';
  }

  @override
  String get ui_cancel_set_as_home => 'إلغاء التعيين كصفحة رئيسية';

  @override
  String get ui_unpin => 'إلغاء التثبيت';

  @override
  String get decibel_meter_title => 'مقياس الصوت';

  @override
  String get decibel_meter_current => 'المستوى الحالي';

  @override
  String get decibel_meter_verdict => 'التقييم';

  @override
  String get decibel_meter_curve => 'منحنى الضوضاء';

  @override
  String get decibel_meter_start => 'بدء القياس';

  @override
  String get decibel_meter_stop => 'إيقاف القياس';

  @override
  String get decibel_meter_level_quiet => 'هادئ';

  @override
  String get decibel_meter_level_normal => 'طبيعي';

  @override
  String get decibel_meter_level_noisy => 'صاخب';

  @override
  String get decibel_meter_level_very_noisy => 'صاخب جداً';

  @override
  String get decibel_meter_level_dangerous => 'خطير';

  @override
  String get decibel_meter_health_impact => 'التأثير على الصحة';

  @override
  String get decibel_meter_health_safe => 'بيئة طبيعية، لا ضرر على الصحة.';

  @override
  String get decibel_meter_health_moderate =>
      'بيئة صاخبة، التعرض الطويل قد يؤثر على السمع.';

  @override
  String get decibel_meter_health_harmful =>
      'صاخب جداً، التعرض الطويل قد يضر السمع.';

  @override
  String get decibel_meter_health_dangerous => 'مستوى خطير، ابتعد واحمِ سمعك!';

  @override
  String get decibel_meter_examples => 'أمثلة شائعة';

  @override
  String get decibel_meter_examples_safe =>
      'محادثة عادية (حوالي 50-60 ديسيبل)، مكتب هادئ، طنين الثلاجة.';

  @override
  String get decibel_meter_examples_moderate =>
      'مكنسة كهربائية (حوالي 70 ديسيبل)، شارع مزدحم، مطعم صاخب.';

  @override
  String get decibel_meter_examples_harmful =>
      'دراجة نارية (حوالي 90 ديسيبل)، مصنع، جزازة عشب، ازدحام مروري.';

  @override
  String get decibel_meter_examples_dangerous =>
      'منشار كهربائي (حوالي 110 ديسيبل)، حفل روك في الصف الأمامي، ألعاب نارية، إقلاع طائرة.';

  @override
  String get decibel_meter_perm_denied =>
      'يلزم إذن الميكروفون لقياس الصوت المحيط. يرجى تفعيله في الإعدادات.';

  @override
  String get decibel_meter_perm_title => 'يلزم إذن الميكروفون';

  @override
  String get decibel_meter_perm_settings =>
      'تم رفض إذن الميكروفون بشكل دائم. يرجى تفعيله لـ ZenFile في إعدادات النظام ثم إعادة المحاولة.';

  @override
  String get decibel_meter_perm_open_settings => 'فتح الإعدادات';

  @override
  String get msg_background_play => 'تشغيل في الخلفية';

  @override
  String get msg_sleep_timer => 'مؤقت النوم';

  @override
  String get msg_background_play_active =>
      'يعمل الآن في الخلفية، تحكم من الإشعار';

  @override
  String get ui_delete_confirm_enabled => 'تأكيد الحذف';

  @override
  String get ui_delete_confirm_subtitle =>
      'عرض مربع تأكيد قبل حذف الملفات. عند إيقاف التشغيل يتم الحذف مباشرة.';

  @override
  String ui_delete_more_items(int count) {
    return 'و$count أخرى';
  }

  @override
  String get ui_open_with_text_editor => 'فتح باستخدام محرر النصوص';

  @override
  String get ui_delete_confirm_dont_ask => 'لا تسأل مرة أخرى';

  @override
  String get ui_delete_confirm_dont_ask_title => 'إيقاف تأكيد الحذف؟';

  @override
  String get ui_delete_confirm_dont_ask_hint =>
      'سيتم حذف الملفات دون تأكيد. يمكنك إعادة تفعيله من «عام ← الوسائط والإجراءات الافتراضية ← تأكيد الحذف».';

  @override
  String get ui_move_to_recycle_bin => 'نقل إلى سلة المحذوفات';

  @override
  String get video_auto_fallback_soft =>
      'تم اكتشاف مشكلة في فك التشفير بالأجهزة. تم التبديل تلقائيًا إلى فك التشفير البرمجي.';

  @override
  String get video_vo_compat =>
      'تم اكتشاف مشكلة في عرض الفيديو. تم التبديل إلى وضع التوافق.';

  @override
  String get audio_opensles_title => 'وضع إخراج الصوت (AO)';

  @override
  String get audio_opensles_desc =>
      'لا يمكن لتطبيقات المؤثرات الصوتية (مثل RootlessJamesDSP) الارتباط إلا بأوضاع AudioTrack؛ أما OpenSL ES فيستخدم جلسة يخصصها النظام ولا يمكن الارتباط بها. يسري التبديل فورًا.';

  @override
  String get ui_transfers => 'الاتصالات';

  @override
  String get ui_profile => 'الملف الشخصي';

  @override
  String get msg_coming_soon => 'قريباً';

  @override
  String get toolbox_text_editor => 'محرر النصوص';

  @override
  String get ui_video_progress_always_show => 'إظهار شريط التقدم دائمًا';

  @override
  String get video_playback_info => 'معلومات التشغيل';

  @override
  String get video_screenshot => 'لقطة';

  @override
  String get video_screenshot_saved => 'تم حفظ اللقطة في المعرض';

  @override
  String get video_screenshot_failed => 'فشل التقاط اللقطة';

  @override
  String get ui_image_fit_width => 'ملاءمة العرض';

  @override
  String get ui_image_fit_height => 'ملاءمة الارتفاع';

  @override
  String get ui_image_fit_original => 'الحجم الأصلي';

  @override
  String get ui_image_fit_mode => 'وضع العرض';

  @override
  String get ui_image_seamless => 'تصفح متصل';

  @override
  String get ui_text_editor_new_file => 'إنشاء ملف نصي';

  @override
  String get ui_text_editor_import => 'استيراد ملف نصي';

  @override
  String get ui_bottom_tab_bar => 'شريط التنقل';

  @override
  String get ui_nav_bar_settings => 'إعدادات شريط التنقل';

  @override
  String get ui_show_nav_bar => 'إظهار شريط التنقل';

  @override
  String get ui_nav_bar_opacity => 'عتامة شريط التنقل';

  @override
  String get ui_nav_bar_opacity_hint =>
      'كلما انخفضت زادت الشفافية، وأعلى قيمة تعني تعتيمًا كاملاً';

  @override
  String get ui_nav_bar_opacity_reset => 'استعادة الافتراضي';

  @override
  String get ui_category_settings => 'إعدادات صفحة الفئات';

  @override
  String get ui_persistent_tab_bar => 'إبقاء شريط التنقل على الصفحات الأخرى';

  @override
  String get ui_pick_bottom_tab => 'تخصيص العناصر';

  @override
  String get ui_long_press_switch => 'اضغط مطولاً للتغيير';

  @override
  String ui_bottom_tab_slot(Object index) {
    return 'موضع $index';
  }

  @override
  String get ui_bottom_tab_custom_hint =>
      'يمكن استبدال العناصر السفلية بأي اختصار';

  @override
  String get app_icon_original => 'أيقونة كلاسيكية';

  @override
  String get cut_to_clipboard => 'قص إلى الحافظة';

  @override
  String get cut_to_other_window => 'قص إلى النافذة الأخرى';

  @override
  String get copy_to_clipboard => 'نسخ إلى الحافظة';

  @override
  String get copy_to_other_window => 'نسخ إلى النافذة الأخرى';

  @override
  String get auto_open_created_folder =>
      'فتح المجلدات التي تم إنشاؤها تلقائيًا';

  @override
  String get auto_open_created_folder_desc =>
      'الدخول تلقائيًا إلى المجلد بعد إنشائه';

  @override
  String get paste_keep_clipboard => 'الاحتفاظ بالحافظة بعد اللصق';

  @override
  String get paste_keep_clipboard_desc =>
      'يتم مسح الحافظة بعد اللصق إذا لم يتم التحديد';

  @override
  String get netdisk => 'قرص السحابة';

  @override
  String get netdisk_add => 'إضافة قرص سحابي';

  @override
  String get netdisk_quark => 'كوارك';

  @override
  String get netdisk_alipan => 'أليون درايف';

  @override
  String get netdisk_logged_in => 'تم تسجيل الدخول';

  @override
  String get netdisk_empty => 'لا توجد أقراص سحابية';

  @override
  String get netdisk_empty_hint =>
      'أضف قرصًا سحابيًا لتصفح وتنزيل وتشغيل الملفات';

  @override
  String get netdisk_login_hint =>
      'سجّل الدخول في الصفحة الرسمية المفتوحة، وستعود تلقائيًا بعد تسجيل الدخول';

  @override
  String get netdisk_login_loading => 'جارٍ تحميل صفحة تسجيل الدخول…';

  @override
  String get netdisk_auth_expired =>
      'انتهت صلاحية تسجيل الدخول، يرجى تسجيل الدخول مجددًا';

  @override
  String get netdisk_unsupported => 'هذه العملية غير مدعومة لهذا القرص';

  @override
  String get share_quick_transfer => 'رمز المشاركة السريعة';

  @override
  String get share_quick_transfer_hint =>
      'إرسال الملفات الأصلية كما هي؛ عرض رمز QR لمسح المستلم له. مناسب للملفات والمجلدات الكبيرة';

  @override
  String get share_normal_share => 'مشاركة عادية';

  @override
  String get share_normal_share_hint => 'مشاركة الملف الأصلي دون أي تعديل';

  @override
  String get share_safe_share => 'مشاركة آمنة';

  @override
  String get share_safe_share_hint =>
      'يزيل الموقع وبيانات الكاميرا وبيانات المستند؛ الملف الأصلي لا يتغير';

  @override
  String get share_nothing_found => 'لم يتم العثور على عناصر للمشاركة.';

  @override
  String share_prepare_error(Object error) {
    return 'خطأ أثناء تجهيز الملفات: $error';
  }

  @override
  String get share_preparing_title => 'جارٍ التحضير للمشاركة…';

  @override
  String get share_preparing_body => 'جارٍ معالجة الملفات، يُرجى الانتظار';

  @override
  String share_safe_unsupported(Object count) {
    return 'تعذّرت إزالة البيانات الوصفية من $count ملف/ملفات (قد تكون مشفّرة)، وتمت مشاركتها كما هي';
  }

  @override
  String get ui_ftp_password => 'كلمة مرور FTP';

  @override
  String get ui_ftp_password_required =>
      'يرجى تعيين كلمة مرور، وإلا سيرفض خادم FTP جميع العملاء';

  @override
  String get ui_web_share_password => 'كلمة مرور الوصول';

  @override
  String get ui_web_share_password_hint =>
      'اتركها فارغة لتعطيل المصادقة (لشبكة LAN الموثوقة فقط)';

  @override
  String ui_web_share_password_generated(Object password) {
    return 'تم إنشاء كلمة مرور تلقائيًا للوصول عبر الإنترنت: $password';
  }

  @override
  String get ui_web_share_password_required_for_tunnel =>
      'مطلوب كلمة مرور وصول للمشاركة عبر الإنترنت';

  @override
  String get crypt_auto_encrypt_section => 'الربط التلقائي';

  @override
  String get crypt_auto_encrypt_title => 'ربط الملفات المشفرة المحلية تلقائيًا';

  @override
  String get crypt_auto_encrypt_desc =>
      'عند التشغيل، يكتشف تصفح المجلدات المحلية المحتوى المشفَّر ويسجله في قائمة «التشفير في مكانه» بالخزنة، وتُعرض الأسماء بصيغتها الأصلية فورًا؛ وعند الإيقاف يعرض المتصفح الملفات كما هي على القرص (تظهر الملفات المشفَّرة بأسمائها المشفَّرة، لكنها تفتح وتفك تشفيرها بشكل طبيعي)؛ معطّل افتراضيًا';

  @override
  String crypt_auto_encrypt_watching(Object count) {
    return 'تم ربط $count مجلدًا مشفرًا محليًا';
  }

  @override
  String get crypt_auto_remote_title => 'ربط الملفات المشفرة البعيدة تلقائيًا';

  @override
  String get crypt_auto_remote_desc =>
      'عند التشغيل، يكتشف تصفح المجلدات البعيدة الملفات المشفَّرة ويسجلها، وتتحول المجلد الحالي إلى عرض الأسماء الأصلية فورًا، ويمكن فتحها وفك تشفيرها من الخزنة لاحقًا؛ وعند الإيقاف لا تُطبَّق إلا مجلدات التشفير البعيدة المرتبطة يدويًا؛ معطّل افتراضيًا';

  @override
  String get crypt_auto_assoc_note =>
      'ملاحظة: يعتمد كلا المفتاحين على قائمة المجلد التي تم تحميلها بالفعل (بدون طلبات شبكة إضافية)، لذا فإن التأثير على الأداء ضئيل جدًا. يمكن اكتشاف تشفير الأسماء «القياسي» فقط بشكل موثوق؛ ولا يمكن تمييز وضع obfuscate من الأسماء.';

  @override
  String get msg_name_invalid_title => 'اسم غير صالح';

  @override
  String get msg_name_invalid_separator =>
      'لا يمكن أن يحتوي الاسم على فواصل مسار مثل / أو \\';

  @override
  String get msg_name_invalid_dot => 'لا يمكن أن يكون الاسم . أو ..';

  @override
  String get msg_name_invalid_chars =>
      'يحتوي الاسم على أحرف غير صالحة (أحرف تحكم أو ينتهي بنقطة)';

  @override
  String get msg_transfer_target_conflict =>
      'يوجد ملف أو مجلد بالاسم نفسه في الوجهة؛ تم التخطي';

  @override
  String get msg_archive_password_required =>
      'هذا الملف المضغوط مشفّر. الرجاء إدخال كلمة المرور';

  @override
  String get msg_archive_password_invalid =>
      'كلمة المرور غير صحيحة. حاول مرة أخرى';

  @override
  String get msg_archive_content_unavailable =>
      'تعذّر قراءة محتوى الملف المضغوط. قد يكون الملف تالفًا أو كلمة المرور غير صحيحة';

  @override
  String get msg_archive_compress_failed => 'فشل الضغط';

  @override
  String get msg_archive_extract_failed => 'فشل الاستخراج';

  @override
  String get msg_extract_target_folder => 'مجلد الوجهة';

  @override
  String get lyric_display => 'كلمات الأغاني';

  @override
  String get lyric_mode_off => 'إيقاف';

  @override
  String get lyric_mode_single => 'سطر واحد';

  @override
  String get lyric_mode_half => 'نصف الشاشة';

  @override
  String get lyric_mode_full => 'ملء الشاشة';

  @override
  String get lyric_settings => 'إعدادات كلمات الأغاني';

  @override
  String get audioSpectrumToggle => 'المرئيات الطيفية';

  @override
  String get lyric_style_pv => 'عرض نصي متحرك';

  @override
  String get lyric_style_pv_desc => 'سطر عملاق مع حروف طائرة وآثار ضوء وومضات';

  @override
  String get lyric_style_echo => 'شظايا الصدى';

  @override
  String get lyric_style_echo_desc =>
      'الكلمات المُغنّاة تتحول إلى شظايا مجوفة تتطاير ببطء';

  @override
  String get lyric_style_drop => 'سقوط الجذب';

  @override
  String get lyric_style_drop_desc =>
      'تسقط الأحرف المُغنّاة من الأعلى وتستقر في مكانها مع حلقة ضوء وشظايا، وغير المُغنّاة تنتظر فوق';

  @override
  String get lyric_style_burst => 'اندفاع جانبي';

  @override
  String get lyric_style_burst_desc =>
      'تدخل الأحرف بالتناوب من اليمين واليسار مع أثر وارتداد، والحرف المُغنّى يطلق أشعة';

  @override
  String get lyric_style_cube => 'دوران مجسّم';

  @override
  String get lyric_style_cube_desc =>
      'يدخل كل حرف دائرًا حول محوره الرأسي بسماكة وظل، والمُغنّى يستمر في الدوران';

  @override
  String get lyric_style_punch => 'انفجار صدمي';

  @override
  String get lyric_style_punch_desc =>
      'ينكمش الحرف المُغنّى من ضعف الحجم إلى مكانه فجأة مع حلقات موجة صدمة وخطوط سرعة';

  @override
  String get lyric_style_wave => 'تموج';

  @override
  String get lyric_style_wave_desc =>
      'تتراقص الأحرف صعودًا وهبوطًا ويخبو انعكاسها المرآوي أسفلها';

  @override
  String get lyric_style_mixed => 'مختلط';

  @override
  String get lyric_style_mixed_desc =>
      'يظهر السطر الذي يُغنى فقط؛ ويحصل كل سطر عشوائياً على نمط كامل من بين عشرة أنماط';

  @override
  String get lyric_color_settings => 'ألوان كلمات الأغنية';

  @override
  String get lyric_color_unplayed => 'لم يتم التشغيل';

  @override
  String get lyric_color_unplayed_desc => 'كلمات لم تُغنَّ بعد';

  @override
  String get lyric_color_current => 'قيد التشغيل الآن';

  @override
  String get lyric_color_current_desc => 'المقطع الذي يُغنَّى الآن';

  @override
  String get lyric_color_played => 'تم التشغيل';

  @override
  String get lyric_color_played_desc => 'كلمات تم غناؤها';

  @override
  String get lyric_color_default => 'الافتراضي';

  @override
  String get lyric_color_reset => 'إعادة تعيين';

  @override
  String get lyric_offset => 'إزاحة كلمات الأغاني';

  @override
  String get lyric_offset_desc =>
      'تعديل توقيت كل كلمات الأغنية: السالب = أبكر، الموجب = أحدث';

  @override
  String get lyric_offset_swipe_hint =>
      'يمكنك أيضًا السحب على منطقة كلمات الأغاني في المشغّل: يمينًا لتقديم الكلمات، ويسارًا لتأخيرها، ثم الضغط على «إعادة تعيين» للاستعادة';

  @override
  String get lyric_offset_earlier => 'تقديم';

  @override
  String get lyric_offset_later => 'تأخير';

  @override
  String get lyric_offset_scope_current => 'الأغنية الحالية';

  @override
  String get lyric_offset_scope_global => 'عام';

  @override
  String get lyric_offset_effective => 'القيمة المطبقة';

  @override
  String get lyric_offset_reset => 'إعادة تعيين';

  @override
  String get lyric_offset_clear_current => 'إزالة إزاحة الأغنية';

  @override
  String get lyric_offset_input_title => 'أدخل قيمة الإزاحة';

  @override
  String get lyric_offset_input_hint => 'الإزاحة (بالثواني)';

  @override
  String get ui_bottom_tab_slot_disabled => 'مخفي';

  @override
  String get ui_settings_general => 'عام';

  @override
  String get ui_settings_general_desc =>
      'اللغة والمظهر والتاريخ والوقت وإجراءات الوسائط الافتراضية';

  @override
  String get ui_settings_category_page => 'إعدادات صفحة الفئات';

  @override
  String get ui_settings_category_page_desc =>
      'تخطيط الشاشة الرئيسية والاختصارات';

  @override
  String get ui_settings_browse_page => 'إعدادات صفحة التصفح';

  @override
  String get ui_settings_browse_page_desc =>
      'شريط العنوان والتبويبات والسحب والإفلات وتخطيط القائمة';

  @override
  String get ui_settings_nav_and_bar => 'إعدادات شريط التنقل';

  @override
  String get ui_settings_nav_and_bar_desc =>
      'الإظهار/الإخفاء والموضع والشفافية والتسميات';

  @override
  String get ui_settings_appearance_desc =>
      'لون التمييز والأيقونات والخط والوضع الأسود';

  @override
  String get ui_settings_behavior_desc =>
      'الصفحة الرئيسية الافتراضية ووضع التمرير وتنسيق الوقت';

  @override
  String get ui_settings_media_ops_desc =>
      'الصور المصغرة وطريقة الفتح وذاكرة العارض المؤقتة';

  @override
  String get ui_settings_apk_install_desc =>
      'التثبيت الصامت والاحتفاظ بحزمة APK وفحص الأمان';

  @override
  String get ui_settings_browser_nav_desc =>
      'شريط العنوان والتبويبات وتقسيم الشاشة والسحب والإفلات';

  @override
  String get ui_settings_list_layout_desc =>
      'العدّادات والأحجام وأزرار القائمة';

  @override
  String get ui_clone_feature_title => 'استنساخ التطبيقات';

  @override
  String get ui_clone_feature_desc =>
      'يعيد تجميع APK باسم حزمة مختلفة بحيث يمكن تثبيت النسخة المستنسخة مع التطبيق الأصلي وتشغيلها معاً. تُحفظ الحزم في Backups/Apps للتثبيت اليدوي.';

  @override
  String get ui_clone_menu => 'استنساخ التطبيق';

  @override
  String get ui_clone_limit_note =>
      'يتم توقيع الحزم المستنسخة بمفتاح مدمج مختلف عن توقيع التطبيق الأصلي؛ قد لا تعمل التطبيقات ذات التحقق الصارم من التوقيع (البنوك، الدفع) بعد الاستنساخ.';

  @override
  String get ui_clone_count_title => 'عدد النسخ';

  @override
  String ui_clone_count_desc(int n) {
    return 'سيتم إنشاء $n من حزم التثبيت بأسماء حزم مختلفة، وتُحفظ في Backups/Apps، ويمكن تثبيت كل منها مع التطبيق الأصلي.';
  }

  @override
  String get ui_clone_working => 'جارٍ إنشاء حزمة الاستنساخ…';

  @override
  String ui_clone_count_progress(int done, int total) {
    return 'جارٍ إنشاء النسخ ($done/$total)…';
  }

  @override
  String get ui_clone_done_one => 'تم إنشاء حزمة الاستنساخ';

  @override
  String ui_clone_done_many(int n) {
    return 'تم إنشاء $n من حزم الاستنساخ';
  }

  @override
  String get ui_clone_view => 'عرض';

  @override
  String get ui_clone_split_unsupported =>
      'هذا التطبيق عبارة عن APK مقسم (App Bundle) ولا يدعم الاستنساخ بعد.';

  @override
  String get ui_clone_read_failed =>
      'تعذّر قراءة ملف APK؛ قد يكون الملف تالفاً.';

  @override
  String ui_clone_failed(String e) {
    return 'فشل الاستنساخ: $e';
  }

  @override
  String get ui_clone_list_title => 'حزم الاستنساخ التي تم إنشاؤها';

  @override
  String get ui_clone_list_empty_title => 'لا توجد حزم استنساخ بعد';

  @override
  String get ui_clone_list_empty_desc =>
      'أنشئ من قائمة «استنساخ التطبيق» لملف APK أو تطبيق مثبت';

  @override
  String get ui_clone_install => 'تثبيت';

  @override
  String get ui_clone_share => 'مشاركة';

  @override
  String get ui_clone_delete => 'حذف';

  @override
  String ui_clone_delete_confirm(String name) {
    return 'حذف \"$name\"؟';
  }

  @override
  String get ui_clone_deleted => 'تم الحذف';

  @override
  String get ui_clone_install_failed => 'فشل التثبيت، يرجى التثبيت يدوياً';

  @override
  String ui_clone_count_item(int n) {
    return 'إنشاء $n';
  }

  @override
  String ui_clone_saved_ask(String path) {
    return 'تم الحفظ في $path. فتح الموقع؟';
  }

  @override
  String get ui_clone_open_ask => 'فتح هذا التطبيق؟';

  @override
  String get ui_clone_hardened_title => 'تم اكتشاف تقوية أو تغليف التطبيق';

  @override
  String get ui_clone_hardened_warn =>
      'هذا التطبيق محمي بتقوية الكود (غلاف يُفك تشفيره أثناء التشغيل). اسم الحزمة وصلاحيات المزوّد مضمّنة في كود محمي أو مكتبات أصلية. الاستنساخ يعيد كتابة البيان والموارد فقط، لذا يمكن تثبيت النسخة المستنسخة بجانب الأصلية لكنها غالباً ما تتعطل أو لا تعمل بشكل صحيح أثناء التشغيل.';

  @override
  String get ui_clone_hardened_continue => 'استنساخ على أي حال';

  @override
  String get ui_proxy_settings => 'إعدادات الوسيط';

  @override
  String get ui_proxy_direct => 'اتصال مباشر';

  @override
  String get ui_proxy_host => 'عنوان الوسيط';

  @override
  String get ui_proxy_port => 'منفذ الوسيط';

  @override
  String get ui_proxy_username => 'اسم مستخدم الوسيط';

  @override
  String get ui_proxy_password => 'كلمة مرور الوسيط';

  @override
  String get ui_proxy_hint =>
      'يتم تمرير الاتصالات عبر الوسيط SOCKS5 للوصول إلى الخوادم داخل الشبكة الافتراضية.';

  @override
  String get ui_feedback_title => 'إرسال ملاحظات';

  @override
  String get ui_crash_dialog_title => 'تم اكتشاف إنهاء غير متوقع';

  @override
  String get ui_crash_dialog_body =>
      'خرج التطبيق بشكل غير متوقع في المرة الأخيرة وتم إنشاء تقرير تشخيصي. يمكنك وصف المشكلة وإرسالها للمطور لمساعدتنا في تحديد المشكلة وإصلاحها.';

  @override
  String get ui_feedback_dialog_body =>
      'صف المشكلة أو الاقتراح، وسيتم إرسالها للمطور مع معلومات الجهاز وسجلات التشخيص.';

  @override
  String get ui_feedback_hint => 'صف المشكلة أو الاقتراح (اختياري)';

  @override
  String get ui_feedback_email_label => 'البريد الإلكتروني (اختياري)';

  @override
  String get ui_feedback_email_hint => 'اتركه لكي يتمكن المطور من التواصل معك';

  @override
  String ui_crash_attach_logs(int count) {
    return 'إرفاق سجلات التشخيص ($count)';
  }

  @override
  String get ui_feedback_send => 'إرسال';

  @override
  String get ui_feedback_later => 'لاحقاً';

  @override
  String get ui_feedback_sent => 'تم إرسال الملاحظات، شكراً لمساعدتك!';

  @override
  String get ui_feedback_failed =>
      'فشل الإرسال، يرجى التحقق من الشبكة والمحاولة مجدداً';

  @override
  String get ui_feedback_no_logs => 'لا توجد سجلات تشخيص متاحة';

  @override
  String get ui_privacy_policy_title => 'سياسة الخصوصية';

  @override
  String get privacy_intro =>
      'آخر تحديث: 2026-10-30\n\nيقدم مطوّر l930203811 تطبيق ZenFile («التطبيق»). نعالج المعلومات وفق مبدأ الحد الأدنى الضروري: لا يحتوي التطبيق على أي أدوات إعلانات أو تتبّع، وتُنفَّذ جميع عمليات الملفات محليًا على جهازك، ولا نرفع محتوى ملفاتك أو نبيعه أو نشاركه مع أي طرف ثالث. يُرجى قراءة هذه السياسة بعناية قبل الاستخدام:';

  @override
  String get privacy_perm_storage =>
      'إذن التخزين (إدارة جميع الملفات / الملفات الوسائطية): لتصفح الملفات المحلية ومكتبة الصوت والفيديو وتنظيمها ونقلها وتصنيفها. تُحفظ بيانات الملفات على جهازك فقط.';

  @override
  String get privacy_perm_mic =>
      'إذن الميكروفون: يُستخدم فقط لمقياس الديسيبل (قياس مستوى الصوت المحيط مباشرةً) ومرئي الطيف في مشغّل الصوت. لا يسجّل التطبيق الصوت أبدًا ولا يخزّنه ولا يرسل بيانات الميكروفون إلى أي خادم.';

  @override
  String get privacy_perm_location =>
      'إذن الموقع (الموقع الدقيق حتى Android 12؛ الأجهزة القريبة من Android 13 فما فوق): يُستخدم فقط للنقل السريع لاكتشاف الأجهزة في الشبكة المحلية. لا يتتبّع التطبيق موقع GPS أو تنقّلك أبدًا.';

  @override
  String get privacy_perm_others =>
      'الإشعارات: التحكم بالتشغيل في الخلفية وتقدّم عمليات النقل؛ العرض فوق التطبيقات الأخرى: كلمات الأغاني على سطح المكتب؛ تثبيت/إزالة الحزم: إدارة التطبيقات؛ الاستعلام عن جميع التطبيقات وسجل الاستخدام: إدارة التطبيقات وتحليل التخزين؛ موقع الصور: لتنظيم المكتبة حسب مكان التصوير فقط.';

  @override
  String get privacy_logs =>
      'سجلات الأعطال والتشخيص: عند خروج التطبيق بشكل غير طبيعي (تعطّل أو عدم استجابة) يُنشأ تقرير عطل محليًا (تتبّع المكدس، طراز الجهاز، إصدارات النظام والتطبيق). لا تُرفع التقارير إلا بعد تأكيدك الصريح (نافذة بدء التشغيل أو «الملاحظات»)، وتُستخدم فقط لتشخيص العيوب وإصلاحها. يمكنك رفض الرفع وحذف التقارير المحلية في أي وقت.';

  @override
  String get privacy_local_third =>
      'تخزين البيانات: تُحفظ جميع البيانات المذكورة محليًا على جهازك (مجلد خاص بالتطبيق)، ولا يُرسل أي شيء إلى أي خادم عدا تقارير الأعطال التي تؤكّد رفعها. مكوّنات الطرف الثالث: يدمج التطبيق Tencent Bugly لإحصاءات الأعطال، وهو يعمل فقط عند موافقتك على الرفع.';

  @override
  String get privacy_rights =>
      'حقوقك: يمكنك سحب أي إذن في أي وقت من إعدادات النظام؛ ومحو بيانات التطبيق يحذف جميع السجلات المحلية. لأي استفسار حول هذه السياسة، تواصل معنا عبر GitHub Issues (github.com/l930203811/ZenFile/issues) أو قنوات «التواصل والمشاركة» داخل التطبيق.\n\nتُحدَّث هذه السياسة مع تحديثات التطبيق؛ وعند أي تغيير جوهري سنطلب موافقتك مجددًا عند الإقلاع التالي.';

  @override
  String get ui_privacy_agree => 'الموافقة والمتابعة';

  @override
  String get ui_privacy_disagree => 'غير موافق';

  @override
  String get ui_privacy_read => 'فهمت';

  @override
  String get ui_privacy_exit_title => 'لم تتم الموافقة على سياسة الخصوصية';

  @override
  String get ui_privacy_exit_body =>
      'يجب الموافقة على سياسة الخصوصية لاستخدام هذا التطبيق.';

  @override
  String get ui_privacy_exit_yes => 'الخروج من التطبيق';

  @override
  String get ui_privacy_exit_no => 'المراجعة مجددًا';

  @override
  String get ui_special_thanks_title => 'شكر وتقدير خاص';

  @override
  String get thanks_donors_section => 'الداعمون';

  @override
  String get thanks_donors_note =>
      'شكرًا للأصدقاء التالين على دعمهم وثقتهم — كرمكم هو أكبر دافع لاستمرار تطوير ZenFile:';

  @override
  String get thanks_author_section => 'المؤلف الأصلي';

  @override
  String get thanks_author_note =>
      'طُوّر هذا المشروع استنادًا إلى NFile، وهو مشروع مفتوح المصدر من Senzme. شكرًا للأساس الممتاز:';

  @override
  String get thanks_icon_section => 'تصميم الأيقونة';

  @override
  String get thanks_icon_note =>
      'شكرًا للمستخدم الذي صمّم أيقونة التطبيق — فمنها تنشأ الانطباع الأول عن ZenFile:';

  @override
  String get thanks_opensource_section => 'مصدر مفتوح';

  @override
  String get thanks_opensource_note =>
      'يقف ZenFile على أكتاف هذه المكوّنات مفتوحة المصدر الممتازة (بلا ترتيب معين):';

  @override
  String get thanks_feedback_section => 'الاقتراحات والملاحظات';

  @override
  String get thanks_feedback_note =>
      'شكرًا للمستخدمين التالين على اقتراحاتهم القيّمة وتقارير الأخطاء التي جعلت ZenFile أفضل:';

  @override
  String get thanks_github_note =>
      'وكذلك لكل من أبلغ عن مشكلات عبر GitHub Issues:';

  @override
  String get dup_files_title => 'ملفات مكررة';

  @override
  String get dup_files_desc =>
      'يبحث عن ملفات متطابقة المحتوى ويحدد النسخ الأقدم افتراضيًا للتنظيف';

  @override
  String get dup_scan_button => 'فحص التكرار';

  @override
  String get dup_scanning => 'جارٍ فحص الملفات المكررة…';

  @override
  String get dup_none => 'لم يتم العثور على ملفات مكررة';

  @override
  String dup_found(int count, String size) {
    return 'تم العثور على $count مجموعة من الملفات المكررة، يمكن تحرير $size';
  }

  @override
  String get dup_auto_hint =>
      'تم تحديد النسخ الأقدم مسبقًا مع الاحتفاظ بأحدث نسخة في كل مجموعة؛ يمكنك التعديل قبل التنظيف';

  @override
  String dup_group_count(int count) {
    return '$count ملفات متطابقة';
  }

  @override
  String dup_reclaimable(String size) {
    return 'يمكن تحرير $size';
  }

  @override
  String get dup_keep_label => 'الاحتفاظ';

  @override
  String dup_selected(int count) {
    return 'تم تحديد $count ملفًا';
  }

  @override
  String get dup_clean_button => 'تنظيف';

  @override
  String get dup_clean_confirm_title => 'تنظيف الملفات المكررة؟';

  @override
  String dup_clean_confirm_body(int count, String size) {
    return 'سيتم حذف $count ملفًا وتحرير $size. يمكن التراجع إذا كانت سلة المحذوفات مفعّلة، وإلا فسيكون الحذف نهائيًا.';
  }

  @override
  String dup_clean_done(int count, String size) {
    return 'تم تنظيف $count ملفًا وتحرير $size';
  }

  @override
  String get dup_failed => 'فشل التنظيف، تحقق من الأذونات وحاول مرة أخرى';

  @override
  String get smb_share_enum_failed_title => 'تعذّر جلب قائمة المشاركات';

  @override
  String get smb_share_enum_failed_body =>
      'رفض الخادم طلب قائمة المشاركات (شائع في Windows مع حساب عادي). يمكنك إدخال اسم المشاركة يدويًا للاتصال مباشرة.';

  @override
  String get smb_share_manual_btn => 'إدخال اسم المشاركة';

  @override
  String get smb_share_input_title => 'اسم المشاركة';

  @override
  String get smb_share_input_body =>
      'أدخل اسم المشاركة نفسها (مثل Share أو D أو Documents) بدون عنوان IP وبدون شرطات مائلة.';

  @override
  String get smb_share_input_hint => 'مثال: Share أو D';

  @override
  String get smb_share_input_ok => 'اتصال';

  @override
  String get smb_share_input_cancel => 'إلغاء';

  @override
  String docSheetPreviewTruncated(int shown) {
    return 'الورقة كبيرة؛ يتم عرض أول $shown صفوف فقط. استخدم الزر في أعلى اليمين لفتح الملف في تطبيق خارجي';
  }

  @override
  String ui_storage_total_free(Object free, Object total) {
    return 'إجمالي $total، متاح $free';
  }

  @override
  String get path_alias_mapped => 'تم الفتح عبر المسار القياسي المعيّن';

  @override
  String get path_alias_internal_mapped =>
      'هذا المسار داخل وحدة التخزين الداخلية الخاصة لتطبيق آخر؛ تم فتح العرض الخارجي المقابل (إذا لم يكن موجودًا فلا يمكن قراءته)';

  @override
  String get ui_category_page_enable => 'تفعيل صفحة الفئات';

  @override
  String get ui_category_page_enable_desc =>
      'عند الإيقاف، يبدأ التطبيق على صفحة التصفح ولا تظهر صفحة الفئات في شريط التنقل السفلي';

  @override
  String get ui_time_date_off => 'إيقاف (إخفاء التاريخ والوقت)';

  @override
  String get cancelling_operation => 'جارٍ إلغاء العملية…';

  @override
  String socks5_imported(String tag) {
    return 'تم استيراد SOCKS5: $tag';
  }

  @override
  String get import_sagernet_link_title => 'استيراد رابط SagerNet / SOCKS5';

  @override
  String get sagernet_link_invalid =>
      'تنسيق الرابط غير صالح. المتوقع socks5://user:pass@host:port';

  @override
  String get paste_sagernet_link => 'لصق رابط SagerNet (socks5://...)';

  @override
  String get socks5_auth_failed =>
      'SOCKS5: اسم المستخدم أو كلمة المرور غير صحيحة';

  @override
  String get socks5_proxy_invalid => 'SOCKS5: مضيف أو منفذ البروكسي غير صالح';

  @override
  String get remote_err_access_denied =>
      'تم رفض الوصول: رفض الخادم الوصول إلى هذا الدليل (صلاحيات المشاركة غير كافية).';

  @override
  String get editor_toc => 'الفهرس';

  @override
  String get editor_toc_empty => 'لم يتم العثور على فصول';

  @override
  String get editor_prev_match => 'التطابق السابق';

  @override
  String get editor_next_match => 'التطابق التالي';

  @override
  String get qt_mode_p2p => 'اتصال Wi-Fi المباشر';

  @override
  String get qt_mode_lan => 'شبكة محلية';

  @override
  String get qt_lan_discovered_devices => 'الأجهزة المكتشفة';

  @override
  String get qt_scan_p2p_hint =>
      'تم اكتشاف رمز اقتران Wi-Fi المباشر: تم التبديل إلى صفحة Wi-Fi المباشر، يرجى المسح مرة أخرى';

  @override
  String get qt_lan_manual_connect => 'اتصال يدوي';

  @override
  String get qt_lan_manual_hint =>
      'أدخل IP الجهاز، مع المنفذ اختياريًا (8989 افتراضيًا)';

  @override
  String get qt_lan_favorites => 'المفضلة';

  @override
  String get qt_lan_scanning_hint =>
      'تظهر الأجهزة في شبكة Wi-Fi نفسها تلقائيًا؛ للشبكات الأخرى امسح رمز QR أو أدخل IP للاتصال';

  @override
  String get qt_auto_save => 'حفظ تلقائي';

  @override
  String get qt_auto_save_desc => 'استلام الملفات دون تأكيد يدوي';

  @override
  String get qt_lan_favorite_hint => 'اضغط مطولاً لإزالة من المفضلة';

  @override
  String get qt_lan_connect_failed =>
      'فشل الاتصال. تحقق من IP وإمكانية الوصول للشبكة';

  @override
  String get qt_pair_code_title => 'رمز الاقتران الخاص بي';

  @override
  String get qt_pair_code_input_hint => 'أدخل رمز الاقتران المكون من 6 أرقام';

  @override
  String get qt_pair_code_connect => 'اقتران واتصال';

  @override
  String get qt_pair_code_not_found =>
      'لم يتم العثور على جهاز مطابق. تأكد من أن الطرف الآخر في علامة تبويب الشبكة المحلية وأنكما على نفس الشبكة';

  @override
  String get qt_pair_code_expires_hint =>
      'صالح لمدة 5 دقائق، ويتم تحديثه تلقائيًا عند انتهاء الصلاحية';

  @override
  String get audioSourceTitle => 'مصادر الصوت';

  @override
  String get audioSourceSubtitle => 'استيراد مصادر JS للبحث والتشغيل والتنزيل';

  @override
  String get audioSourceTabSources => 'المصادر';

  @override
  String get audioSourceTabSearch => 'البحث عن الأغاني عبر الإنترنت';

  @override
  String get audioSourceImportFile => 'استيراد .js';

  @override
  String get audioSourceImportPaste => 'لصق السكربت';

  @override
  String get audioSourceLoadExample => 'تحميل المثال';

  @override
  String get audioSourceGuide => 'دليل السكربت';

  @override
  String get audioSourceGuideBody =>
      'استيراد سكربتات JS وفق نموذج أحداث المصادر المخصصة في LX Music: الاسم عبر @name، المصادر عبر lx.send(EVENT_NAMES.inited, sources)، ومعالجة search / musicUrl / lyric / pic عبر lx.on(EVENT_NAMES.request, ...) والطلبات عبر lx.request. لا يتضمن ZenFile أي كتالوج عبر الإنترنت — تقع مسؤولية قانونية ودقة المصادر على عاتقك.';

  @override
  String get audioSourceNoScripts =>
      'لا توجد سكربتات بعد. استورد ملف .js أو حمّل المثال';

  @override
  String get audioSourceSelectSource => 'اختر مصدرًا';

  @override
  String get audioSourceSearchHint => 'أدخل كلمات البحث';

  @override
  String get audioSourceSearchButton => 'بحث';

  @override
  String get audioSourceNoResults => 'لا توجد نتائج';

  @override
  String get audioSourceDownload => 'تنزيل';

  @override
  String get audioSourceDownloading => 'جارٍ التنزيل';

  @override
  String get audioSourceDownloadDone => 'تم الحفظ في';

  @override
  String get audioSourcePasteTitle => 'لصق سكربت المصدر';

  @override
  String get audioSourcePasteHint => 'الصق نص سكربت JS الكامل';

  @override
  String get audioSourceImportUrl => 'استيراد من رابط';

  @override
  String get audioSourceImportUrlTitle => 'استيراد مصدر من رابط';

  @override
  String get audioSourceImportUrlHint => 'أدخل رابط http(s) لسكربت المصدر';

  @override
  String get audioSourceNeedSource => 'الإبقاء على مصدر واحد على الأقل محدداً';

  @override
  String get audioSourceNoSearchSupport =>
      'المصادر المحددة لا تدعم البحث (رابط التشغيل فقط). حدد مصادر تدعم البحث.';

  @override
  String get audioSourceChipSearchTip => 'يدعم البحث ورابط التشغيل';

  @override
  String get audioSourceChipUrlOnlyTip => 'رابط التشغيل فقط';

  @override
  String get audioSourcePreview => 'استماع عبر الإنترنت';

  @override
  String get audioSourceDownloadDir => 'مكان حفظ التنزيلات';

  @override
  String get audioSourceDownloadDirPick => 'اختيار مجلد التنزيل';

  @override
  String get audioSourceDownloadDirReset => 'استعادة الافتراضي';

  @override
  String get audioSourceSearchEmpty =>
      'لم تتم إضافة أي إضافة مصادر صوتية بعد. أضف المصادر أولاً من صفحة الإضافة.';

  @override
  String get audioSourceGoAdd => 'إضافة مصدر';

  @override
  String get sevenz_size_warning =>
      'يتطلب إنشاء أرشيفات 7z تخزين البيانات المضغوطة في الذاكرة واستهلاكًا عاليًا للرام، وهو محسّن للملفات الأقل من 600 ميجابايت. استخدم ZIP أو TAR للملفات الأكبر.';

  @override
  String get ui_queue_local => 'موسيقى محلية';

  @override
  String get ui_queue_online => 'معاينة عبر الإنترنت';

  @override
  String get ui_queue_new => 'قائمة جديدة';

  @override
  String get ui_queue_delete => 'حذف القائمة';

  @override
  String get ui_queue_rename => 'إعادة تسمية القائمة';

  @override
  String get ui_queue_empty => 'القائمة فارغة';

  @override
  String get ui_queue_name_hint => 'اسم القائمة';

  @override
  String ui_queue_delete_confirm(Object name) {
    return 'حذف القائمة «$name»؟';
  }

  @override
  String get ui_queue_import_songs =>
      'استيراد الأغاني من قوائم الانتظار الحالية';

  @override
  String get ui_queue_add_to => 'إضافة إلى القائمة';

  @override
  String get ui_queue_added => 'تمت الإضافة إلى القائمة';

  @override
  String ui_queue_selected_count(Object count) {
    return 'تم تحديد $count';
  }

  @override
  String get ui_file_name_lines => 'عدد أسطر اسم الملف';

  @override
  String get ui_file_name_lines_1 => 'سطر واحد (مضغوط)';

  @override
  String get ui_file_name_lines_3 => '3 أسطر';

  @override
  String get ui_file_name_lines_auto => 'كامل تلقائيًا (حتى 8 أسطر)';

  @override
  String get dup_settings_title => 'إعدادات الفحص';

  @override
  String get dup_scope => 'نطاق الفحص';

  @override
  String get dup_scope_all => 'كامل التخزين الداخلي';

  @override
  String dup_scope_custom(Object count) {
    return 'مجلدات مخصصة ($count)';
  }

  @override
  String get dup_scope_pick => 'اختيار مجلدات الفحص';

  @override
  String get dup_min_size => 'الحد الأدنى لحجم الملف';

  @override
  String get dup_ext_filter => 'تصفية حسب النوع';

  @override
  String get dup_ext_hint => 'مثل .mp4,.mkv,.jpg (اتركه فارغًا للكل)';

  @override
  String get dup_exclude_keywords => 'استبعاد كلمات في المسار';

  @override
  String get dup_exclude_hint => 'مثل Android,DCIM/.thumb (مفصولة بفواصل)';

  @override
  String get dup_match_mode => 'طريقة المقارنة';

  @override
  String get dup_match_strict => 'تطابق المحتوى تمامًا (SHA-256)';

  @override
  String get dup_match_quick => 'نفس الاسم والحجم (سريع)';

  @override
  String get dup_keep_strategy => 'الاحتفاظ افتراضيًا';

  @override
  String get dup_keep_newest => 'الأحدث';

  @override
  String get dup_keep_oldest => 'الأقدم';

  @override
  String get dup_keep_manual => 'تحديد يدوي فقط';

  @override
  String get dup_settings_saved => 'تم حفظ الإعدادات، جارٍ إعادة الفحص';

  @override
  String get analyzer_title => 'محلل الملفات';

  @override
  String get analyzer_desc =>
      'فحص وتنظيف الملفات الكبيرة والمكررة والفارغة والحزم الزائدة';

  @override
  String get analyzer_open_button => 'بدء التحليل';

  @override
  String get analyzer_start_scan => 'ابدأ الفحص';

  @override
  String get analyzer_scope => 'مجلدات الفحص';

  @override
  String get analyzer_scope_all => 'كامل التخزين الداخلي';

  @override
  String analyzer_scope_custom(Object count) {
    return 'مجلدات مخصصة ($count)';
  }

  @override
  String get analyzer_scope_pick => 'اختيار المجلدات';

  @override
  String get analyzer_scanning => 'جارٍ تحليل الملفات…';

  @override
  String get analyzer_empty => 'لا توجد ملفات في هذا القسم';

  @override
  String analyzer_found(Object count, Object size) {
    return '$count عنصر، بإجمالي $size';
  }

  @override
  String get analyzer_deselect_all => 'إلغاء تحديد الكل';

  @override
  String get analyzer_delete => 'تنظيف المحدد';

  @override
  String analyzer_delete_confirm(Object count, Object size) {
    return 'حذف $count ملفات وتحرير $size؟ يمكن التراجع إذا كانت سلة المحذوفات مفعّلة.';
  }

  @override
  String analyzer_done(Object count, Object size) {
    return 'تم تنظيف $count عنصر وتحرير $size';
  }

  @override
  String get analyzer_sort_size_desc => 'الحجم: الأكبر أولًا';

  @override
  String get analyzer_sort_size_asc => 'الحجم: الأصغر أولًا';

  @override
  String get analyzer_sort_name => 'الاسم';

  @override
  String get analyzer_sort_date => 'تاريخ التعديل';

  @override
  String get analyzer_dim_large => 'ملفات كبيرة';

  @override
  String get analyzer_dim_large_threshold => 'حد الحجم الكبير';

  @override
  String get analyzer_dim_duplicate => 'ملفات مكررة';

  @override
  String get analyzer_dim_empty_file => 'ملفات فارغة';

  @override
  String get analyzer_dim_empty_folder => 'مجلدات فارغة';

  @override
  String get analyzer_dim_apk => 'ملفات التثبيت';

  @override
  String get analyzer_dim_archive => 'ملفات مضغوطة';

  @override
  String get analyzer_dim_temp => 'ملفات مؤقتة';

  @override
  String get analyzer_dim_similar_image => 'صور متشابهة';

  @override
  String get analyzer_dim_similar_video => 'فيديوهات متشابهة';

  @override
  String analyzer_similar_group(Object count) {
    return 'مجموعة متشابهة ($count)';
  }

  @override
  String get analyzer_similar_hint => 'التشابه لا يعني التطابق، راجع قبل الحذف';

  @override
  String get analyzer_rescan => 'إعادة التحليل';

  @override
  String analyzer_scanned_files(Object count) {
    return 'تم فحص $count ملف';
  }

  @override
  String analyzer_delete_folder_confirm(Object count) {
    return 'حذف $count مجلدات فارغة؟';
  }
}
