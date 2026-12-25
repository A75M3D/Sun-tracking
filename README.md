# عين الشمس – SUN TRACKING SYSTEM

**ATTILA – Engineering Industries & Smart Technologies**
حركة ذكية.. وطاقة مستمرة.

تطبيق Flutter احترافي لمراقبة والتحكم في منظومات تتبع شمسي: لوحة رئيسية، أجهزة، مراقبة حية، لوحة تحكم، إحصائيات، تنبيهات، إعدادات وملف شخصي — عربي RTL، وضع فاتح/داكن.

## التشغيل

```bash
flutter pub get
flutter run
```

بدون إعدادات Firebase يعمل التطبيق في **وضع محلي + Demo** (حسابات على الجهاز وبيانات محاكاة موسومة بوضوح) — لا تُعرض بيانات افتراضية على أنها حقيقية.

## ربط Firebase (Spark / مجاني)

مشروع Firebase الحالي: `sun-tracking-system-96737` (web config مُسلَّمة من المالك وتُحقن عبر `--dart-define`، انظر `lib/firebase_options.dart`).
1. أنشئ مشروعاً في Firebase Console وفعّل Authentication (Email/Password)، Cloud Firestore، Cloud Messaging، App Check.
2. شغّل `flutterfire configure` لتوليد `google-services.json` / `GoogleService-Info.plist` (لا ترفع مفاتيح Service Account).
3. انشر القواعد: `firebase deploy --only firestore:rules,firestore:indexes`
4. الأدوار (`customer` / `technician` / `admin`) محمية في `firestore.rules` — لا يمكن للمستخدم ترقية نفسه.

## الاتصال بالجهاز

- **محلي Wi-Fi:** `LocalDeviceService` (GET `/status`، POST `/command`) — عدّل المسارات حسب بروتوكول Firmware الفعلي.
- **سحابي MQTT/TLS:** `MqttService` اختياري، بدون أسرار داخل التطبيق.
- بدون رابط حقيقي موثق تبقى الأوامر في **Simulation Mode**. حدود الحركة وحماية المحركات مسؤولية Firmware.

## الاختبار والبناء

```bash
flutter analyze
flutter test
flutter build apk --debug
```

## البنية

Clean Architecture: `lib/core` (theme/state/widgets)، `lib/data/models`، `lib/services` (Auth/Firestore/FCM/Location/Local/MQTT/Telemetry/Command)، `lib/features` (auth/dashboard/devices/monitoring/control/statistics/alerts/settings/profile).
