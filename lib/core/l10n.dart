/// Arabic -> English translation for every Arabic UI string in `lib/`.
///
/// Usage: append `.tr` to an Arabic string, e.g. `'الإعدادات'.tr`.
/// When [appIsEnglish] is false (the default) `.tr` returns the string
/// unchanged; when true it returns the English translation from the table
/// below. Strings built with interpolation at runtime (counts, names,
/// emails, role/mode/command labels, dates, ...) are handled by the regex
/// patterns in `_patterns`, so e.g. `'12 لوح'.tr` becomes `'12 panels'`
/// and `'تعيين دور «مدير» للمستخدم a@b.com؟'.tr` becomes
/// `'Set role "Admin" for user a@b.com?'`.
library;

/// Whether the app UI is currently in English. Set from AppState when the
/// locale changes; defaults to Arabic.
bool appIsEnglish = false;

extension AppL10n on String {
  /// English translation of this Arabic string when [appIsEnglish] is true,
  /// otherwise the string itself.
  String get tr => appIsEnglish ? _translate(this) : this;
}

String _translate(String value) {
  final direct = _arToEn[value];
  if (direct != null) return direct;
  for (final pattern in _patterns) {
    final match = pattern.regex.firstMatch(value);
    if (match != null) return pattern.build(match);
  }
  return value;
}

/// Translates a captured label (role / mode / command type / device name)
/// through the table, keeping unknown values (e.g. a user's own name) as-is.
String _label(String? value) => value == null ? '' : (_arToEn[value] ?? value);

/// Translates a captured command status, which may be an Arabic label or an
/// English status code coming from Firestore.
String _status(String? value) {
  if (value == null) return '';
  return _arToEn[value] ??
      const {
        'pending': 'Pending',
        'queued': 'Queued',
        'sent': 'Sent',
        'executed': 'Executed',
        'completed': 'Completed',
        'done': 'Done',
        'failed': 'Failed',
        'active': 'Active',
        'simulated': 'Simulation',
      }[value] ??
      value;
}

String _plural(String count, String singular, String plural) =>
    count == '1' ? singular : plural;

class _TrPattern {
  const _TrPattern(this.regex, this.build);
  final RegExp regex;
  final String Function(Match match) build;
}

