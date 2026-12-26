import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sun_tracking_mobile/core/app_state.dart';
import 'package:sun_tracking_mobile/core/pwa_install_stub.dart';
import 'package:sun_tracking_mobile/data/models/models.dart';
import 'package:sun_tracking_mobile/features/auth/auth_screens.dart';
import 'package:sun_tracking_mobile/features/settings/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('sign out', () {
    test('clears user, demo session, devices and persisted session',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.enterDemo();
      expect(state.user, isNotNull);
      expect(state.devices, isNotEmpty);
      var prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('sessionUser'), isNotNull);

      await state.signOut();

      expect(state.user, isNull);
      expect(state.demoSession, isFalse);
      expect(state.devices, isEmpty);
      expect(state.selectedDeviceId, isNull);
      expect(state.telemetry, isNull);
      prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('sessionUser'), isNull);
      expect(prefs.getStringList('devices'), isNull);
      expect(prefs.getBool('demoSession'), isNull);
    });

    test('persist after sign-out never resurrects the session', () async {
      SharedPreferences.setMockInitialValues({
        'sessionUser': jsonEncode(const AppUser(
                uid: 'demo-session', fullName: 'x', email: 'd@x')
            .toJson()),
        'demoSession': true,
      });
      final state = AppState();
      await state.load();
      expect(state.user, isNotNull);
      await state.signOut();
      await state.setTheme(ThemeMode.dark); // triggers _persist
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('sessionUser'), isNull);
      // A fresh launch must land on sign-in, not back inside the app.
      final relaunched = AppState();
      await relaunched.load();
      expect(relaunched.user, isNull);
      expect(relaunched.demoSession, isFalse);
    });

    testWidgets(
        'logout from a pushed profile page returns to the root (login)',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.enterDemo();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const Scaffold(
                            body: ResponsiveProfileForTest()),
                      ),
                    ),
                    child: const Text('open-profile'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open-profile'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('تسجيل الخروج'), 200);
      await tester.pumpAndSettle();
      expect(find.text('تسجيل الخروج'), findsOneWidget);

      await tester.tap(find.text('تسجيل الخروج'));
      await tester.pumpAndSettle();
      // Confirmation dialog.
      await tester.tap(find.text('خروج'));
      await tester.pumpAndSettle();

      expect(state.user, isNull);
      // Back on the first route: the pushed page must not cover the root.
      expect(find.text('open-profile'), findsOneWidget);
      expect(find.text('تسجيل الخروج'), findsNothing);
      state.dispose();
    });
  });

  group('remember me', () {
    test('stores email only, clears when unchecked, restores on load',
        () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.setRememberedEmail('ahmed@example.com', true);
      var prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('rememberedEmail'), 'ahmed@example.com');
      // No password is ever persisted by the app.
      expect(prefs.getKeys().where((k) => k.toLowerCase().contains('pass')),
          isEmpty);
      final relaunched = AppState();
      await relaunched.load();
      expect(relaunched.rememberedEmail, 'ahmed@example.com');
      await relaunched.setRememberedEmail('ahmed@example.com', false);
      prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('rememberedEmail'), isNull);
      state.dispose();
      relaunched.dispose();
    });

    testWidgets('login prefills remembered email, shows تذكّرني + autofill',
        (tester) async {
      SharedPreferences.setMockInitialValues(
          {'rememberedEmail': 'ahmed@example.com'});
      final state = AppState();
      await state.load();
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          home: LoginScreen(
              onRegister: () {}, onForgot: () {}, onVerify: () {}),
        ),
      ));
      await tester.pump();
      expect(find.text('ahmed@example.com'), findsOneWidget);
      expect(find.text('تذكّرني'), findsOneWidget);
      expect(find.byType(AutofillGroup), findsOneWidget);
      final fields = tester.widgetList<TextField>(find.byType(TextField));
      final hints = fields.expand((f) => f.autofillHints ?? []).toSet();
      expect(hints, contains(AutofillHints.email));
      expect(hints, contains(AutofillHints.password));
      state.dispose();
    });
  });

  group('pwa install state', () {
    test('install UI hidden when standalone or installed', () {
      expect(const PwaInstallState().showInstallUi, isTrue);
      expect(const PwaInstallState(canInstall: true).showInstallUi, isTrue);
      expect(const PwaInstallState(isIOS: true).showInstallUi, isTrue);
      expect(const PwaInstallState(standalone: true).showInstallUi, isFalse);
      expect(const PwaInstallState(installed: true).showInstallUi, isFalse);
    });
  });
}

/// ProfileScreen without the responsive wrapper noise.
class ResponsiveProfileForTest extends StatelessWidget {
  const ResponsiveProfileForTest({super.key});
  @override
  Widget build(BuildContext context) => const ProfileScreen();
}
