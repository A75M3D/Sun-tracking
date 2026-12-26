import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'core/app_state.dart';
import 'core/l10n.dart';
import 'core/pwa_install_stub.dart'
    if (dart.library.html) 'core/pwa_install_web.dart';
import 'core/widgets/install_app.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/cairo_loader.dart';
import 'core/widgets/responsive.dart';
import 'core/widgets/widgets.dart';
import 'features/admin/admin_screen.dart';
import 'features/auth/auth_screens.dart';
import 'features/control/control_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/devices/devices_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/statistics/statistics_screen.dart';
import 'services/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initPwaInstall();
  await loadCairoFonts();
  await Hive.initFlutter();
  await FirebaseBootstrap.init();
  try {
    await NotificationService().init();
  } catch (_) {
    // Notifications are optional; never block startup.
  }
  final state = AppState();
  await state.load();
  runApp(ChangeNotifierProvider.value(
      value: state, child: const SunTrackingApp()));
}

class SunTrackingApp extends StatelessWidget {
  const SunTrackingApp({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MaterialApp(
      title: 'ATTILA-Sun Tracking System – عين الشمس'.tr,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: state.themeMode,
      locale: Locale(state.localeCode),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        final scaler = MediaQuery.textScalerOf(context)
            .clamp(minScaleFactor: 0.85, maxScaleFactor: 1.3);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: InstallAppPopup(child: child ?? const SizedBox.shrink()),
        );
      },
      home: const RootScreen(),
    );
  }
}

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});
  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  bool _splashDone = false;
  String _authPage = 'login';
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!_splashDone) {
      return SplashScreen(onDone: () => setState(() => _splashDone = true));
    }
    if (!state.onboarded) return OnboardingScreen();
    if (state.user == null) {
      return switch (_authPage) {
        'register' => RegisterScreen(
            onLogin: () => setState(() => _authPage = 'login'),
            onVerify: () => setState(() => _authPage = 'verify')),
        'forgot' => ForgotPasswordScreen(
            onBack: () => setState(() => _authPage = 'login')),
        'verify' =>
          VerifyEmailScreen(onBack: () => setState(() => _authPage = 'login')),
        _ => LoginScreen(
            onRegister: () => setState(() => _authPage = 'register'),
            onForgot: () => setState(() => _authPage = 'forgot'),
            onVerify: () => setState(() => _authPage = 'verify')),
      };
    }
    return const MainShell();
  }
}

class _Dest {
  _Dest(this.icon, this.selectedIcon, this.label, this.title);
  final IconData icon, selectedIcon;
  final String label, title;
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // PWA shortcut deep links (manifest shortcuts): ?tab=devices|control|stats
  int _index = switch (Uri.base.queryParameters['tab']) {
    'devices' => 1,
    'monitoring' => 2,
    'control' => 3,
    'stats' => 4,
    _ => 0,
  };