/// Runtime patterns for interpolated Arabic strings. Order matters: more
/// specific templates come before the generic fallbacks at the end.
/// Captured groups carry the interpolated values (numbers, names, emails,
/// role/mode/command labels, dates and times) into the English sentence.
final List<_TrPattern> _patterns = [
  // '${email}: دور=${role.label}، نشط=${isActive}'
  _TrPattern(
    RegExp(r'^(\S+@\S+?): دور=(.+?)، نشط=(true|false)$'),
    (m) => '${m[1]}: role=${_label(m[2])}, active=${m[3]}',
  ),
  // 'تعيين دور «${role.label}» للمستخدم ${email}؟'
  _TrPattern(
    RegExp(r'^تعيين دور «(.+?)» للمستخدم (\S+@\S+?)؟$'),
    (m) => 'Set role "${_label(m[1])}" for user ${m[2]}?',
  ),
  // '${v ? 'تفعيل' : 'تعطيل'} حساب ${email}؟'
  _TrPattern(
    RegExp(r'^(تفعيل|تعطيل) حساب (\S+@\S+?)؟$'),
    (m) => '${m[1] == 'تفعيل' ? 'Activate' : 'Deactivate'} account ${m[2]}?',
  ),
  // 'بريدك الإلكتروني غير مؤكد بعد. افتح رابط التأكيد المرسل إلى ${email} ثم سجل الدخول.'
  _TrPattern(
    RegExp(
        r'^بريدك الإلكتروني غير مؤكد بعد\. افتح رابط التأكيد المرسل إلى (\S+@\S+?) ثم سجل الدخول\.$'),
    (m) =>
        'Your email is not verified yet. Open the verification link sent to ${m[1]}, then sign in.',
  ),
  // 'إذا كان ${email} مسجلاً لدينا، ستصلك رسالة فيها رابط تعيين كلمة مرور جديدة. ...'
  _TrPattern(
    RegExp(
        r'^إذا كان (\S+@\S+?) مسجلاً لدينا، ستصلك رسالة فيها رابط تعيين كلمة مرور جديدة\. تحقق من مجلد الرسائل غير المرغوبة أيضاً\.$'),
    (m) =>
        'If ${m[1]} is registered with us, you will receive a message with a link to set a new password. Check your spam folder too.',
  ),
  // '${capacity} kWp • ${panelCount} لوح • ${mode.label}'
  _TrPattern(
    RegExp(r'^([0-9][0-9,]*(?:\.[0-9]+)?) kWp • ([0-9][0-9,]*) لوح • (.+)$'),
    (m) =>
        '${m[1]} kWp • ${m[2]} ${_plural(m[2]!, 'panel', 'panels')} • ${_label(m[3])}',
  ),
  // '${count} منظومة تتبع شمسي مرتبطة بحسابك.'
  _TrPattern(
    RegExp(r'^([0-9][0-9,]*) منظومة تتبع شمسي مرتبطة بحسابك\.$'),
    (m) =>
        '${m[1]} solar tracking ${_plural(m[1]!, 'system', 'systems')} linked to your account.',
  ),
  // '${count} منظومة'
  _TrPattern(
    RegExp(r'^([0-9][0-9,]*) منظومة$'),
    (m) => '${m[1]} ${_plural(m[1]!, 'system', 'systems')}',
  ),
  // '${panelCount} لوح'
  _TrPattern(
    RegExp(r'^([0-9][0-9,]*) لوح$'),
    (m) => '${m[1]} ${_plural(m[1]!, 'panel', 'panels')}',
  ),
  // '${count} مؤكد'
  _TrPattern(
    RegExp(r'^([0-9][0-9,]*) مؤكد$'),
    (m) => '${m[1]} verified',
  ),
  // '${count} متصل'
  _TrPattern(
    RegExp(r'^([0-9][0-9,]*) متصل$'),
    (m) => '${m[1]} connected',
  ),
  // 'إعادة الإرسال بعد ${cooldown} ثانية'
  _TrPattern(
    RegExp(r'^إعادة الإرسال بعد ([0-9]+) ثانية$'),
    (m) => 'Resend in ${m[1]} ${_plural(m[1]!, 'second', 'seconds')}',
  ),
  // 'آخر تحديث ${time}'
  _TrPattern(
    RegExp(r'^آخر تحديث ([0-9]{2}:[0-9]{2}:[0-9]{2})$'),
    (m) => 'Last updated ${m[1]}',
  ),
  // 'تنفيذ «${type.label}»؟'
  _TrPattern(
    RegExp(r'^تنفيذ «(.+?)»؟$'),
    (m) => 'Execute "${_label(m[1])}"?',
  ),
  // 'تم تنفيذ «${type.label}» في وضع المحاكاة'
  _TrPattern(
    RegExp(r'^تم تنفيذ «(.+?)» في وضع المحاكاة$'),
    (m) => '"${_label(m[1])}" executed in simulation mode',
  ),
  // 'تم إرسال «${type.label}» إلى الجهاز'
  _TrPattern(
    RegExp(r'^تم إرسال «(.+?)» إلى الجهاز$'),
    (m) => '"${_label(m[1])}" sent to the device',
  ),
  // 'الوضع الحالي: ${mode.label}${demo ? ' • أوامر محاكاة منفصلة عن الجهاز الحقيقي' : ''}'
  _TrPattern(
    RegExp(r'^الوضع الحالي: (.+?)( • أوامر محاكاة منفصلة عن الجهاز الحقيقي)?$'),
    (m) =>
        'Current mode: ${_label(m[1])}${m[2] == null ? '' : ' • Simulation commands are separate from the real device'}',
  ),
  // '${time} • ${status}${simulated ? ' • محاكاة' : ''}'
  _TrPattern(
    RegExp(r'^([0-9]{2}:[0-9]{2}:[0-9]{2}) • (.+?)( • محاكاة)?$'),
    (m) => '${m[1]} • ${_status(m[2])}${m[3] == null ? '' : ' • Simulation'}',
  ),
  // '${actorEmail} • ${date}${simulated ? ' • محاكاة' : ''}'
  _TrPattern(
    RegExp(
        r'^(.*?) • ([0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2})( • محاكاة)?$'),
    (m) =>
        '${m[1]!.isEmpty ? '' : '${m[1]} • '}${m[2]}${m[3] == null ? '' : ' • Simulation'}',
  ),
  // 'مرحباً، ${firstName}'
  _TrPattern(
    RegExp(r'^مرحباً،\s*(.*)$'),
    (m) => m[1]!.isEmpty ? 'Hello' : 'Hello, ${m[1]}',
  ),
  // 'المالك: ${ownerId}'
  _TrPattern(
    RegExp(r'^المالك: (.+)$'),
    (m) => 'Owner: ${m[1]}',
  ),
  // 'الموقع: ${lat}, ${lng}'
  _TrPattern(
    RegExp(r'^الموقع: (-?[0-9]+(?:\.[0-9]+)?), (-?[0-9]+(?:\.[0-9]+)?)$'),
    (m) => 'Location: ${m[1]}, ${m[2]}',
  ),
  // 'سيتم حذف ${deviceName} نهائياً. متابعة؟'
  _TrPattern(
    RegExp(r'^سيتم حذف (.+?) نهائياً\. متابعة؟$'),
    (m) => '${_label(m[1])} will be permanently deleted. Continue?',
  ),
  // 'حدث خطأ غير متوقع (${code}). حاول مرة أخرى.'
  _TrPattern(
    RegExp(r'^حدث خطأ غير متوقع \(([^)]*)\)\. حاول مرة أخرى\.$'),
    (m) => 'An unexpected error occurred (${m[1]}). Try again.',
  ),
  // Generic fallbacks for any other string carrying a simulation suffix.
  _TrPattern(
    RegExp(r'^(.+?) • أوامر محاكاة منفصلة عن الجهاز الحقيقي$'),
    (m) =>
        '${_translate(m[1]!)} • Simulation commands are separate from the real device',
  ),
  _TrPattern(
    RegExp(r'^(.+?) • محاكاة$'),
    (m) => '${_translate(m[1]!)} • Simulation',
  ),
];

