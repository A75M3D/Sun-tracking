import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../core/l10n.dart';

String fmt(double v, [int digits = 1]) =>
    NumberFormat('#,##0.${'0' * digits}', 'en').format(v);

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final device = state.selected;
    final t = state.telemetry;
    if (device == null) {
      return EmptyState(
          icon: Icons.solar_power_outlined,
          title: 'لا توجد منظومة بعد'.tr,
          message:
              'أضف منظومتك الأولى من تبويب الأجهزة لبدء المراقبة والتحكم.'.tr);
    }
    final wide = Responsive.width(context) >= 900;
    final hero =
        _HeroCard(device: device, t: t, online: state.selectedDeviceOnline);
    final battery = _BatteryCard(t: t, simulation: state.isSimulation);
    return ListView(padding: Responsive.pagePadding(context), children: [
      PageHeader(
        eyebrow: 'لوحة التحكم'.tr,
        title: 'مرحباً، ${(state.user?.fullName.tr.split(' ').first ?? '')}'.tr,
        subtitle: 'نظرة شاملة على أداء منظومتك الشمسية الآن.'.tr,
        trailing: state.demoSession && Responsive.isPhone(context)
            ? StatusPill(label: 'محاكاة Demo'.tr, color: AppColors.primaryDark)
            : null,
      ),
      LiveDataBanner(state: state),
      const SizedBox(height: 16),
      if (wide)
        IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(flex: 3, child: hero),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: battery),
        ]))
      else ...[
        hero,
        const SizedBox(height: 16),
        battery,
      ],
      SectionTitle('الطاقة'.tr, subtitle: 'إنتاج المنظومة الحالي والتراكمي'.tr),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 210,
        tileHeight: 150,
        children: [
          MetricCard(
              title: 'القدرة الحالية'.tr,
              value: state.isSimulation || (t?.currentPowerW ?? 0) > 0
                  ? '${fmt(t?.currentPowerW ?? 0, 0)} W'
                  : '—',
              icon: Icons.bolt_outlined,
              caption: state.isSimulation || (t?.currentPowerW ?? 0) > 0
                  ? 'الآن'.tr
                  : 'غير مقاسة في النموذج'.tr),
          MetricCard(
              title: 'إنتاج اليوم'.tr,
              value: state.isSimulation || (t?.dailyEnergyKwh ?? 0) > 0
                  ? '${fmt(t?.dailyEnergyKwh ?? 0)} kWh'
                  : '—',
              icon: Icons.today_outlined),
          MetricCard(
              title: 'إنتاج الشهر'.tr,
              value: state.isSimulation || (t?.monthlyEnergyKwh ?? 0) > 0
                  ? '${fmt(t?.monthlyEnergyKwh ?? 0)} kWh'
                  : '—',
              icon: Icons.calendar_month_outlined),
          MetricCard(
              title: 'قدرة المنظومة'.tr,
              value: '${fmt(device.totalCapacityKw, 2)} kWp',
              icon: Icons.solar_power_outlined,
              caption: '${device.panelCount} لوح'.tr),
        ],
      ),
      SectionTitle('البيئة والتشغيل'.tr),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 210,
        tileHeight: 150,
        children: [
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
          MetricCard(
              title: 'سمت الشمس'.tr,
              value: '${fmt(t?.solarAzimuth ?? 0, 0)}°',
              icon: Icons.explore_outlined,
              color: AppColors.primaryDark),
          MetricCard(
              title: 'ارتفاع الشمس'.tr,
              value: '${fmt(t?.solarElevation ?? 0, 0)}°',
              icon: Icons.wb_sunny_outlined,
              color: AppColors.primaryDark,
              progress: ((t?.solarElevation ?? 0) / 90).clamp(0, 1)),
        ],
      ),
      const SizedBox(height: 24),
    ]);
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard(
      {required this.device, required this.t, required this.online});
  final SolarDevice device;
  final Telemetry? t;
  final bool online;
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: [
            BoxShadow(
                color: AppColors.navy.withValues(alpha: .28),
                blurRadius: 32,
                offset: const Offset(0, 14)),
          ],
        ),
        child: Stack(children: [
          PositionedDirectional(
            top: -70,
            end: -40,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    AppColors.primary.withValues(alpha: .28),
                    Colors.transparent,
                  ])),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((device.deviceName).tr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text('${device.city.tr} • ${device.serialNumber}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12.5)),
                        ]),
                  ),
                  const SizedBox(width: 12),
                  online
                      ? StatusPill.online(onDark: true)
                      : StatusPill.offline(onDark: true),
                ]),
                const SizedBox(height: 8),
                SolarPanelVisual(
                  rotation: t?.rotationAngle ?? 0,
                  tilt: t?.tiltAngle ?? 0,
                  elevation: t?.solarElevation ?? 0,
                  onDark: true,
                  height: 210,
                ),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _AngleChip(
                      label: 'الدوران'.tr,
                      value: '${fmt(t?.rotationAngle ?? 0, 0)}°'),
                  _AngleChip(
                      label: 'الميل'.tr,
                      value: '${fmt(t?.tiltAngle ?? 0, 0)}°'),
                  _AngleChip(label: 'الوضع'.tr, value: device.mode.label),
                  _AngleChip(
                      label: 'آخر تحديث'.tr,
                      value: t == null
                          ? '—'
                          : DateFormat('HH:mm:ss').format(t!.timestamp)),
                ]),
              ],
            ),
          ),
        ]),
      );
}

class _AngleChip extends StatelessWidget {
  const _AngleChip({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: .18)),
        ),
        child: Text('$label: $value',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w700)),
      );
}

class _BatteryCard extends StatelessWidget {
  const _BatteryCard({required this.t, required this.simulation});
  final Telemetry? t;
  final bool simulation;
  @override
  Widget build(BuildContext context) {
    final pct = (t?.batteryPercentage ?? 0).clamp(0, 100).toDouble();
    return AppCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(children: [
            const IconBadge(
                icon: Icons.battery_charging_full_outlined,
                color: AppColors.success),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(simulation ? 'البطارية'.tr : 'فولت اللوح المقاس'.tr,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                        simulation
                            ? 'نسبة الشحن الحالية'.tr
                            : 'قراءة حقيقية من ESP32'.tr,
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
            Text(
                simulation
                    ? '${fmt(pct, 0)}%'
                    : '${fmt(t?.batteryVoltage ?? 0, 2)} V',
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: simulation ? pct / 100 : 0,
              minHeight: 12,
              backgroundColor: context.borderColor,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
                child: _MiniStat(
                    label: 'الجهد'.tr,
                    value: '${fmt(t?.batteryVoltage ?? 0)} V')),
            Expanded(
                child: _MiniStat(
                    label: 'الحالة'.tr,
                    value: !simulation
                        ? 'نسبة الشحن غير مقاسة'.tr
                        : pct >= 80
                            ? 'ممتازة'.tr
                            : pct >= 40
                                ? 'طبيعية'.tr
                                : 'منخفضة'.tr)),
          ]),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}
