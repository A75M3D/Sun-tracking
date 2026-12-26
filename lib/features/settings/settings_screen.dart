import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../services/services.dart';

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
      const PageHeader(
        eyebrow: 'الإعدادات',
        title: 'إعدادات التطبيق',
        subtitle: 'المظهر، وضع المحاكاة، وروابط الاتصال بالجهاز.',
      ),
      const SectionTitle('المظهر والوضع'),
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
                    Text('المظهر',
                        style: Theme.of(context).textTheme.titleSmall),
                    Text('فاتح، داكن، أو حسب نظام الجهاز',
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
          ]),
          const SizedBox(height: 16),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.phone_android_outlined),
                  label: Text('النظام')),
              ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('فاتح')),
              ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('داكن')),
            ],
            selected: {state.themeMode},
            onSelectionChanged: (s) => state.setTheme(s.first),
          ),
          const Divider(height: 32),
          Row(children: [
            const IconBadge(icon: Icons.science_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('وضع Demo / المحاكاة',
                        style: Theme.of(context).textTheme.titleSmall),
                    Text('بيانات تجريبية موسومة عند غياب جهاز حقيقي',
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
            Switch(value: state.demoMode, onChanged: state.setDemo),
          ]),
        ]),
      ),
      const SectionTitle('الاتصال المحلي Wi-Fi',
          subtitle: 'اتصال مباشر بصندوق تحكم ATTILA على الشبكة المحلية'),
      AppCard(
        padding: const EdgeInsets.all(20),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
              controller: _ip,
              textDirection: TextDirection.ltr,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                  labelText: 'عنوان صندوق التحكم',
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
            label: const Text('اختبار الاتصال المحلي'),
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
                            ? 'تعذر الاتصال بالجهاز المحلي'
                            : 'تم الاتصال بالجهاز المحلي',
                        error: status == null);
                  },
          ),
        ]),
      ),
      const SectionTitle('الاتصال السحابي MQTT (اختياري)'),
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
            label: const Text('اتصال MQTT'),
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
                            ? 'تم اتصال MQTT'
                            : 'تعذر اتصال MQTT — تحقق من الخادم والشهادات',
                        error: !ok);
                  },
          ),
          const SizedBox(height: 10),
          Text('لا تُحفظ كلمات مرور MQTT داخل التطبيق.',
              style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
      const SectionTitle('حالة الخدمات'),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(children: [
          InfoRow(
            icon: Icons.cloud_outlined,
            label: 'Firebase',
            value: state.cloudReady ? 'مربوط' : 'غير مربوط — وضع محلي/Demo',
            valueColor:
                state.cloudReady ? AppColors.success : AppColors.primaryDark,
          ),
          const Divider(),
          InfoRow(
            icon: Icons.mark_email_read_outlined,
            label: 'تأكيد البريد',
            value: state.demoSession
                ? 'جلسة محاكاة'
                : (state.user?.emailVerified ?? false)
                    ? 'مؤكد'
                    : 'غير مؤكد',
          ),
          const Divider(),
          const InfoRow(
            icon: Icons.info_outline,
            label: 'الإصدار',
            value: 'v1.0.0',
          ),
        ]),
      ),
      const SizedBox(height: 20),
      Center(
        child: Text(
            'عين الشمس – SUN TRACKING SYSTEM\nATTILA – Engineering Industries & Smart Technologies',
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
        : '؟';
    return ListView(padding: Responsive.pagePadding(context), children: [
      const PageHeader(
        eyebrow: 'الحساب',
        title: 'الملف الشخصي',
        subtitle: 'بيانات حسابك ودورك في المنصة.',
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
          Text(user?.fullName ?? '—',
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
              const StatusPill(
                  label: 'جلسة محاكاة',
                  color: AppColors.primaryDark,
                  onDark: true)
            else if (user?.emailVerified ?? false)
              const StatusPill(
                  label: 'بريد مؤكد', color: AppColors.success, onDark: true),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(children: [
          InfoRow(
              icon: Icons.phone_outlined,
              label: 'الهاتف',
              value: (user?.phone.isEmpty ?? true) ? '—' : user!.phone),
          const Divider(),
          InfoRow(
              icon: Icons.badge_outlined,
              label: 'الدور',
              value: user?.role.label ?? '—'),
          const Divider(),
          InfoRow(
              icon: Icons.verified_user_outlined,
              label: 'حالة الحساب',
              value: (user?.isActive ?? false) ? 'نشط' : 'موقوف',
              valueColor: (user?.isActive ?? false)
                  ? AppColors.success
                  : AppColors.danger),
          const Divider(),
          InfoRow(
              icon: Icons.solar_power_outlined,
              label: 'المنظومات',
              value: '${state.devices.length} منظومة'),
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
                    Text('لوحة تحكم الأدمن',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text('مراقبة المنصة وإدارة المستخدمين والأجهزة',
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ]),
        ),
      ],
      const SizedBox(height: 20),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: const BorderSide(color: AppColors.danger),
        ),
        icon: const Icon(Icons.logout_outlined),
        label: const Text('تسجيل الخروج'),
        onPressed: () async {
          if (await confirmAction(
              context, 'تسجيل الخروج', 'هل تريد تسجيل الخروج؟',
              confirmLabel: 'خروج')) {
            await state.signOut();
          }
        },
      ),
      const SizedBox(height: 24),
    ]);
  }
}
