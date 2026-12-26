import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sun_tracking_mobile/core/pwa_install_stub.dart';
import 'package:sun_tracking_mobile/core/theme/app_theme.dart';
import 'package:sun_tracking_mobile/core/widgets/install_app.dart';

void main() {
  testWidgets('install popup appears when installable and dismisses',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    pwaInstallState.value = const PwaInstallState(canInstall: true);
    addTearDown(() =>
        pwaInstallState.value = const PwaInstallState(standalone: true));
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(Brightness.light),
      home: const InstallAppPopup(child: Scaffold(body: Text('home'))),
    ));
    expect(tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity).last).opacity, 0);
    await tester.pump(const Duration(milliseconds: 4300));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('ثبّت ATTILA-Sun Tracking System على جهازك'), findsOneWidget);
    expect(find.text('تثبيت التطبيق'), findsOneWidget);
    await tester.tap(find.text('لاحقاً'));
    await tester.pump(const Duration(milliseconds: 600));
    final opacity = tester.widget<AnimatedOpacity>(
        find.byType(AnimatedOpacity).last);
    expect(opacity.opacity, 0);
  });
}
