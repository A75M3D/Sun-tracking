import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sun_tracking_mobile/core/app_state.dart';
import 'package:sun_tracking_mobile/core/theme/app_theme.dart';
import 'package:sun_tracking_mobile/data/models/models.dart';
import 'package:sun_tracking_mobile/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('tablet', const Size(820, 1180)),
    ('desktop', const Size(1440, 900)),
  ]) {
    testWidgets('golden dashboard $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.load();
      state.onboarded = true;
      state.user = const AppUser(
          uid: 'u1', fullName: 'باشمهندس أحمد', email: 'a@test.com');
      await tester.pumpWidget(ChangeNotifierProvider.value(
          value: state,
          child: MaterialApp(
              theme: buildTheme(Brightness.light),
              locale: const Locale('ar'),
              home: const Directionality(
                  textDirection: TextDirection.rtl, child: MainShell()))));
      await tester.pump(const Duration(milliseconds: 400));
      await expectLater(
          find.byType(MainShell), matchesGoldenFile('goldens/$name.png'));
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });
  }
}
