import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final demo = context.watch<AppState>().demoMode;
    // Demo series only; real history comes from Firestore deviceTelemetry.
    final today = List.generate(
        13, (i) => FlSpot(i.toDouble(), max(0, sin(i / 12 * pi)) * 4.2));
    final yesterday = List.generate(
        13, (i) => FlSpot(i.toDouble(), max(0, sin(i / 12 * pi)) * 3.7));
    final week = [18.2, 20.4, 16.9, 21.1, 19.8, 22.3, 18.5];
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (demo)
        const Card(
            color: Color(0xFFFFF7E6),
            child: Padding(
                padding: EdgeInsets.all(10),
                child: Text(
                    'رسوم تجريبية (Demo) حتى ربط جهاز حقيقي وسجل Firestore.',
                    style: TextStyle(fontSize: 12)))),
      const SectionTitle('إنتاج اليوم مقابل أمس (kW)'),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                  height: 220,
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
                  ))))),
      const SectionTitle('إنتاج الأسبوع (kWh)'),
      Card(
          child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                  height: 200,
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
                  ))))),
      const SectionTitle('ملخص الشهر'),
      GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.55,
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
      return const Center(
          child: Text('لا تنبيهات. كل شيء يعمل بصورة طبيعية ✅'));
    return ListView.builder(
        padding: const EdgeInsets.all(16),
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
            subtitle: Text('${a.type} • ${a.severity} • ${a.status}'),
          ));
        });
  }
}