/// Arabic -> English table for every static Arabic string in `lib/`
/// (including label values such as roles, modes and command types, and
/// fragments nested inside interpolated strings).
const Map<String, String> _arToEn = {
  ' • أوامر محاكاة منفصلة عن الجهاز الحقيقي':
      ' • Simulation commands are separate from the real device',
  ' • محاكاة': ' • Simulation',
  '+3° ميل': '+3° tilt',
  '+5° دوران': '+5° rotation',
  '286 ساعة': '286 hours',
  '4 مرات': '4 times',
  '8 أحرف على الأقل': 'At least 8 characters',
  'Firebase غير مربوط في هذه النسخة':
      'Firebase is not connected in this version',
  'kWh / يوم': 'kWh / day',
  '، ': ', ',
  '؟': '?',
  'آخر تحديث': 'Last updated',
  'آخر ظهور': 'Last seen',
  'أجهزتي': 'My devices',
  'أحدث الأحداث والتحذيرات من أجهزتك.':
      'The latest events and alerts from your devices.',
  'أحدث النشاط': 'Latest activity',
  'أداء الإنتاج': 'Production performance',
  'أدخل اسم المنظومة': 'Enter the system name',
  'أدخل الاسم الكامل': 'Enter your full name',
  'أدخل الرقم التسلسلي': 'Enter the serial number',
  'أدخل بريداً إلكترونياً صحيحاً': 'Enter a valid email address',
  'أدخل بريدك المسجل وسنرسل لك رابطاً آمناً لتعيين كلمة مرور جديدة.':
      'Enter your registered email and we will send you a secure link to set a new password.',
  'أدخل بيانات صندوق التحكم والألواح كما هي على الملصق.':
      'Enter the control box and panel details exactly as shown on the label.',
  'أرسلنا رابط تأكيد إلى بريدك. الدخول ممنوع قبل التأكيد حمايةً لحسابك ومنظومتك.':
      'We sent a verification link to your email. Sign-in is blocked until you verify, to protect your account and system.',
  'أضف أول منظومة تتبع شمسي لبدء المراقبة والتحكم.':
      'Add your first solar tracking system to start monitoring and control.',
  'أضف منظومتك الأولى من تبويب الأجهزة لبدء المراقبة والتحكم.':
      'Add your first system from the Devices tab to start monitoring and control.',
  'أعلى إنتاج يومي': 'Highest daily production',
  'أكّد بريدك الإلكتروني': 'Verify your email',
  'أمس': 'Yesterday',
  'أنت داخل جلسة تجريبية؛ كل ما هنا عيّنة موسومة لعرض اللوحة، ولا يمثل مستخدمين أو أجهزة حقيقية.':
      'You are in a demo session; everything here is clearly labeled sample data for showcasing the dashboard and does not represent real users or devices.',
  'أو': 'or',
  'أوضاع التشغيل': 'Operating modes',
  'أوضاع حماية الرياح والتنظيف والليل، مع سجل أوامر وتنبيهات فورية.':
      'Wind-protection, cleaning, and night modes, with a command log and instant alerts.',
  'إدارة المستخدمين': 'User management',
  'إرسال رابط الاستعادة': 'Send recovery link',
  'إرسال رابط الاستعادة يحتاج ربط Firebase، وهو غير مفعّل في هذه النسخة بعد. تواصل مع إدارة ATTILA.':
      'Sending a recovery link requires Firebase to be connected, which is not enabled in this version yet. Contact ATTILA management.',
  'إرسال رابط التأكيد يحتاج ربط Firebase، وهو غير مفعّل في هذه النسخة بعد.':
      'Sending a verification link requires Firebase to be connected, which is not enabled in this version yet.',
  'إضافة منظومة': 'Add system',
  'إظهار تنبيه صيانة لمستخدمي المنصة':
      'Show a maintenance alert to platform users',
  'إعادة إرسال رابط التأكيد': 'Resend verification link',
  'إعادة المحاولة': 'Retry',
  'إعدادات التطبيق': 'App settings',
  'إلغاء': 'Cancel',
  'إنتاج الأسبوع': 'This week\'s production',
  'إنتاج الشهر': 'This month\'s production',
  'إنتاج المنظومة الحالي والتراكمي': 'Current and cumulative system production',
  'إنتاج اليوم': 'Today\'s production',
  'إنتاج اليوم مقابل أمس': 'Today\'s production vs. yesterday',
  'إنشاء الحساب وإرسال رابط التأكيد':
      'Create account and send verification link',
  'إنشاء حساب جديد': 'Create a new account',
  'إيقاف التتبع التلقائي': 'Stop automatic tracking',
  'إيقاف الحركة': 'Stop movement',
  'ابدأ الآن': 'Start now',
  'اتصال MQTT': 'MQTT connection',
  'اتصال مباشر بصندوق تحكم ATTILA على الشبكة المحلية':
      'Direct connection to the ATTILA control box on the local network',
  'اختبار الاتصال المحلي': 'Test local connection',
  'ارتفاع الشمس': 'Sun elevation',
  'استخدام حساب آخر': 'Use another account',
  'استعادة كلمة المرور': 'Password recovery',
  'استكشاف الوضع التجريبي (محاكاة)': 'Explore demo mode (simulation)',
  'استكشاف محاكاة موسومة دون حساب':
      'Explore the labeled simulation without an account',
  'اسم المنظومة': 'System name',
  'افتح الرسالة واضغط رابط التأكيد، ثم ارجع هنا واضغط «تم التأكيد». تحقق من مجلد الرسائل غير المرغوبة إن لم تجدها.':
      'Open the message and tap the verification link, then come back here and tap "Verified". Check your spam folder if you cannot find it.',
  'الآن': 'Now',
  'الأجهزة': 'Devices',
  'الأحد': 'Sunday',
  'الأدمن': 'Admin',
  'الأربعاء': 'Wednesday',
  'الألواح': 'Panels',
  'الأمر قيد التنفيذ بالفعل': 'A command is already being executed',
  'الأوامر': 'Commands',
  'الأوامر هنا لا تصل إلى أي جهاز حقيقي، وتُسجل بوسم «محاكاة».':
      'Commands here do not reach any real device and are logged with a "Simulation" tag.',
  'الإحصائيات': 'Statistics',
  'الإصدار': 'Version',
  'الإعدادات': 'Settings',
  'الإنجليزية': 'English',
  'الاتصال السحابي MQTT (اختياري)': 'MQTT cloud connection (optional)',
  'الاتصال المحلي Wi-Fi': 'Local Wi-Fi connection',
  'الاثنين': 'Monday',
  'الاسم الكامل': 'Full name',
  'البريد الإلكتروني': 'Email',
  'البطارية': 'Battery',
  'البيئة': 'Environment',
  'البيئة والتشغيل': 'Environment and operation',
  'البيانات المعروضة محاكاة موسومة وليست قراءات جهاز حقيقي.':
      'The data shown is a labeled simulation, not real device readings.',
  'التالي': 'Next',
  'التتبع التلقائي': 'Automatic tracking',
  'التحكم': 'Control',
  'التحكم اليدوي': 'Manual control',
  'التحكم بالأوامر': 'Command control',
  'التنبيهات': 'Alerts',
  'الثلاثاء': 'Tuesday',
  'الجمعة': 'Friday',
  'الجهاز': 'Device',
  'الجهاز غير موجود': 'Device not found',
  'الجهد': 'Voltage',
  'الحالة': 'Status',
  'الحساب': 'Account',
  'الحساب موقوف. تواصل مع إدارة ATTILA.':
      'This account is suspended. Contact ATTILA management.',
  'الخرطوم': 'Khartoum',
  'الخميس': 'Thursday',
  'الدور': 'Role',
  'الدوران': 'Rotation',
  'الرئيسية': 'Home',
  'الرقم التسلسلي': 'Serial number',
  'الزوايا والقدرة': 'Angles and power',
  'السبت': 'Saturday',
  'السماح بوضع Demo': 'Allow Demo mode',
  'الطاقة': 'Energy',
  'الطاقة اليومية بالكيلوواط ساعة (محاكاة)': 'Daily energy in kWh (simulation)',
  'العربية': 'Arabic',
  'القدرة': 'Power',
  'القدرة الحالية': 'Current power',
  'القدرة الكلية': 'Total capacity',
  'القدرة بالكيلوواط على مدار اليوم (محاكاة)':
      'Power in kW throughout the day (simulation)',
  'القدرة والبطارية والرياح وزوايا الألواح، كلها في لوحة واحدة واضحة.':
      'Power, battery, wind, and panel angles — all in one clear dashboard.',
  'اللغة': 'Language',
  'المدينة': 'City',
  'المراقبة': 'Monitoring',
  'المراقبة الحية': 'Live monitoring',
  'المستخدم': 'User',
  'المستخدمون': 'Users',
  'المستخدمون حسب الدور': 'Users by role',
  'المظهر': 'Appearance',
  'المظهر والوضع': 'Appearance and mode',
  'المظهر، وضع المحاكاة، وروابط الاتصال بالجهاز.':
      'Appearance, simulation mode, and device connection links.',
  'الملف الشخصي': 'Profile',
  'المنظومات': 'Systems',
  'المنظومة النشطة': 'Active system',
  'الموقع': 'Location',
  'الميل': 'Tilt',
  'النظام': 'System',
  'الهاتف': 'Phone',
  'الوضع': 'Mode',
  'الوضع الحالي': 'Current mode',
  'الوضع الداكن': 'Dark mode',
  'الوضع الليلي': 'Night mode',
  'اليوم': 'Today',
  'بانتظار التأكيد': 'Awaiting verification',
  'بانتظار القراءات…': 'Waiting for readings…',
  'بحث بالاسم أو البريد أو الهاتف': 'Search by name, email, or phone',
  'بدون اسم': 'No name',
  'بريد مؤكد': 'Verified email',
  'بيانات الدخول غير صحيحة': 'Incorrect sign-in details',
  'بيانات الدخول غير صحيحة. تحقق من البريد وكلمة المرور.':
      'Incorrect sign-in details. Check your email and password.',
  'بيانات تجريبية موسومة عند غياب جهاز حقيقي':
      'Labeled demo data when no real device is available',
  'بيانات حسابك ودورك في المنصة.':
      'Your account details and role on the platform.',
  'بيانات حقيقية': 'Real data',
  'بيانات محاكاة': 'Simulation data',
  'بيانات محاكاة لعرض لوحة الأدمن — ليست نشاطاً حقيقياً':
      'Simulation data for showcasing the admin dashboard — not real activity',
  'تأكيد': 'Confirm',
  'تأكيد الأمر': 'Confirm command',
  'تأكيد البريد': 'Email verification',
  'تأكيد البريد واستعادة كلمة المرور يعملان فور ربط Firebase. يمكنك استكشاف الوضع التجريبي (محاكاة موسومة) من شاشة الدخول.':
      'Email verification and password recovery will work as soon as Firebase is connected. You can explore demo mode (labeled simulation) from the sign-in screen.',
  'تأكيد البريد يحتاج ربط Firebase، وهو غير مفعّل في هذه النسخة بعد.':
      'Email verification requires Firebase to be connected, which is not enabled in this version yet.',
  'تأكيد كلمة المرور': 'Confirm password',
  'تتبع الشمس تلقائياً': 'Track the sun automatically',
  'تتبع تلقائي': 'Automatic tracking',
  'تتبع تلقائي من الشروق للغروب': 'Automatic tracking from sunrise to sunset',
  'تتبع ذكي، مراقبة لحظية، وحماية تلقائية لمنظومتك الشمسية من أي مكان.':
      'Smart tracking, real-time monitoring, and automatic protection for your solar system from anywhere.',
  'تتبع شمسي ذكي': 'Smart solar tracking',
  'تحديث': 'Refresh',
  'تحديث إعدادات المنصة': 'Update platform settings',
  'تحديد الموقع الجغرافي': 'Detect location',
  'تحذير': 'Warning',
  'تحريك شمالاً': 'Move left',
  'تحريك يميناً': 'Move right',
  'تحكم يدوي': 'Manual control',
  'تحليل إنتاج الطاقة عبر اليوم والأسبوع والشهر.':
      'Analyze energy production across the day, week, and month.',
  'تخطي': 'Skip',
  'تذكرت كلمة المرور؟ سجل الدخول': 'Remember your password? Sign in',
  'تسجيل الخروج': 'Sign out',
  'تسجيل الدخول': 'Sign in',
  'تشغيل التتبع التلقائي': 'Start automatic tracking',
  'تعديل': 'Edit',
  'تعديل المنظومة': 'Edit system',
  'تعذر اتصال MQTT — تحقق من الخادم والشهادات':
      'MQTT connection failed — check the server and certificates',
  'تعذر الاتصال بالجهاز المحلي': 'Could not connect to the local device',
  'تعذر الاتصال بالشبكة. تحقق من الإنترنت وحاول مجدداً.':
      'Could not connect to the network. Check your internet connection and try again.',
  'تعذر تحديث المستخدم. تحقق من الصلاحيات والاتصال.':
      'Could not update the user. Check permissions and your connection.',
  'تعذر تحديد الموقع. فعّل إذن الموقع.':
      'Could not determine your location. Enable location permission.',
  'خدمة الموقع مغلقة في الجهاز. فعّل GPS ثم حاول مجدداً، أو أدخل المدينة والإحداثيات يدوياً.':
      'Location services are off on this device. Turn on GPS and try again, or enter the city and coordinates manually.',
  'تم رفض إذن الموقع. اضغط الزر مجدداً واختر «السماح»، أو أدخل الموقع يدوياً.':
      'Location permission was denied. Tap the button again and choose Allow, or enter the location manually.',
  'إذن الموقع محظور لهذا الموقع في المتصفح. افتح إعدادات الموقع بجانب شريط العنوان وفعّل «الموقع»، ثم حدّث الصفحة، أو أدخل الموقع يدوياً.':
      'Location is blocked for this site in your browser. Open site settings beside the address bar, allow Location, refresh the page, or enter the location manually.',
  'انتهت مهلة تحديد الموقع. قرّب من نافذة أو فعّل GPS وحاول مجدداً، أو أدخل الموقع يدوياً.':
      'Location timed out. Move near a window or turn on GPS and try again, or enter the location manually.',
  'تعذر تحديد الموقع الآن. تحقق من إذن الموقع والاتصال، أو أدخل المدينة والإحداثيات يدوياً.':
      'Could not determine your location now. Check location permission and connection, or enter the city and coordinates manually.',
  'أو أدخل الإحداثيات يدوياً': 'Or enter coordinates manually',
  'خط العرض': 'Latitude',
  'خط الطول': 'Longitude',
  'قيمة بين -90 و90': 'Value between -90 and 90',
  'قيمة بين -180 و180': 'Value between -180 and 180',
  'جارٍ تحديد الموقع…': 'Detecting location…',
  'تم تحديد الموقع بنجاح': 'Location detected successfully',
  'تعذر تحميل بيانات المنصة. تحقق من الاتصال وصلاحيات الأدمن.':
      'Could not load platform data. Check your connection and admin permissions.',
  'تعذر حفظ الإعدادات.': 'Could not save settings.',
  'تعطيل': 'Deactivate',
  'تعطيل الحساب': 'Deactivate account',
  'تعيين كمنظومة نشطة': 'Set as active system',
  'تغيير الأدوار والتفعيل والتعطيل يتم عبر Firestore ويخضع لقواعد الأمان email_verified وrole=admin. حذف حسابات Firebase Auth نهائياً يحتاج Admin SDK من الخادم.':
      'Role changes, activation, and deactivation are done through Firestore and are subject to the email_verified and role=admin security rules. Permanently deleting Firebase Auth accounts requires the Admin SDK on the server.',
  'تغيير الدور': 'Change role',
  'تغيير دور مستخدم': 'Change a user\'s role',
  'تفاصيل الجهاز': 'Device details',
  'تفعيل': 'Activate',
  'تفعيل الحساب': 'Activate account',
  'تفعيل/تعطيل مستخدم': 'Activate/deactivate a user',
  'تم': 'Done',
  'تم إرسال رابط الاستعادة': 'Recovery link sent',
  'تم اتصال MQTT': 'MQTT connected',
  'تم الاتصال بالجهاز المحلي': 'Connected to the local device',
  'تم التأكيد، أكمل الدخول': 'Verified — continue signing in',
  'تم حفظ الإعدادات': 'Settings saved',
  'تمت إعادة إرسال رابط التأكيد.': 'Verification link resent.',
  'تنبيه تجريبي: البطارية ضمن النطاق الطبيعي':
      'Demo alert: battery is within the normal range',
  'تنبيه تجريبي: سرعة رياح مرتفعة — راجع وضع الحماية':
      'Demo alert: high wind speed — check protection mode',
  'تنبيهات المنظومة': 'System alerts',
  'تنبيهات نشطة': 'Active alerts',
  'ثانية': 'second',
  'جارٍ التحميل…': 'Loading…',
  'جارٍ تحميل بيانات المنصة…': 'Loading platform data…',
  'جلسة محاكاة': 'Simulation session',
  'حالة الحساب': 'Account status',
  'حالة الخدمات': 'Service status',
  'حالة المنصة': 'Platform status',
  'حتى ربط جهاز حقيقي وسجل Firestore.':
      'until a real device and Firestore records are connected.',
  'حدث خطأ': 'An error occurred',
  'حدث خطأ غير متوقع. حاول مرة أخرى.':
      'An unexpected error occurred. Try again.',
  'حذف': 'Delete',
  'حذف الجهاز': 'Delete device',
  'حرارة صندوق التحكم': 'Control box temperature',
  'حرج': 'Critical',
  'حركة ذكية.. وطاقة مستمرة': 'Smart movement... continuous energy',
  'حساب': 'account',
  'حساب بانتظار التأكيد (محاكاة)': 'Account awaiting verification (simulation)',
  'حسابات بانتظار تأكيد البريد': 'Accounts awaiting email verification',
  'حفظ التعديلات': 'Save changes',
  'حفظ المنظومة': 'Save system',
  'حماية الرياح': 'Wind protection',
  'حماية رياح وتنظيف ووضع ليلي': 'Wind protection, cleaning, and night mode',
  'حماية وتحكم آمن': 'Protection and safe control',
  'خروج': 'Sign out',
  'خطوات صغيرة آمنة لكل ضغطة': 'Small, safe steps with every tap',
  'خفض الألواح': 'Lower the panels',
  'داكن': 'Dark',
  'دخول تجريبي': 'Demo sign-in',
  'دور': 'role',
  'رجوع لتسجيل الدخول': 'Back to sign in',
  'رسوم تجريبية (Demo)': 'Demo charts',
  'رفع الألواح': 'Raise the panels',
  'رقم الهاتف': 'Phone number',
  'زاوية الدوران': 'Rotation angle',
  'زاوية الميل': 'Tilt angle',
  'ساعات التتبع': 'Tracking hours',
  'ستظهر الرسوم هنا بعد ربط جهاز حقيقي ووصول قراءات Telemetry إلى Firestore.':
      'Charts will appear here once a real device is connected and telemetry readings reach Firestore.',
  'سجل الأوامر': 'Command log',
  'سجل الدخول لمراقبة منظومتك والتحكم بها. تأكيد البريد إلزامي قبل الدخول.':
      'Sign in to monitor and control your system. Email verification is required before signing in.',
  'سجل النشاط': 'Activity log',
  'سرعة الرياح': 'Wind speed',
  'سمت الشمس': 'Sun azimuth',
  'سنرسل رابط تأكيد إلى بريدك، ولن تتمكن من الدخول قبل تأكيده.':
      'We will send a verification link to your email, and you will not be able to sign in before verifying it.',
  'صلاحيات الأدمن': 'Admin permissions',
  'صيغة البريد الإلكتروني غير صحيحة.': 'The email format is invalid.',
  'طاقة الشمس،\nتحت سيطرتك الكاملة': 'Solar energy,\nfully under your control',
  'طبيعية': 'Normal',
  'عدد الألواح': 'Number of panels',
  'عدد صحيح (1–10000)': 'Whole number (1–10000)',
  'عربي': 'Arabic',
  'عميل': 'Customer',
  'عميل تجريبي (محاكاة)': 'Demo customer (simulation)',
  'عنوان صندوق التحكم': 'Control box address',
  'عين الشمس': 'Eye of the Sun',
  'عين الشمس – SUN TRACKING SYSTEM': 'Eye of the Sun – SUN TRACKING SYSTEM',
  'عين الشمس – SUN TRACKING SYSTEM\nATTILA – Engineering Industries & Smart Technologies':
      'Eye of the Sun – SUN TRACKING SYSTEM\nATTILA – Engineering Industries & Smart Technologies',
  'غير مؤكد': 'Unverified',
  'غير متصل': 'Disconnected',
  'غير محدد': 'Not specified',
  'غير مربوط': 'Not connected',
  'غير مربوط — وضع محلي/Demo': 'Not connected — local/Demo mode',
  'غير مصرح': 'Unauthorized',
  'غير مفعّل': 'Disabled',
  'فاتح': 'Light',
  'فاتح، داكن، أو حسب نظام الجهاز': 'Light, dark, or follow the device system',
  'فشل': 'Failed',
  'فشل إرسال الأمر — تحقق من الاتصال':
      'Failed to send the command — check the connection',
  'فني': 'Technician',
  'فني تجريبي (محاكاة)': 'Demo technician (simulation)',
  'قدرة الأجهزة الكلية': 'Total device capacity',
  'قدرة اللوح (W)': 'Panel capacity (W)',
  'قدرة المنظومة': 'System capacity',
  'قدرة صحيحة (1–2000)': 'Valid capacity (1–2000)',
  'قراءات حية وتنبيهات فورية': 'Live readings and instant alerts',
  'كل شيء يعمل بصورة طبيعية.': 'Everything is working normally.',
  'كلمة المرور': 'Password',
  'كلمة المرور 8 أحرف على الأقل': 'Password must be at least 8 characters',
  'كلمة المرور ضعيفة. استخدم 8 أحرف على الأقل مع أرقام.':
      'Weak password. Use at least 8 characters including numbers.',
  'كلمتا المرور غير متطابقتين': 'Passwords do not match',
  'لأسباب أمنية سجل الدخول من جديد ثم أعد المحاولة.':
      'For security reasons, sign in again and retry.',
  'لا أجهزة مسجلة في المنصة.': 'No devices registered on the platform.',
  'لا أوامر مسجلة.': 'No commands recorded.',
  'لا أوامر منفذة بعد في هذه الجلسة.':
      'No commands executed yet in this session.',
  'لا تنبيهات': 'No alerts',
  'لا تنبيهات في المنصة.': 'No alerts on the platform.',
  'لا توجد أجهزة': 'No devices',
  'لا توجد منظومة بعد': 'No system yet',
  'لا تُحفظ كلمات مرور MQTT داخل التطبيق.':
      'MQTT passwords are not stored in the app.',
  'لا جهاز': 'No device',
  'لا سجل إنتاج حقيقي بعد': 'No real production record yet',
  'لا مستخدمين مطابقين.': 'No matching users.',
  'لا نشاط مسجل بعد.': 'No activity recorded yet.',
  'لا يمكنك تعطيل حسابك الحالي.':
      'You cannot deactivate your own current account.',
  'لديك حساب؟ سجل الدخول': 'Already have an account? Sign in',
  'لم يتم تأكيد البريد بعد. افتح الرابط في بريدك ثم حاول مجدداً.':
      'Your email has not been verified yet. Open the link in your email and try again.',
  'لم يصلني الرابط، أعد الإرسال': 'I did not receive the link — resend it',
  'لوح': 'panel',
  'لوحة التحكم': 'Dashboard',
  'لوحة تحكم الأدمن': 'Admin dashboard',
  'ليس لديك حساب؟ أنشئ حساباً جديداً':
      'Don\'t have an account? Create a new one',
  'ليست بيانات جهاز حقيقي.': 'Not real device data.',
  'مؤكد': 'Verified',
  'متصل': 'Connected',
  'متوقف': 'Stopped',
  'محاكاة': 'Simulation',
  'محاكاة Demo': 'Demo simulation',
  'محاولات كثيرة. انتظر قليلاً ثم حاول مرة أخرى.':
      'Too many attempts. Wait a little and try again.',
  'مدير': 'Admin',
  'مدير تجريبي (محاكاة)': 'Demo admin (simulation)',
  'مرات حماية الرياح': 'Wind protection events',
  'مراقبة المنصة وإدارة المستخدمين والأجهزة':
      'Monitor the platform and manage users and devices',
  'مراقبة المنصة وإدارتها من بيانات Firestore الحقيقية.':
      'Monitor and manage the platform using real Firestore data.',
  'مراقبة لحظية': 'Real-time monitoring',
  'مراقبة محاكاة (Demo)': 'Simulation monitoring (Demo)',
  'مربوط': 'Connected',
  'مرحباً': 'Hello',
  'مرحباً بعودتك': 'Welcome back',
  'مستخدم تجريبي': 'Demo user',
  'مسح': 'Scan',
  'مسح رمز QR': 'Scan QR code',
  'معطل': 'Deactivated',
  'معلومة': 'Info',
  'مفعّل': 'Enabled',
  'ملاحظة أمان: حدود الحركة وحماية المحركات يجب أن تكون مستقلة داخل Firmware الجهاز.':
      'Safety note: motion limits and motor protection must be independent inside the device firmware.',
  'ملخص': 'Summary',
  'ممتازة': 'Excellent',
  'من 360°': 'of 360°',
  'من 60°': 'of 60°',
  'منخفضة': 'Low',
  'منطقة الأدمن فقط': 'Admin-only area',
  'منظومة': 'system',
  'منظومة تجريبية': 'Demo system',
  'منظومة جديدة': 'New system',
  'منظومتك تتبع الشمس تلقائياً من الشروق للغروب، لتعظيم إنتاج الطاقة طوال اليوم.':
      'Your system tracks the sun automatically from sunrise to sunset to maximize energy production throughout the day.',
  'موقوف': 'Suspended',
  'نسبة الأجهزة المتصلة': 'Percentage of connected devices',
  'نسبة البريد المؤكد': 'Percentage of verified emails',
  'نسبة الشحن الحالية': 'Current charge level',
  'نسيت كلمة المرور؟': 'Forgot your password?',
  'نشط': 'Active',
  'نظرة شاملة على أداء منظومتك الشمسية الآن.':
      'A complete overview of your solar system\'s performance right now.',
  'نظرة عامة': 'Overview',
  'هذا البريد مسجل بالفعل. سجل الدخول أو استعد كلمة المرور.':
      'This email is already registered. Sign in or recover your password.',
  'هذا الحساب معطل. تواصل مع إدارة ATTILA.':
      'This account is deactivated. Contact ATTILA management.',
  'هذه اللوحة متاحة لحسابات الإدارة المؤكدة البريد فقط.':
      'This dashboard is available only to admin accounts with a verified email.',
  'هذه هي المنظومة النشطة': 'This is the active system',
  'هل تريد تسجيل الخروج؟': 'Do you want to sign out?',
  'وجّه الكاميرا نحو رمز QR على صندوق التحكم':
      'Point the camera at the QR code on the control box',
  'وضع Demo / المحاكاة': 'Demo / simulation mode',
  'وضع آمن عند الرياح القوية': 'Safe position in strong winds',
  'وضع التشغيل': 'Operating mode',
  'وضع التنظيف': 'Cleaning mode',
  'وضع الصيانة': 'Maintenance mode',
  'وضع المحاكاة': 'Simulation mode',
  'وضع تجريبي Demo': 'Demo mode',
  'وضع محاكاة موسوم — البيانات ليست حقيقية.':
      'Labeled simulation mode — the data is not real.',
  'وضعية الراحة الليلية': 'Night rest position',
  'وضعية تنظيف الألواح': 'Panel cleaning position',
  '−3° ميل': '−3° tilt',
  '−5° دوران': '−5° rotation',
  'تثبيت التطبيق': 'Install app',
  'ATTILA-Sun Tracking System – عين الشمس\nنظام أتيلا الذكي لتتبع الشمس: يحرّك الألواح مع الشمس لطاقة مستمرة، مع مراقبة وتحكم لحظي.':
      "ATTILA-Sun Tracking System – Eye of the Sun\nATTILA's smart solar-tracking system: panels follow the sun for continuous energy, with live monitoring and control.",
  'ثبّت «ATTILA-Sun Tracking System» على جهازك لفتحه كتطبيق مستقل بلا متصفح.':
      'Install “ATTILA-Sun Tracking System” on your device to open it as a standalone app, no browser needed.',
  'لتثبيت «ATTILA-Sun Tracking System» على جهازك:\n\n1. افتح قائمة المتصفح (⋮).\n2. اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية».\n3. أكّد التثبيت.':
      'To install “ATTILA-Sun Tracking System” on your device:\n\n1. Open the browser menu (⋮).\n2. Choose “Install app” or “Add to Home Screen”.\n3. Confirm the installation.',
  'لتثبيت «ATTILA-Sun Tracking System» على الشاشة الرئيسية:\n\n1. اضغط زر المشاركة في متصفح سفاري.\n2. اختر «إضافة إلى الشاشة الرئيسية».\n3. اضغط «إضافة».':
      'To install “ATTILA-Sun Tracking System” on your Home Screen:\n\n1. Tap the Share button in Safari.\n2. Choose “Add to Home Screen”.\n3. Tap “Add”.',
  'نظام أتيلا الذكي لتتبع الشمس: يحرّك الألواح مع الشمس لطاقة مستمرة، مع مراقبة وتحكم لحظي.':
      "ATTILA's smart solar-tracking system: panels follow the sun for continuous energy, with live monitoring and control.",
  'ثبّت ATTILA-Sun Tracking System على جهازك':
      'Install ATTILA-Sun Tracking System on your device',
  'ATTILA-Sun Tracking System – عين الشمس':
      'ATTILA-Sun Tracking System – Eye of the Sun',
  'تثبيت': 'Install',
  'ثبّت Sun-Tracker على جهازك': 'Install Sun-Tracker on your device',
  'افتحه كتطبيق مستقل بسرعة، ويعمل دون اتصال بعد أول فتح.':
      'Open it fast as a standalone app — works offline after the first open.',
  'لاحقاً': 'Later',
  'إغلاق': 'Close',
  'تم تثبيت التطبيق على جهازك': 'The app was installed on your device',
  'حسناً': 'OK',
  'ثبّت «عين الشمس» على جهازك لفتحه كتطبيق مستقل بلا متصفح.':
      'Install “Eye of the Sun” on your device to open it as a standalone app, no browser needed.',
  'عين الشمس – SUN TRACKING': 'Eye of the Sun – SUN TRACKING',
  'على آيفون/آيباد: مشاركة ← إضافة إلى الشاشة الرئيسية':
      'On iPhone/iPad: Share → Add to Home Screen',
  'يعمل دون اتصال بعد أول فتح، ويُحدَّث تلقائياً':
      'Works offline after the first open and updates automatically',
  'لتثبيت «عين الشمس» على الشاشة الرئيسية:\n\n1. اضغط زر المشاركة في متصفح سفاري.\n2. اختر «إضافة إلى الشاشة الرئيسية».\n3. اضغط «إضافة».':
      'To install “Eye of the Sun” on your Home Screen:\n\n1. Tap the Share button in Safari.\n2. Choose “Add to Home Screen”.\n3. Tap “Add”.',
  'لتثبيت «عين الشمس» على جهازك:\n\n1. افتح قائمة المتصفح (⋮).\n2. اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية».\n3. أكّد التثبيت.':
      'To install “Eye of the Sun” on your device:\n\n1. Open the browser menu (⋮).\n2. Choose “Install app” or “Add to Home Screen”.\n3. Confirm the installation.',
};
