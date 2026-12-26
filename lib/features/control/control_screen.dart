import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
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
    final device = state.selected;
    return ListView(padding: Responsive.pagePadding(context), children: [
      PageHeader(
        eyebrow: 'المراقبة الحية',
        title: device?.deviceName ?? 'لا جهاز',
        subtitle: t == null
            ? 'بانتظار القراءات…'
            : 'آخر تحديث ${DateFormat('HH:mm:ss').format(t.timestamp)}',
        trailing: (device?.connected ?? false)
            ? StatusPill.online()
            : StatusPill.offline(),
      ),
      if (state.demoMode) ...[
        const InfoBanner(
          title: 'مراقبة محاكاة (Demo)',
          message: 'ليست بيانات جهاز حقيقي.',
        ),
        const SizedBox(height: 16),
      ],
      AppCard(
        padding: const EdgeInsets.all(20),
        child: SolarPanelVisual(
            rotation: t?.rotationAngle ?? 0,
            tilt: t?.tiltAngle ?? 0,
            elevation: t?.solarElevation ?? 0),
      ),
      const SectionTitle('الزوايا والقدرة'),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 210,
        tileHeight: 150,
        children: [
          MetricCard(
              title: 'زاوية الدوران',
              value: '${fmt(t?.rotationAngle ?? 0, 0)}°',
              icon: Icons.rotate_right_outlined,
              caption: 'من 360°',
              progress: ((t?.rotationAngle ?? 0) / 360).clamp(0, 1)),
          MetricCard(
              title: 'زاوية الميل',
              value: '${fmt(t?.tiltAngle ?? 0, 0)}°',
              icon: Icons.screen_rotation_alt_outlined,
              caption: 'من 60°',
              progress: ((t?.tiltAngle ?? 0) / 60).clamp(0, 1)),
          MetricCard(
              title: 'القدرة الحالية',
              value: '${fmt(t?.currentPowerW ?? 0, 0)} W',
              icon: Icons.bolt_outlined),
          MetricCard(
              title: 'البطارية',
              value: '${fmt(t?.batteryPercentage ?? 0, 0)}%',
              icon: Icons.battery_charging_full_outlined,
              color: AppColors.success,
              caption: '${fmt(t?.batteryVoltage ?? 0)} V',
              progress: ((t?.batteryPercentage ?? 0) / 100).clamp(0, 1)),
        ],
      ),
      const SectionTitle('البيئة'),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 210,
        tileHeight: 150,
        children: [
          MetricCard(
              title: 'سمت الشمس',
              value: '${fmt(t?.solarAzimuth ?? 0, 0)}°',
              icon: Icons.explore_outlined),
          MetricCard(
              title: 'ارتفاع الشمس',
              value: '${fmt(t?.solarElevation ?? 0, 0)}°',
              icon: Icons.wb_sunny_outlined,
              progress: ((t?.solarElevation ?? 0) / 90).clamp(0, 1)),
          MetricCard(
              title: 'سرعة الرياح',
              value: '${fmt(t?.windSpeed ?? 0)} m/s',
              icon: Icons.air,
              color: AppColors.info,
              progress: ((t?.windSpeed ?? 0) / 15).clamp(0, 1)),
          MetricCard(
              title: 'حرارة صندوق التحكم',
              value: '${fmt(t?.controllerTemperature ?? 0)}°C',
              icon: Icons.thermostat_outlined,
              color: AppColors.danger),
        ],
      ),
      const SizedBox(height: 24),
    ]);
  }
}

class ControlScreen extends StatefulWidget {
  const ControlScreen({super.key});
  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  CommandType? _running;

  Future<void> _run(CommandType type) async {
    if (_running != null) return;
    if (type.sensitive &&
        !await confirmAction(
            context, 'تأكيد الأمر', 'تنفيذ «${type.label}»؟')) {
      return;
    }
    if (!mounted) return;
    setState(() => _running = type);
    final status = await context.read<AppState>().runCommand(type);
    if (!mounted) return;
    setState(() => _running = null);
    final message = switch (status) {
      'simulated' => 'تم تنفيذ «${type.label}» في وضع المحاكاة',
      'sent' => 'تم إرسال «${type.label}» إلى الجهاز',
      'duplicate' => 'الأمر قيد التنفيذ بالفعل',
      _ => 'فشل إرسال الأمر — تحقق من الاتصال',
    };
    showAppSnack(context, message, error: status == 'failed');
  }

