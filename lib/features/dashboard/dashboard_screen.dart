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
          icon: Icons.solar_power,
          title: 'لا توجد منظومة بعد',
          message: 'أضف منظومتك الأولى من تبويب الأجهزة لبدء المراقبة والتحكم.');
    }
    return ListView(padding: Responsive.pagePadding(context), children: [
      Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(device.deviceName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text('${device.city} • ${device.serialNumber}',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ])),
        Chip(
          avatar: Icon(Icons.circle,
              size: 10,
              color: device.connected ? AppColors.success : AppColors.danger),
          label: Text(device.connected ? 'متصل' : 'غير متصل'),
        ),
      ]),
      if (state.demoMode)
        const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Card(
                color: Color(0xFFFFF7E6),
                // explicit dark text: readable in dark mode too
                child: Padding(
                    padding: EdgeInsets.all(10),
                    child: Text(
                        'وضع تجريبي Demo: البيانات المعروضة محاكاة وليست قراءات جهاز حقيقي.',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF7C4A03)))))),
      const SizedBox(height: 12),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(children: [
                SolarPanelVisual(
                    rotation: t?.rotationAngle ?? 0,
                    tilt: t?.tiltAngle ?? 0,
                    elevation: t?.solarElevation ?? 0),
                Row(children: [
                      Expanded(child: _Angle(
                          label: 'الدوران',
                          value: '${fmt(t?.rotationAngle ?? 0, 0)}°')),
                      Expanded(child: _Angle(
                          label: 'الميل',
                          value: '${fmt(t?.tiltAngle ?? 0, 0)}°')),
                      Expanded(child: _Angle(
                          label: 'سمت الشمس',
                          value: '${fmt(t?.solarAzimuth ?? 0, 0)}°')),
                      Expanded(child: _Angle(
                          label: 'ارتفاع الشمس',
                          value: '${fmt(t?.solarElevation ?? 0, 0)}°')),
                    ]),
                const SizedBox(height: 8),
                Text(
                    'الوضع الحالي: ${device.mode.label} • آخر تحديث: ${t == null ? '—' : DateFormat('HH:mm:ss').format(t.timestamp)}',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 12)),
              ]))),
      const SectionTitle('الطاقة'),
      GridView.count(
          crossAxisCount: Responsive.metricColumns(context),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: Responsive.metricAspect(context),
          children: [
            MetricCard(
                title: 'القدرة الحالية',
                value: '${fmt(t?.currentPowerW ?? 0, 0)} W',
                icon: Icons.bolt),
            MetricCard(
                title: 'إنتاج اليوم',
                value: '${fmt(t?.dailyEnergyKwh ?? 0)} kWh',
                icon: Icons.today),
            MetricCard(
                title: 'إنتاج الشهر',
                value: '${fmt(t?.monthlyEnergyKwh ?? 0)} kWh',
                icon: Icons.calendar_month),
            MetricCard(
                title: 'قدرة المنظومة',
                value: '${fmt(device.totalCapacityKw, 2)} kWp',
                icon: Icons.solar_power),
          ]),
      const SectionTitle('البطارية والبيئة'),
      GridView.count(
          crossAxisCount: Responsive.metricColumns(context),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: Responsive.metricAspect(context),
          children: [
            MetricCard(
                title: 'نسبة الشحن',
                value: '${fmt(t?.batteryPercentage ?? 0, 0)}%',
                icon: Icons.battery_charging_full,
                color: AppColors.success),
            MetricCard(
                title: 'جهد البطارية',
                value: '${fmt(t?.batteryVoltage ?? 0)} V',
                icon: Icons.electrical_services),
            MetricCard(
                title: 'سرعة الرياح',
                value: '${fmt(t?.windSpeed ?? 0)} m/s',
                icon: Icons.air),
            MetricCard(
                title: 'حرارة صندوق التحكم',
                value: '${fmt(t?.controllerTemperature ?? 0)}°C',
                icon: Icons.thermostat,
                color: AppColors.danger),
          ]),
      const SizedBox(height: 16),
    ]);
  }
}

class _Angle extends StatelessWidget {
  const _Angle({required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(children: [
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
        Text(label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11)),
      ]);
}
