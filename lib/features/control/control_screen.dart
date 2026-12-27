import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../dashboard/dashboard_screen.dart' show fmt;
import '../../core/l10n.dart';

class LiveMonitoringScreen extends StatelessWidget {
  const LiveMonitoringScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = state.telemetry;
    final device = state.selected;
    return ListView(padding: Responsive.pagePadding(context), children: [
      PageHeader(
        eyebrow: 'المراقبة الحية'.tr,
        title: device?.deviceName.tr ?? 'لا جهاز'.tr,
        subtitle: t == null
            ? 'بانتظار القراءات…'.tr
            : '${'آخر تحديث'.tr} ${DateFormat('HH:mm:ss').format(t.timestamp.toLocal())}',
        trailing: state.selectedDeviceOnline
            ? StatusPill.online()
            : StatusPill.offline(),
      ),
      LiveDataBanner(state: state),
      const SizedBox(height: 16),
      AppCard(
        padding: const EdgeInsets.all(20),
        child: SolarPanelVisual(
            rotation: t?.rotationAngle ?? 0,
            tilt: t?.tiltAngle ?? 0,
            elevation: t?.solarElevation ?? 0),
      ),
      SectionTitle('الزوايا والقدرة'.tr),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 210,
        tileHeight: 150,
        children: [
          MetricCard(
              title: 'زاوية الدوران'.tr,
              value: '${fmt(t?.rotationAngle ?? 0, 0)}°',
              icon: Icons.rotate_right_outlined,
              caption: 'من 360°'.tr,
              progress: ((t?.rotationAngle ?? 0) / 360).clamp(0, 1)),
          MetricCard(
              title: 'زاوية الميل'.tr,
              value: '${fmt(t?.tiltAngle ?? 0, 0)}°',
              icon: Icons.screen_rotation_alt_outlined,
              caption: 'مدى النموذج 35–120°'.tr,
              progress: ((t?.tiltAngle ?? 0) / 120).clamp(0, 1)),
          MetricCard(
              title: 'القدرة الحالية'.tr,
              value: state.isSimulation || (t?.currentPowerW ?? 0) > 0
                  ? '${fmt(t?.currentPowerW ?? 0, 0)} W'
                  : '—',
              icon: Icons.bolt_outlined),
          MetricCard(
              title:
                  state.isSimulation ? 'البطارية'.tr : 'فولت اللوح المقاس'.tr,
              value: state.isSimulation
                  ? '${fmt(t?.batteryPercentage ?? 0, 0)}%'
                  : '${fmt(t?.batteryVoltage ?? 0, 2)} V',
              icon: Icons.battery_charging_full_outlined,
              color: AppColors.success,
              caption: state.isSimulation
                  ? '${fmt(t?.batteryVoltage ?? 0)} V'
                  : 'قراءة حقيقية من ESP32'.tr,
              progress: state.isSimulation
                  ? ((t?.batteryPercentage ?? 0) / 100).clamp(0, 1)
                  : 0),
        ],
      ),
      SectionTitle('البيئة'.tr),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 210,
        tileHeight: 150,
        children: [
          MetricCard(
              title: 'سمت الشمس'.tr,
              value: '${fmt(t?.solarAzimuth ?? 0, 0)}°',
              icon: Icons.explore_outlined),
          MetricCard(
              title: 'ارتفاع الشمس'.tr,
              value: '${fmt(t?.solarElevation ?? 0, 0)}°',
              icon: Icons.wb_sunny_outlined,
              progress: ((t?.solarElevation ?? 0) / 90).clamp(0, 1)),
          MetricCard(
              title: 'سرعة الرياح'.tr,
              value: state.isSimulation || (t?.windSpeed ?? 0) > 0
                  ? '${fmt(t?.windSpeed ?? 0)} m/s'
                  : '—',
              icon: Icons.air,
              color: AppColors.info,
              progress: ((t?.windSpeed ?? 0) / 15).clamp(0, 1)),
          MetricCard(
              title: 'حرارة صندوق التحكم'.tr,
              value: state.isSimulation || (t?.controllerTemperature ?? 0) > 0
                  ? '${fmt(t?.controllerTemperature ?? 0)}°C'
                  : '—',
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
            context, 'تأكيد الأمر'.tr, 'تنفيذ «${type.label}»؟'.tr)) {
      return;
    }
    if (!mounted) return;
    setState(() => _running = type);
    final status = await context.read<AppState>().runCommand(type);
    if (!mounted) return;
    setState(() => _running = null);
    final message = switch (status) {
      'simulated' => 'تم تنفيذ «${type.label}» في وضع المحاكاة'.tr,
      'pending' => 'أُرسل «${type.label}» إلى السحابة بانتظار تنفيذ الجهاز'.tr,
      'duplicate' => 'يوجد أمر بانتظار تنفيذ الجهاز بالفعل'.tr,
      _ => 'فشل إرسال الأمر — تحقق من الاتصال'.tr,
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
        eyebrow: 'التحكم'.tr,
        title: device?.deviceName.tr ?? 'لا جهاز'.tr,
        subtitle:
            'الوضع الحالي: ${mode?.label ?? '.tr—'}${state.isSimulation ? ' • أوامر محاكاة منفصلة عن الجهاز الحقيقي'.tr : ' • الأوامر تُرسل عبر السحابة للجهاز'.tr}',
        trailing: state.selectedDeviceOnline
            ? StatusPill.online()
            : StatusPill.offline(),
      ),
      LiveDataBanner(state: state),
      const SizedBox(height: 16),
      SectionTitle('التتبع التلقائي'.tr),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 240,
        tileHeight: 154,
        maxColumns: 2,
        children: [
          _commandCard(CommandType.autoStart, Icons.play_circle_outline,
              'تتبع الشمس تلقائياً'.tr,
              active: mode == OperatingMode.automatic),
          _commandCard(CommandType.autoStop, Icons.stop_circle_outlined,
              'إيقاف الحركة'.tr,
              active: mode == OperatingMode.stopped),
        ],
      ),
      SectionTitle('التحكم اليدوي'.tr,
          subtitle: 'خطوات صغيرة آمنة لكل ضغطة'.tr),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 200,
        tileHeight: 154,
        children: [
          _commandCard(CommandType.moveRight, Icons.rotate_right_outlined,
              '+10° دوران'.tr),
          _commandCard(CommandType.moveLeft, Icons.rotate_left_outlined,
              '−10° دوران'.tr),
          _commandCard(
              CommandType.raise, Icons.arrow_upward_outlined, '+10° ميل'.tr),
          _commandCard(
              CommandType.lower, Icons.arrow_downward_outlined, '−10° ميل'.tr),
        ],
      ),
      SectionTitle('أوضاع التشغيل'.tr),
      AdaptiveGrid(
        phoneColumns: 1,
        minTileWidth: 240,
        tileHeight: 154,
        maxColumns: 3,
        children: [
          _commandCard(CommandType.windProtection, Icons.air,
              'وضع آمن عند الرياح القوية'.tr,
              active: mode == OperatingMode.windProtection),
          _commandCard(CommandType.cleaning, Icons.cleaning_services_outlined,
              'وضعية تنظيف الألواح'.tr,
              active: mode == OperatingMode.cleaning),
          _commandCard(CommandType.night, Icons.nightlight_outlined,
              'وضعية الراحة الليلية'.tr,
              active: mode == OperatingMode.night),
        ],
      ),
      SectionTitle('سجل الأوامر'.tr),
      if (state.commandLog.isEmpty)
        AppCard(
          child: Row(children: [
            IconBadge(icon: Icons.history_outlined),
            SizedBox(width: 12),
            Expanded(child: Text('لا أوامر منفذة بعد في هذه الجلسة.'.tr)),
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
              'ملاحظة أمان: حدود الحركة وحماية المحركات يجب أن تكون مستقلة داخل Firmware الجهاز.'
                  .tr,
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
    final (label, color, icon) = switch (command.status) {
      'pending' => (
          'بانتظار الجهاز'.tr,
          AppColors.info,
          Icons.hourglass_top_outlined
        ),
      'executed' => ('نُفّذ'.tr, AppColors.success, Icons.check_circle_outline),
      'expired' => (
          'انتهت صلاحيته'.tr,
          AppColors.danger,
          Icons.timer_off_outlined
        ),
      'simulated' => (
          'محاكاة'.tr,
          AppColors.primaryDark,
          Icons.science_outlined
        ),
      _ => ('فشل'.tr, AppColors.danger, Icons.error_outline),
    };
    final ack = command.resultAzimuth != null && command.resultTilt != null
        ? ' • ${'الدوران'.tr} ${command.resultAzimuth}° • ${'الميل'.tr} ${command.resultTilt}°'
        : '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        IconBadge(icon: icon, color: color, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(command.type.label,
                style: Theme.of(context).textTheme.titleSmall),
            Text(
                '${DateFormat('HH:mm:ss').format(command.createdAt.toLocal())} • $label$ack',
                style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        StatusPill(label: label, color: color),
      ]),
    );
  }
}