  Widget _commandCard(CommandType type, IconData icon, String hint,
      {bool active = false}) {
    final running = _running == type;
    return AppCard(
      onTap: _running == null ? () => _run(type) : null,
      padding: const EdgeInsets.all(16),
      borderColor: active ? AppColors.primary : null,
      color: active
          ? AppColors.primary.withValues(alpha: context.isDark ? .16 : .08)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(children: [
            IconBadge(
                icon: icon,
                color: active ? AppColors.primaryDark : null,
                size: 42),
            const Spacer(),
            if (running)
              const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.4))
            else if (active)
              const Icon(Icons.check_circle,
                  color: AppColors.primaryDark, size: 20),
          ]),
          const SizedBox(height: 12),
          Text(type.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall),
          Text(hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final device = state.selected;
    final mode = device?.mode;
    return ListView(padding: Responsive.pagePadding(context), children: [
      PageHeader(
        eyebrow: 'التحكم',
        title: device?.deviceName ?? 'لا جهاز',
        subtitle:
            'الوضع الحالي: ${mode?.label ?? '—'}${state.demoMode ? ' • أوامر محاكاة منفصلة عن الجهاز الحقيقي' : ''}',
        trailing: (device?.connected ?? false)
            ? StatusPill.online()
            : StatusPill.offline(),
      ),
      if (state.demoMode) ...[
        const InfoBanner(
          title: 'وضع المحاكاة',
          message:
              'الأوامر هنا لا تصل إلى أي جهاز حقيقي، وتُسجل بوسم «محاكاة».',
        ),
        const SizedBox(height: 16),
      ],
      const SectionTitle('التتبع التلقائي'),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 240,
        tileHeight: 154,
        maxColumns: 2,
        children: [
          _commandCard(CommandType.autoStart, Icons.play_circle_outline,
              'تتبع الشمس تلقائياً',
              active: mode == OperatingMode.automatic),
          _commandCard(
              CommandType.autoStop, Icons.stop_circle_outlined, 'إيقاف الحركة',
              active: mode == OperatingMode.stopped),
        ],
      ),
      const SectionTitle('التحكم اليدوي',
          subtitle: 'خطوات صغيرة آمنة لكل ضغطة'),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 200,
        tileHeight: 154,
        children: [
          _commandCard(
              CommandType.moveRight, Icons.rotate_right_outlined, '+5° دوران'),
          _commandCard(
              CommandType.moveLeft, Icons.rotate_left_outlined, '−5° دوران'),
          _commandCard(
              CommandType.raise, Icons.arrow_upward_outlined, '+3° ميل'),
          _commandCard(
              CommandType.lower, Icons.arrow_downward_outlined, '−3° ميل'),
        ],
      ),
      const SectionTitle('أوضاع التشغيل'),
      AdaptiveGrid(
        phoneColumns: 1,
        minTileWidth: 240,
        tileHeight: 154,
        maxColumns: 3,
        children: [
          _commandCard(CommandType.windProtection, Icons.air,
              'وضع آمن عند الرياح القوية',
              active: mode == OperatingMode.windProtection),
          _commandCard(CommandType.cleaning, Icons.cleaning_services_outlined,
              'وضعية تنظيف الألواح',
              active: mode == OperatingMode.cleaning),
          _commandCard(CommandType.night, Icons.nightlight_outlined,
              'وضعية الراحة الليلية',
              active: mode == OperatingMode.night),
        ],
      ),
      const SectionTitle('سجل الأوامر'),
      if (state.commandLog.isEmpty)
        const AppCard(
          child: Row(children: [
            IconBadge(icon: Icons.history_outlined),
            SizedBox(width: 12),
            Expanded(child: Text('لا أوامر منفذة بعد في هذه الجلسة.')),
          ]),
        )
      else
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Column(children: [
            for (var i = 0; i < state.commandLog.length; i++) ...[
              if (i > 0) const Divider(),
              _CommandRow(command: state.commandLog[i]),
            ],
          ]),
        ),
      const SizedBox(height: 16),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.shield_outlined, size: 18, color: context.mutedColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
              'ملاحظة أمان: حدود الحركة وحماية المحركات يجب أن تكون مستقلة داخل Firmware الجهاز.',
              style: Theme.of(context).textTheme.bodySmall),
        ),
      ]),
      const SizedBox(height: 24),
    ]);
  }
}

class _CommandRow extends StatelessWidget {
  const _CommandRow({required this.command});
  final DeviceCommand command;
  @override
  Widget build(BuildContext context) {
    final failed = command.status == 'failed';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        IconBadge(
          icon: failed ? Icons.error_outline : Icons.check_circle_outline,
          color: failed ? AppColors.danger : AppColors.success,
          size: 40,
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(command.type.label,
                style: Theme.of(context).textTheme.titleSmall),
            Text(
                '${DateFormat('HH:mm:ss').format(command.createdAt)} • ${command.status}${command.simulated ? ' • محاكاة' : ''}',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        StatusPill(
          label: failed ? 'فشل' : (command.simulated ? 'محاكاة' : 'تم'),
          color: failed ? AppColors.danger : AppColors.success,
        ),
      ]),
    );
  }
}
