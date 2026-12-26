import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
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
      const SectionTitle('المظهر والوضع'),
      Card(
          child: Column(children: [
        ListTile(
            title: const Text('المظهر'),
            trailing: DropdownButton<ThemeMode>(
              value: state.themeMode,
              items: const [
                DropdownMenuItem(
                    value: ThemeMode.system, child: Text('حسب النظام')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('فاتح')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('داكن')),
              ],
              onChanged: (v) {
                if (v != null) state.setTheme(v);
              },
            )),
        SwitchListTile(
            title: const Text('وضع Demo / المحاكاة'),
            subtitle: const Text('بيانات تجريبية واضحة عند غياب جهاز حقيقي'),
            value: state.demoMode,
            onChanged: state.setDemo),
      ])),
      const SectionTitle('الاتصال المحلي Wi-Fi'),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                TextField(
                    controller: _ip,
                    textDirection: TextDirection.ltr,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                        labelText: 'عنوان صندوق التحكم',
                        hintText: 'http://192.168.4.1')),
                const SizedBox(height: 10),
                FilledButton(
                    onPressed: () async {
                      final probe = LocalDeviceService(
                          baseUrl: _ip.text.trim());
                      final status = await probe.fetchStatus();
                      if (status != null) {
                        state.connection.local.baseUrl = _ip.text.trim();
                      }
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(status == null
                              ? 'تعذر الاتصال بالجهاز المحلي'
                              : 'تم الاتصال بالجهاز المحلي ✅')));
                    },
                    child: const Text('اختبار الاتصال المحلي')),
              ]))),
      const SectionTitle('الاتصال السحابي MQTT (اختياري)'),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                TextField(
                    controller: _mqttHost,
                    textDirection: TextDirection.ltr,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                        labelText: 'MQTT Broker (TLS)',
                        hintText: 'mqtt.example.com')),
                const SizedBox(height: 10),
                FilledButton(
                    onPressed: () async {
                      final ok = await state.connection.mqtt.connect(
                          host: _mqttHost.text.trim(),
                          clientId: 'attila-${state.user?.uid ?? 'app'}');
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(ok
                              ? 'تم اتصال MQTT ✅'
                              : 'تعذر اتصال MQTT — تحقق من الخادم والشهادات')));
                    },
                    child: const Text('اتصال MQTT')),
                const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('لا تُحفظ كلمات مرور MQTT داخل التطبيق.',
                        style: TextStyle(fontSize: 12, color: Colors.grey))),
              ]))),
      const SectionTitle('حالة الخدمات'),
      Card(
          child: Column(children: [
        ListTile(
            leading: const Icon(Icons.cloud),
            title: const Text('Firebase'),
            subtitle:
                Text(state.cloudReady ? 'مربوط' : 'غير مربوط — وضع محلي/Demo')),
        const ListTile(
            leading: Icon(Icons.info),
            title: Text('عين الشمس – SUN TRACKING SYSTEM'),
            subtitle: Text(
                'ATTILA – Engineering Industries & Smart Technologies\nحركة ذكية.. وطاقة مستمرة • v1.0.0')),
      ])),
    ]);
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    return ListView(padding: Responsive.pagePadding(context), children: [
      const Center(child: BrandLogo(size: 76)),
      const SizedBox(height: 14),
      Text(user?.fullName ?? '—',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      Text(user?.email ?? '', textAlign: TextAlign.center),
      const SizedBox(height: 16),
      Card(
          child: Column(children: [
        ListTile(
            leading: const Icon(Icons.phone),
            title: const Text('الهاتف'),
            subtitle: Text(user?.phone.isEmpty ?? true ? '—' : user!.phone)),
        ListTile(
            leading: const Icon(Icons.badge),
            title: const Text('الدور'),
            subtitle: Text(user?.role.label ?? '—')),
        ListTile(
            leading: const Icon(Icons.verified_user),
            title: const Text('حالة الحساب'),
            subtitle: Text((user?.isActive ?? false) ? 'نشط' : 'موقوف')),
        ListTile(
            leading: const Icon(Icons.solar_power),
            title: const Text('المنظومات'),
            subtitle: Text('${state.devices.length} منظومة')),
      ])),
      const SizedBox(height: 16),
      FilledButton.icon(
          icon: const Icon(Icons.logout),
          label: const Text('تسجيل الخروج'),
          onPressed: () async {
            if (await confirmAction(
                context, 'تسجيل الخروج', 'هل تريد تسجيل الخروج؟')) {
              await state.signOut();
            }
          }),
    ]);
  }
}
