import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'core/app_state.dart';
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
      title: 'عين الشمس – SUN TRACKING SYSTEM',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: state.themeMode,
      locale: const Locale('ar'),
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
          child: child ?? const SizedBox.shrink(),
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
    if (!state.onboarded) return const OnboardingScreen();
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
  const _Dest(this.icon, this.selectedIcon, this.label, this.title);
  final IconData icon, selectedIcon;
  final String label, title;
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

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
      const _Dest(
          Icons.dashboard_outlined, Icons.dashboard, 'الرئيسية', 'لوحة التحكم'),
      const _Dest(
          Icons.solar_power_outlined, Icons.solar_power, 'الأجهزة', 'الأجهزة'),
      const _Dest(Icons.monitor_heart_outlined, Icons.monitor_heart, 'المراقبة',
          'المراقبة الحية'),
      const _Dest(Icons.precision_manufacturing_outlined,
          Icons.precision_manufacturing, 'التحكم', 'التحكم بالأوامر'),
      const _Dest(Icons.bar_chart_outlined, Icons.bar_chart, 'الإحصائيات',
          'الإحصائيات'),
      if (isAdmin)
        const _Dest(Icons.admin_panel_settings_outlined,
            Icons.admin_panel_settings, 'الأدمن', 'لوحة تحكم الأدمن'),
    ];
    final pages = <Widget>[
      const DashboardScreen(),
      const DevicesScreen(),
      const LiveMonitoringScreen(),
      const ControlScreen(),
      const StatisticsScreen(),
      if (isAdmin) const AdminScreen(),
    ];
    final index = _index.clamp(0, pages.length - 1);
    final phone = Responsive.isPhone(context);
    final desktop = Responsive.isDesktop(context);
    final alertCount = state.alerts.where((a) => a.status == 'active').length;

    final actions = <Widget>[
      if (state.demoSession && !phone)
        const Padding(
          padding: EdgeInsetsDirectional.only(end: 8),
          child: StatusPill(label: 'محاكاة Demo', color: AppColors.primaryDark),
        ),
      IconButton(
        tooltip: 'التنبيهات',
        icon: Badge(
          isLabelVisible: alertCount > 0,
          label: Text('$alertCount'),
          backgroundColor: AppColors.danger,
          child: const Icon(Icons.notifications_outlined),
        ),
        onPressed: () => _push(context, 'التنبيهات', const AlertsScreen()),
      ),
      IconButton(
        tooltip: 'الإعدادات',
        icon: const Icon(Icons.settings_outlined),
        onPressed: () => _push(context, 'الإعدادات', const SettingsScreen()),
      ),
      Padding(
        padding: const EdgeInsetsDirectional.only(end: 12, start: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => _push(
              context,
              'الملف الشخصي',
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
                  : '؟',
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
              titleSpacing: 16,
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
                                  Text(state.user?.fullName ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800)),
                                  Text(
                                      state.demoSession
                                          ? 'جلسة محاكاة'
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
