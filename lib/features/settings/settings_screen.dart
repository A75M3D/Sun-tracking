import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../services/services.dart';
import '../../core/l10n.dart';
import '../../core/widgets/install_app.dart';


/// Confirm, sign out completely, and return to the first route (the root
/// screen, which now shows sign-in). Without the pop, a pushed profile /
/// settings page stays on top of the login screen and logout looks broken.
Future<void> confirmSignOut(BuildContext context, AppState state) async {
  if (!await confirmAction(
      context, 'تسجيل الخروج'.tr, 'هل تريد تسجيل الخروج؟'.tr,
      confirmLabel: 'خروج'.tr, danger: true)) {
    return;
  }
  await state.signOut();
  if (context.mounted) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _ip = TextEditingController();
  final _mqttHost = TextEditingController();
  bool _testingLocal = false, _testingMqtt = false;
  @override
  void dispose() {
    _ip.dispose();
    _mqttHost.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return ListView(padding: Responsive.pagePadding(context), children: [
      PageHeader(
        eyebrow: 'الإعدادات'.tr,
        title: 'إعدادات التطبيق'.tr,
        subtitle: 'المظهر، وضع المحاكاة، وروابط الاتصال بالجهاز.'.tr,
      ),
      SectionTitle('المظهر والوضع'.tr),
      AppCard(
        padding: const EdgeInsets.all(20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const IconBadge(icon: Icons.palette_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('المظهر'.tr,
                        style: Theme.of(context).textTheme.titleSmall),
                    Text('فاتح، داكن، أو حسب نظام الجهاز'.tr,
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
          ]),
          SizedBox(height: 16),
          SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.phone_android_outlined),
                  label: Text('النظام'.tr)),
              ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('فاتح'.tr)),
              ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('داكن'.tr)),
            ],
            selected: {state.themeMode},
            onSelectionChanged: (s) => state.setTheme(s.first),
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'ar', label: Text('العربية'.tr)),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {state.localeCode},
            onSelectionChanged: (s) => state.setLocale(s.first),
          ),
          const Divider(height: 32),
          Row(children: [
            const IconBadge(icon: Icons.science_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('وضع Demo / المحاكاة'.tr,
                        style: Theme.of(context).textTheme.titleSmall),
                    Text('بيانات تجريبية موسومة عند غياب جهاز حقيقي'.tr,
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
            Switch(value: state.demoMode, onChanged: state.setDemo),
          ]),
        ]),
      ),
      SectionTitle('الاتصال المحلي Wi-Fi'.tr,
          subtitle: 'اتصال مباشر بصندوق تحكم ATTILA على الشبكة المحلية'.tr),
      AppCard(
        padding: const EdgeInsets.all(20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
              controller: _ip,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                  labelText: 'عنوان صندوق التحكم'.tr,
                  hintText: 'http://192.168.4.1',
                  prefixIcon: Icon(Icons.router_outlined))),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            icon: _testingLocal
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.4))
                : const Icon(Icons.wifi_find_outlined),
            label: Text('اختبار الاتصال المحلي'.tr),
            onPressed: _testingLocal
                ? null
                : () async {
                    setState(() => _testingLocal = true);
                    final probe = LocalDeviceService(baseUrl: _ip.text.trim());
                    final status = await probe.fetchStatus();
                    if (status != null) {
                      state.connection.local.baseUrl = _ip.text.trim();
                    }
                    if (!context.mounted) return;
                    setState(() => _testingLocal = false);
                    showAppSnack(
                        context,
                        status == null
                            ? 'تعذر الاتصال بالجهاز المحلي'.tr
                            : 'تم الاتصال بالجهاز المحلي'.tr,
                        error: status == null);
                  },
          ),
        ]),
      ),
      SectionTitle('الاتصال السحابي MQTT (اختياري)'.tr),
      AppCard(
        padding: const EdgeInsets.all(20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
              controller: _mqttHost,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                  labelText: 'MQTT Broker (TLS)',
                  hintText: 'mqtt.example.com',
                  prefixIcon: Icon(Icons.cloud_outlined))),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            icon: _testingMqtt
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.4))
                : const Icon(Icons.link_outlined),
            label: Text('اتصال MQTT'.tr),
            onPressed: _testingMqtt
                ? null
                : () async {
                    setState(() => _testingMqtt = true);
                    final ok = await state.connection.mqtt.connect(
                        host: _mqttHost.text.trim(),
                        clientId: 'attila-${state.user?.uid ?? 'app'}');
                    if (!context.mounted) return;
                    setState(() => _testingMqtt = false);
                    showAppSnack(
                        context,
                        ok
                            ? 'تم اتصال MQTT'.tr
                            : 'تعذر اتصال MQTT — تحقق من الخادم والشهادات'.tr,
                        error: !ok);
                  },
          ),
          const SizedBox(height: 10),
          Text('لا تُحفظ كلمات مرور MQTT داخل التطبيق.'.tr,
              style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
      const InstallAppSettingsCard(),
      SectionTitle('حالة الخدمات'.tr),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(children: [
          InfoRow(
            icon: Icons.cloud_outlined,
            label: 'Firebase',
            value: state.cloudReady ? 'مربوط'.tr : 'غير مربوط — وضع محلي/Demo'.tr,
            valueColor:
                state.cloudReady ? AppColors.success : AppColors.primaryDark,
          ),
          const Divider(),
          InfoRow(
            icon: Icons.mark_email_read_outlined,
            label: 'تأكيد البريد'.tr,
            value: state.demoSession
                ? 'جلسة محاكاة'.tr
                : (state.user?.emailVerified ?? false)
                    ? 'مؤكد'.tr
                    : 'غير مؤكد'.tr,
          ),
          const Divider(),
          InfoRow(
            icon: Icons.info_outline,
            label: 'الإصدار'.tr,
            value: 'v1.0.0',
          ),
        ]),
      ),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: const BorderSide(color: AppColors.danger),
        ),
        icon: const Icon(Icons.logout_outlined),
        label: Text('تسجيل الخروج'.tr),
        onPressed: () => confirmSignOut(context, state),
      ),
      const SizedBox(height: 20),
      Center(
        child: Text(
            'ATTILA-Sun Tracking System – عين الشمس\nنظام أتيلا الذكي لتتبع الشمس: يحرّك الألواح مع الشمس لطاقة مستمرة، مع مراقبة وتحكم لحظي.'.tr,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall),
      ),
      const SizedBox(height: 24),
    ]);
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.onOpenAdmin});
  final VoidCallback? onOpenAdmin;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    final initials = (user?.fullName.trim().isNotEmpty ?? false)
        ? user!.fullName.trim().characters.first
        : '؟'.tr;
    return ListView(padding: Responsive.pagePadding(context), children: [
      PageHeader(
        eyebrow: 'الحساب'.tr,
        title: 'الملف الشخصي'.tr,
        subtitle: 'بيانات حسابك ودورك في المنصة.'.tr,
      ),
      Container(
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Column(children: [
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              gradient: AppColors.orangeGradient,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white38, width: 2),
            ),
            child: Center(
              child: Text(initials,
                  style: const TextStyle(
                      color: AppColors.navy,
                      fontSize: 36,
                      fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 16),
          Text((user?.fullName ?? '—').tr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(user?.email ?? '',
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 14),
          Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            StatusPill(
                label: user?.role.label ?? '—',
                color: AppColors.primary,
                onDark: true),
            if (state.demoSession)
              StatusPill(
                  label: 'جلسة محاكاة'.tr,
                  color: AppColors.primaryDark,
                  onDark: true)
            else if (user?.emailVerified ?? false)
              StatusPill(
                  label: 'بريد مؤكد'.tr, color: AppColors.success, onDark: true),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(children: [
          InfoRow(
              icon: Icons.phone_outlined,
              label: 'الهاتف'.tr,
              value: (user?.phone.isEmpty ?? true) ? '—' : user!.phone),
          const Divider(),
          InfoRow(
              icon: Icons.badge_outlined,
              label: 'الدور'.tr,
              value: user?.role.label ?? '—'),
          const Divider(),
          InfoRow(
              icon: Icons.verified_user_outlined,
              label: 'حالة الحساب'.tr,
              value: (user?.isActive ?? false) ? 'نشط'.tr : 'موقوف'.tr,
              valueColor: (user?.isActive ?? false)
                  ? AppColors.success
                  : AppColors.danger),
          const Divider(),
          InfoRow(
              icon: Icons.solar_power_outlined,
              label: 'المنظومات'.tr,
              value: '${state.devices.length} منظومة'.tr),
        ]),
      ),
      if (state.isAdmin && onOpenAdmin != null) ...[
        const SizedBox(height: 16),
        AppCard(
          onTap: onOpenAdmin,
          padding: const EdgeInsets.all(18),
          borderColor: AppColors.primary,
          child: Row(children: [
            const IconBadge(icon: Icons.admin_panel_settings_outlined),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('لوحة تحكم الأدمن'.tr,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text('مراقبة المنصة وإدارة المستخدمين والأجهزة'.tr,
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ]),
        ),
      ],
      const SizedBox(height: 20),
      OutlinedButton.icon(
        icon: const Icon(Icons.settings_outlined),
        label: Text('الإعدادات'.tr),
        onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => Scaffold(
                    appBar: AppBar(title: Text('الإعدادات'.tr)),
                    body: const ResponsivePage(child: SettingsScreen())))),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: const BorderSide(color: AppColors.danger),
        ),
        icon: const Icon(Icons.logout_outlined),
        label: Text('تسجيل الخروج'.tr),
        onPressed: () => confirmSignOut(context, state),
      ),
      const SizedBox(height: 24),
    ]);
  }
}