  void _push(BuildContext context, String title, Widget page) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => Scaffold(
                appBar: AppBar(title: Text(title)),
                body: ResponsivePage(child: page))));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isAdmin = state.isAdmin;
    final dests = <_Dest>[
      _Dest(
          Icons.dashboard_outlined, Icons.dashboard, 'الرئيسية'.tr, 'لوحة التحكم'.tr),
      _Dest(
          Icons.solar_power_outlined, Icons.solar_power, 'الأجهزة'.tr, 'الأجهزة'.tr),
      _Dest(Icons.monitor_heart_outlined, Icons.monitor_heart, 'المراقبة'.tr,
          'المراقبة الحية'.tr),
      _Dest(Icons.precision_manufacturing_outlined,
          Icons.precision_manufacturing, 'التحكم'.tr, 'التحكم بالأوامر'.tr),
      _Dest(Icons.bar_chart_outlined, Icons.bar_chart, 'الإحصائيات'.tr,
          'الإحصائيات'.tr),
      if (isAdmin)
        _Dest(Icons.admin_panel_settings_outlined,
            Icons.admin_panel_settings, 'الأدمن'.tr, 'لوحة تحكم الأدمن'.tr),
    ];
    final pages = <Widget>[
      const DashboardScreen(),
      const DevicesScreen(),
      const LiveMonitoringScreen(),
      const ControlScreen(),
      const StatisticsScreen(),
      if (isAdmin) AdminScreen(),
    ];
    final index = _index.clamp(0, pages.length - 1);
    final phone = Responsive.isPhone(context);
    final desktop = Responsive.isDesktop(context);
    final alertCount = state.alerts.where((a) => a.status == 'active').length;

    final actions = <Widget>[
      if (state.demoSession && !phone)
        Padding(
          padding: EdgeInsetsDirectional.only(end: 8),
          child: StatusPill(label: 'محاكاة Demo'.tr, color: AppColors.primaryDark),
        ),
      const InstallAppHeaderButton(),
      TextButton(
        style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            minimumSize: const Size(0, 40)),
        onPressed: state.toggleLocale,
        child: Text(state.isEnglish ? 'عربي' : 'English',
            style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      IconButton(
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        tooltip: context.isDark ? 'Light mode' : 'الوضع الداكن'.tr,
        icon: Icon(context.isDark
            ? Icons.light_mode_outlined
            : Icons.dark_mode_outlined),
        onPressed: () => state.toggleDark(context.isDark),
      ),
      IconButton(
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        tooltip: 'التنبيهات'.tr,
        icon: Badge(
          isLabelVisible: alertCount > 0,
          label: Text('$alertCount'),
          backgroundColor: AppColors.danger,
          child: const Icon(Icons.notifications_outlined),
        ),
        onPressed: () => _push(context, 'التنبيهات'.tr, const AlertsScreen()),
      ),
      if (!phone)
        IconButton(
          tooltip: 'الإعدادات'.tr,
        icon: const Icon(Icons.settings_outlined),
        onPressed: () => _push(context, 'الإعدادات'.tr, const SettingsScreen()),
      ),
      Padding(
        padding: const EdgeInsetsDirectional.only(end: 12, start: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => _push(
              context,
              'الملف الشخصي'.tr,
              ProfileScreen(
                  onOpenAdmin: isAdmin
                      ? () {
                          Navigator.pop(context);
                          setState(() => _index = 5);
                        }
                      : null)),
          child: CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.primarySoft,
            child: Text(
              (state.user?.fullName.trim().isNotEmpty ?? false)
                  ? state.user!.fullName.trim().characters.first
                  : '؟'.tr,
              style: const TextStyle(
                  color: AppColors.primaryDark, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),
    ];

    return Scaffold(
      appBar: phone
          ? AppBar(
              titleSpacing: 10,
              title: const BrandWordmark(compact: true),
              actions: actions,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(height: 1, color: context.borderColor),
              ),
            )
          : AppBar(
              titleSpacing: 24,
              title: Text(dests[index].title),
              actions: actions,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(height: 1, color: context.borderColor),
              ),
            ),
      body: phone
          ? ResponsivePage(child: IndexedStack(index: index, children: pages))
          : Row(children: [
              NavigationRail(
                selectedIndex: index,
                onDestinationSelected: (i) => setState(() => _index = i),
                extended: desktop,
                labelType: desktop
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                leading: Padding(
                  padding: EdgeInsets.fromLTRB(
                      desktop ? 20 : 0, 18, desktop ? 20 : 0, 22),
                  child: desktop
                      ? const BrandWordmark(onDark: true, compact: true)
                      : const BrandLogo(size: 46, onDark: true),
                ),
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: desktop
                          ? Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text((state.user?.fullName ?? '').tr,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800)),
                                  Text(
                                      state.demoSession
                                          ? 'جلسة محاكاة'.tr
                                          : (state.user?.email ?? ''),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white60, fontSize: 12)),
                                  const SizedBox(height: 8),
                                  const Text('ATTILA © 2026',
                                      style: TextStyle(
                                          color: Colors.white38, fontSize: 11)),
                                ],
                              ),
                            )
                          : const Icon(Icons.wb_sunny_outlined,
                              color: AppColors.primary),
                    ),
                  ),
                ),
                destinations: [
                  for (final d in dests)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                ],
              ),
              Expanded(
                  child: ResponsivePage(
                      child: IndexedStack(index: index, children: pages))),
            ]),
      bottomNavigationBar: !phone
          ? null
          : Container(
              decoration: BoxDecoration(
                color: context.cardColor,
                border: Border(top: BorderSide(color: context.borderColor)),
              ),
              child: NavigationBar(
                selectedIndex: index,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: [
                  for (final d in dests)
                    NavigationDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: d.label,
                    ),
                ],
              ),
            ),
    );
  }
}
