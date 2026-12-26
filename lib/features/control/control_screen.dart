import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../dashboard/dashboard_screen.dart' show fmt;

class LiveMonitoringScreen extends StatelessWidget {
  const LiveMonitoringScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = state.telemetry;
    return ListView(padding: Responsive.pagePadding(context), children: [
      if (state.demoMode)
        const Card(
            color: Color(0xFFFFF7E6),
                // explicit dark text: readable in dark mode too
            child: Padding(
                padding: EdgeInsets.all(10),
                child: Text('مراقبة محاكاة (Demo) — ليست بيانات جهاز حقيقي.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF7C4A03))))),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: SolarPanelVisual(
                  rotation: t?.rotationAngle ?? 0,
                  tilt: t?.tiltAngle ?? 0,
                  elevation: t?.solarElevation ?? 0))),
      const SectionTitle('القراءات الحية'),
      ...[
        ('زاوية الدوران', '${fmt(t?.rotationAngle ?? 0)}° / 360°'),
        ('زاوية الميل', '${fmt(t?.tiltAngle ?? 0)}° / 60°'),
        ('سمت الشمس', '${fmt(t?.solarAzimuth ?? 0)}°'),
        ('ارتفاع الشمس', '${fmt(t?.solarElevation ?? 0)}°'),
        ('القدرة الحالية', '${fmt(t?.currentPowerW ?? 0, 0)} W'),
        (
          'البطارية',
          '${fmt(t?.batteryPercentage ?? 0, 0)}% • ${fmt(t?.batteryVoltage ?? 0)} V'
        ),
        ('الرياح', '${fmt(t?.windSpeed ?? 0)} m/s'),
        ('حرارة صندوق التحكم', '${fmt(t?.controllerTemperature ?? 0)}°C'),
        (
          'آخر تحديث',
          t == null ? '—' : DateFormat('HH:mm:ss').format(t.timestamp)
        ),
      ].map((r) => Card(
          child: ListTile(
              title: Text(r.$1),
              trailing: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 170),
                  child: Text(r.$2,
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontWeight: FontWeight.bold)))))),
    ]);
  }
}

class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key});

  Future<void> _run(BuildContext context, CommandType type) async {
    if (type.sensitive &&
        !await confirmAction(context, 'تأكيد الأمر', 'تنفيذ «${type.label}»؟'))
      return;
    if (!context.mounted) return;
    final status = await context.read<AppState>().runCommand(type);
    if (!context.mounted) return;
    final message = switch (status) {
      'simulated' => 'تم تنفيذ «${type.label}» في وضع المحاكاة',
      'sent' => 'تم إرسال «${type.label}» إلى الجهاز',
      'duplicate' => 'الأمر قيد التنفيذ بالفعل',
      _ => 'فشل إرسال الأمر — تحقق من الاتصال',
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _button(BuildContext context, CommandType type, IconData icon) =>
      OutlinedButton.icon(
        onPressed: () => _run(context, type),
        icon: Icon(icon),
        label: Text(type.label, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
        style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14))),
      );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final device = state.selected;
    return ListView(padding: Responsive.pagePadding(context), children: [
      Card(
          child: ListTile(
        leading: const Icon(Icons.precision_manufacturing, size: 32),
        title: Text(device?.deviceName ?? 'لا جهاز'),
        subtitle: Text(
            'الوضع: ${device?.mode.label ?? '—'}${state.demoMode ? ' • محاكاة' : ''}'),
      )),
      const SectionTitle('التتبع التلقائي'),
      Row(children: [
        Expanded(
            child: _button(context, CommandType.autoStart, Icons.play_arrow)),
        const SizedBox(width: 10),
        Expanded(child: _button(context, CommandType.autoStop, Icons.stop)),
      ]),
      const SectionTitle('التحكم اليدوي'),
      GridView.count(
          crossAxisCount: Responsive.controlColumns(context),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: Responsive.isPhone(context) ? 2.0 : 2.6,
          children: [
            _button(context, CommandType.moveRight, Icons.rotate_right),
            _button(context, CommandType.moveLeft, Icons.rotate_left),
            _button(context, CommandType.raise, Icons.arrow_upward),
            _button(context, CommandType.lower, Icons.arrow_downward),
          ]),
      const SectionTitle('أوضاع التشغيل'),
      if (Responsive.isPhone(context)) ...[
        _button(context, CommandType.windProtection, Icons.air),
        const SizedBox(height: 10),
        _button(context, CommandType.cleaning, Icons.cleaning_services),
        const SizedBox(height: 10),
        _button(context, CommandType.night, Icons.nightlight),
      ] else
        Row(children: [
          Expanded(
              child: _button(context, CommandType.windProtection, Icons.air)),
          const SizedBox(width: 10),
          Expanded(
              child:
                  _button(context, CommandType.cleaning, Icons.cleaning_services)),
          const SizedBox(width: 10),
          Expanded(child: _button(context, CommandType.night, Icons.nightlight)),
        ]),
      const SectionTitle('سجل الأوامر'),
      if (state.commandLog.isEmpty) const Text('لا أوامر بعد.'),
      ...state.commandLog.map((c) => Card(
              child: ListTile(
            leading: Icon(
                c.status == 'failed' ? Icons.error : Icons.check_circle,
                color: c.status == 'failed' ? Colors.red : Colors.green),
            title: Text(c.type.label),
            subtitle: Text(
                '${DateFormat('HH:mm:ss').format(c.createdAt)} • ${c.status}${c.simulated ? ' • محاكاة' : ''}'),
          ))),
      const SizedBox(height: 12),
      const Text(
          'ملاحظة أمان: حدود الحركة وحماية المحركات يجب أن تكون مستقلة داخل Firmware الجهاز.',
          style: TextStyle(fontSize: 12, color: Colors.grey)),
    ]);
  }
}
