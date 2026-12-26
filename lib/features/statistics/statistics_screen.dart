import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final demo = context.watch<AppState>().demoMode;
    if (!demo) {
      return const EmptyState(
          icon: Icons.bar_chart,
          title: 'لا سجل إنتاج حقيقي بعد',
          message:
              'ستظهر الرسوم هنا بعد ربط جهاز حقيقي ووصول قراءات Telemetry إلى Firestore.');
    }
    // Demo series only; real history comes from Firestore deviceTelemetry.
    final today = List.generate(
        13, (i) => FlSpot(i.toDouble(), max(0, sin(i / 12 * pi)) * 4.2));
    final yesterday = List.generate(
        13, (i) => FlSpot(i.toDouble(), max(0, sin(i / 12 * pi)) * 3.7));
    final week = [18.2, 20.4, 16.9, 21.1, 19.8, 22.3, 18.5];
    final lineCard = Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
                height: Responsive.isPhone(context) ? 220 : 300,
                child: LineChart(LineChartData(
                  gridData: const FlGridData(show: true),
                  titlesData: const FlTitlesData(
                      topTitles: AxisTitles(), rightTitles: AxisTitles()),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                        spots: today,
                        isCurved: true,
                        color: AppColors.primary,
                        barWidth: 3,
                        belowBarData: BarAreaData(
                            show: true,
                            color: AppColors.primary.withValues(alpha: .18))),
                    LineChartBarData(
                        spots: yesterday,
                        isCurved: true,
                        color: AppColors.navy,
                        barWidth: 2,
                        dashArray: [6, 4]),
                  ],
                )))));
    final barCard = Card(
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
                height: Responsive.isPhone(context) ? 200 : 300,
                child: BarChart(BarChartData(
                  gridData: const FlGridData(show: true),
                  titlesData: const FlTitlesData(
                      topTitles: AxisTitles(), rightTitles: AxisTitles()),
                  borderData: FlBorderData(show: false),
                  barGroups: [
                    for (var i = 0; i < week.length; i++)
                      BarChartGroupData(x: i, barRods: [
                        BarChartRodData(
                            toY: week[i],
                            color: AppColors.primary,
                            width: 18,
                            borderRadius: BorderRadius.circular(6))
                      ])
                  ],
                )))));
    return ListView(padding: Responsive.pagePadding(context), children: [
      if (demo)
        const Card(
            color: Color(0xFFFFF7E6),
                // explicit dark text: readable in dark mode too
            child: Padding(
                padding: EdgeInsets.all(10),
                child: Text(
                    'رسوم تجريبية (Demo) حتى ربط جهاز حقيقي وسجل Firestore.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF7C4A03))))),
      if (Responsive.isDesktop(context))
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Column(children: [
            const SectionTitle('إنتاج اليوم مقابل أمس (kW)'),
            lineCard,
          ])),
          const SizedBox(width: 16),
          Expanded(
              child: Column(children: [
            const SectionTitle('إنتاج الأسبوع (kWh)'),
            barCard,
          ])),
        ])
      else ...[
        const SectionTitle('إنتاج اليوم مقابل أمس (kW)'),
        lineCard,
        const SectionTitle('إنتاج الأسبوع (kWh)'),
        barCard,
      ],
      const SectionTitle('ملخص الشهر'),
      GridView.count(
          crossAxisCount: Responsive.metricColumns(context),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: Responsive.metricAspect(context),
          children: const [
            MetricCard(
                title: 'إنتاج الشهر',
                value: '412.6 kWh',
                icon: Icons.calendar_month),
            MetricCard(
                title: 'أعلى إنتاج يومي',
                value: '22.3 kWh',
                icon: Icons.trending_up),
            MetricCard(
                title: 'ساعات التتبع', value: '286 ساعة', icon: Icons.schedule),
            MetricCard(
                title: 'مرات حماية الرياح', value: '4 مرات', icon: Icons.air),
          ]),
    ]);
  }
}

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final alerts = context.watch<AppState>().alerts;
    if (alerts.isEmpty)
      return const EmptyState(
          icon: Icons.check_circle_outline,
          title: 'لا تنبيهات',
          message: 'كل شيء يعمل بصورة طبيعية.');
    return ListView.builder(
        padding: Responsive.pagePadding(context),
        itemCount: alerts.length,
        itemBuilder: (_, i) {
          final a = alerts[i];
          final color = switch (a.severity) {
            'critical' => AppColors.danger,
            'warning' => AppColors.primary,
            _ => AppColors.success
          };
          return Card(
              child: ListTile(
            leading: Icon(Icons.warning_amber, color: color, size: 30),
            title: Text(a.description),
            subtitle: Text(
                '${switch (a.severity) { 'critical' => 'حرج', 'warning' => 'تحذير', _ => 'معلومة' }} • ${a.createdAt.day}/${a.createdAt.month} ${a.createdAt.hour}:${a.createdAt.minute.toString().padLeft(2, '0')}'),
          ));
        });
  }
}
