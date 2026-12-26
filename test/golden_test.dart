import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sun_tracking_mobile/core/app_state.dart';
import 'package:sun_tracking_mobile/core/l10n.dart';
import 'package:sun_tracking_mobile/core/theme/app_theme.dart';
import 'package:sun_tracking_mobile/core/widgets/responsive.dart';
import 'package:sun_tracking_mobile/features/admin/admin_screen.dart';
import 'package:sun_tracking_mobile/features/auth/auth_screens.dart';
import 'package:sun_tracking_mobile/features/control/control_screen.dart';
import 'package:sun_tracking_mobile/features/devices/devices_screen.dart';
import 'package:sun_tracking_mobile/features/settings/settings_screen.dart';
import 'package:sun_tracking_mobile/features/statistics/statistics_screen.dart';
import 'package:sun_tracking_mobile/data/models/models.dart';
import 'package:sun_tracking_mobile/main.dart';
import 'package:sun_tracking_mobile/services/services.dart';

Future<void> _loadFont(String family, String path) async {
  final file = File(path);
  if (!file.existsSync()) return;
  final bytes = await file.readAsBytes();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

Future<void> _loadFonts() async {
  // Register all Cairo weights under one family, like production.
  final loader = FontLoader('Cairo');
  for (final w in [400, 600, 700, 800]) {
    final bytes = await File('test/fonts/Cairo-$w.ttf').readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
      '${Platform.environment['HOME']}/tools/flutter';
  await _loadFont('MaterialIcons',
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
}

Future<AppState> _demoState() async {
  SharedPreferences.setMockInitialValues({});
  final state = AppState();
  await state.load();
  state.onboarded = true;
  await state.enterDemo();
  // Test fixture only: a verified Firestore admin profile, so the real
  // admin console renders. Production has no simulation path.
  FirebaseBootstrap.available = true;
  state.demoSession = false;
  state.user = const AppUser(
      uid: 'admin-1',
      fullName: 'مدير المنصة',
      email: AppState.adminEmail,
      role: UserRole.admin,
      emailVerified: true);
  state.adminLoaded = true;
  state.adminUsers = [state.user!];
  state.adminSettings = {'maintenanceMode': false, 'demoMode': true};
  // Freeze time-dependent data so goldens are deterministic.
  final fixed = DateTime(2026, 12, 26, 10, 30);
  state.devices = [
    for (final d in state.devices) d.copyWith(lastSeen: fixed)
  ];
  state.adminDevices = state.devices;
  state.telemetry = Telemetry(
    deviceId: 'demo-1',
    timestamp: fixed,
    simulated: true,
    rotationAngle: 145,
    tiltAngle: 32,
    solarAzimuth: 160,
    solarElevation: 52,
    currentPowerW: 3850,
    dailyEnergyKwh: 14.2,
    monthlyEnergyKwh: 412.6,
    batteryVoltage: 51.8,
    batteryPercentage: 82,
    windSpeed: 3.4,
    controllerTemperature: 38,
  );
  final fixedAlerts = [
    for (final a in state.alerts)
      SolarAlert(
          alertId: a.alertId,
          deviceId: a.deviceId,
          type: a.type,
          severity: a.severity,
          description: a.description,
          createdAt: fixed,
          status: a.status),
  ];
  state.alerts
    ..clear()
    ..addAll(fixedAlerts);
  state.adminAlerts = fixedAlerts;
  state.adminActivity = [
    for (final e in state.adminActivity)
      ActivityEntry(
          id: e.id,
          actorEmail: e.actorEmail,
          action: e.action,
          details: e.details,
          createdAt: fixed,
          simulated: e.simulated),
  ];
  return state;
}

Widget _app(AppState state, Widget home,
        {Brightness brightness = Brightness.light, String locale = 'ar'}) =>
    ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(brightness),
        locale: Locale(locale),
        home: Directionality(
            textDirection:
                locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: home),
      ),
    );

Widget _page(Widget child) => Scaffold(body: ResponsivePage(child: child));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  final screens = <String, Widget Function(AppState)>{
    'splash': (_) => SplashScreen(onDone: () {}),
    'onboarding': (_) => OnboardingScreen(),
    'login': (_) =>
        LoginScreen(onRegister: () {}, onForgot: () {}, onVerify: () {}),
    'register': (_) => RegisterScreen(onLogin: () {}, onVerify: () {}),
    'forgot': (_) => ForgotPasswordScreen(onBack: () {}),
    'verify': (s) {
      s.pendingVerificationEmail = 'ahmed@example.com';
      return VerifyEmailScreen(onBack: () {});
    },
    'dashboard': (_) => const MainShell(),
    'devices': (_) => _page(const DevicesScreen()),
    'add-device': (_) => const AddDeviceScreen(),
    'device-details': (_) => const DeviceDetailsScreen(deviceId: 'demo-1'),
    'monitoring': (_) => _page(const LiveMonitoringScreen()),
    'control': (_) => _page(const ControlScreen()),
    'statistics': (_) => _page(const StatisticsScreen()),
    'alerts': (_) => _page(const AlertsScreen()),
    'settings': (_) => _page(const SettingsScreen()),
    'profile': (_) => _page(ProfileScreen(onOpenAdmin: () {})),
    'admin': (_) => _page(AdminScreen()),
    'admin-users': (_) => _page(AdminScreen(initialTab: 1)),
  };

  for (final (variant, locale, brightness) in [
    ('', 'ar', Brightness.light),
    ('-en', 'en', Brightness.light),
    ('-en-dark', 'en', Brightness.dark),
    ('-ar-dark', 'ar', Brightness.dark),
  ]) {
    for (final (name, size) in [
      ('phone', const Size(390, 844)),
      ('tablet', const Size(820, 1180)),
      ('desktop', const Size(1440, 900)),
    ]) {
      for (final entry in screens.entries) {
        testWidgets('golden ${entry.key} $name$variant', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);
          final state = await _demoState();
          state.localeCode = locale;
          appIsEnglish = locale == 'en';
          addTearDown(() => appIsEnglish = false);
          if (['login', 'register', 'forgot', 'verify', 'onboarding']
              .contains(entry.key)) {
            state.user = null;
            state.demoSession = false;
          }
          await tester.pumpWidget(_app(state, entry.value(state),
              brightness: brightness, locale: locale));
          await tester.pump(Duration(
              milliseconds: entry.key == 'splash' ? 2900 : 600));
          expect(tester.takeException(), isNull,
              reason: 'layout exception on ${entry.key} $name$variant');
          await expectLater(find.byType(MaterialApp),
              matchesGoldenFile('goldens/${entry.key}-$name$variant.png'));
          await tester.pump(const Duration(seconds: 2));
          await tester.pumpWidget(const SizedBox());
          state.dispose();
        });
      }
    }
  }

  testWidgets('golden dashboard dark phone', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final state = await _demoState();
    await tester.pumpWidget(
        _app(state, const MainShell(), brightness: Brightness.dark));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/dashboard-dark-phone.png'));
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
}
