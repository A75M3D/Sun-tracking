import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';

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
      return const EmptyState(
          icon: Icons.solar_power_outlined,
          title: 'لا توجد منظومة بعد',
          message:
              'أضف منظومتك الأولى من تبويب الأجهزة لبدء المراقبة والتحكم.');
    }
    final wide = Responsive.width(context) >= 900;
    final hero = _HeroCard(device: device, t: t, demo: state.demoMode);
    final battery = _BatteryCard(t: t);
    return ListView(padding: Responsive.pagePadding(context), children: [
      PageHeader(
        eyebrow: 'لوحة التحكم',
        title: 'مرحباً، ${state.user?.fullName.split(' ').first ?? ''}',
        subtitle: 'نظرة شاملة على أداء منظومتك الشمسية الآن.',
        trailing: state.demoSession && Responsive.isPhone(context)
            ? const StatusPill(
                label: 'محاكاة Demo', color: AppColors.primaryDark)
            : null,
      ),
      if (state.demoMode) ...[
        const InfoBanner(
          title: 'وضع تجريبي Demo',
          message: 'البيانات المعروضة محاكاة موسومة وليست قراءات جهاز حقيقي.',
        ),
        const SizedBox(height: 16),
      ],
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
      const SectionTitle('الطاقة', subtitle: 'إنتاج المنظومة الحالي والتراكمي'),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 210,
        tileHeight: 150,
        children: [
          MetricCard(
              title: 'القدرة الحالية',
              value: '${fmt(t?.currentPowerW ?? 0, 0)} W',
              icon: Icons.bolt_outlined,
              caption: 'الآن'),
          MetricCard(
              title: 'إنتاج اليوم',
              value: '${fmt(t?.dailyEnergyKwh ?? 0)} kWh',
              icon: Icons.today_outlined),
          MetricCard(
              title: 'إنتاج الشهر',
              value: '${fmt(t?.monthlyEnergyKwh ?? 0)} kWh',
              icon: Icons.calendar_month_outlined),
          MetricCard(
              title: 'قدرة المنظومة',
              value: '${fmt(device.totalCapacityKw, 2)} kWp',
              icon: Icons.solar_power_outlined,
              caption: '${device.panelCount} لوح'),
        ],
      ),
      const SectionTitle('البيئة والتشغيل'),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 210,
        tileHeight: 150,
        children: [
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
          MetricCard(
              title: 'سمت الشمس',
              value: '${fmt(t?.solarAzimuth ?? 0, 0)}°',
              icon: Icons.explore_outlined,
              color: AppColors.primaryDark),
          MetricCard(
              title: 'ارتفاع الشمس',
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
  const _HeroCard({required this.device, required this.t, required this.demo});
  final SolarDevice device;
  final Telemetry? t;
  final bool demo;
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
                          Text(device.deviceName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text('${device.city} • ${device.serialNumber}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12.5)),
                        ]),
                  ),
                  const SizedBox(width: 12),
                  device.connected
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
                      label: 'الدوران',
                      value: '${fmt(t?.rotationAngle ?? 0, 0)}°'),
                  _AngleChip(
                      label: 'الميل', value: '${fmt(t?.tiltAngle ?? 0, 0)}°'),
                  _AngleChip(label: 'الوضع', value: device.mode.label),
                  _AngleChip(
                      label: 'آخر تحديث',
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
  const _BatteryCard({required this.t});
  final Telemetry? t;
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
                    Text('البطارية',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text('نسبة الشحن الحالية',
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
            Text('${fmt(pct, 0)}%',
                style:
                    const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pct / 100,
              minHeight: 12,
              backgroundColor: context.borderColor,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(
                child: _MiniStat(
                    label: 'الجهد', value: '${fmt(t?.batteryVoltage ?? 0)} V')),
            Expanded(
                child: _MiniStat(
                    label: 'الحالة',
                    value: pct >= 80
                        ? 'ممتازة'
                        : pct >= 40
                            ? 'طبيعية'
                            : 'منخفضة')),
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
