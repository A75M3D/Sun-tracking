import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';

const _days = [
  'السبت',
  'الأحد',
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة'
];

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final demo = context.watch<AppState>().demoMode;
    if (!demo) {
      return const EmptyState(
          icon: Icons.bar_chart_outlined,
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
    final muted = context.mutedColor;
    final gridColor = context.borderColor;

    AxisTitles leftTitles(String unit) => AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 44,
            getTitlesWidget: (v, meta) => Text('${v.toStringAsFixed(0)} $unit',
                style: TextStyle(color: muted, fontSize: 10.5)),
          ),
        );
    const noTitles = AxisTitles(sideTitles: SideTitles(showTitles: false));

    final lineCard = _ChartCard(
      title: 'إنتاج اليوم مقابل أمس',
      subtitle: 'القدرة بالكيلوواط على مدار اليوم (محاكاة)',
      legend: const [
        (AppColors.primary, 'اليوم'),
        (AppColors.navySoft, 'أمس'),
      ],
      height: Responsive.isPhone(context) ? 240 : 300,
      chart: LineChart(LineChartData(
        minY: 0,
        maxY: 5,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: gridColor, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: noTitles,
          rightTitles: noTitles,
          leftTitles: leftTitles('kW'),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 3,
              reservedSize: 28,
              getTitlesWidget: (v, meta) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${6 + v.toInt()}:00',
                    style: TextStyle(color: muted, fontSize: 10.5)),
              ),
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.navy,
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  '${s.y.toStringAsFixed(2)} kW',
                  const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800),
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: today,
            isCurved: true,
            curveSmoothness: .35,
            color: AppColors.primary,
            barWidth: 3.2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.primary.withValues(alpha: .32),
                  AppColors.primary.withValues(alpha: .02),
                ],
              ),
            ),
          ),
          LineChartBarData(
            spots: yesterday,
            isCurved: true,
            curveSmoothness: .35,
            color: AppColors.navySoft,
            barWidth: 2.2,
            dashArray: [6, 4],
            dotData: const FlDotData(show: false),
          ),
        ],
      )),
    );

    final maxWeek = week.reduce(max);
    final barCard = _ChartCard(
      title: 'إنتاج الأسبوع',
      subtitle: 'الطاقة اليومية بالكيلوواط ساعة (محاكاة)',
      legend: const [(AppColors.primary, 'kWh / يوم')],
      height: Responsive.isPhone(context) ? 240 : 300,
      chart: BarChart(BarChartData(
        maxY: 26,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 5,
          getDrawingHorizontalLine: (_) =>
              FlLine(color: gridColor, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          topTitles: noTitles,
          rightTitles: noTitles,
          leftTitles: leftTitles(''),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (v, meta) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_days[v.toInt() % 7],
                    style: TextStyle(color: muted, fontSize: 10.5)),
              ),
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => AppColors.navy,
            getTooltipItem: (group, _, rod, __) => BarTooltipItem(
              '${rod.toY.toStringAsFixed(1)} kWh',
              const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < week.length; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                toY: week[i],
                width: Responsive.isPhone(context) ? 16 : 22,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(8)),
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: week[i] == maxWeek
                      ? [AppColors.primaryDark, const Color(0xFFFBBF24)]
                      : [
                          AppColors.primary.withValues(alpha: .55),
                          AppColors.primary.withValues(alpha: .9),
                        ],
                ),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: 26,
                  color: gridColor.withValues(alpha: .45),
                ),
              )
            ])
        ],
      )),
    );

    return ListView(padding: Responsive.pagePadding(context), children: [
      const PageHeader(
        eyebrow: 'الإحصائيات',
        title: 'أداء الإنتاج',
        subtitle: 'تحليل إنتاج الطاقة عبر اليوم والأسبوع والشهر.',
      ),
      const InfoBanner(
        title: 'رسوم تجريبية (Demo)',
        message: 'حتى ربط جهاز حقيقي وسجل Firestore.',
      ),
      const SizedBox(height: 16),
      AdaptiveGrid(
        phoneColumns: 2,
        minTileWidth: 210,
        tileHeight: 150,
        children: const [
          MetricCard(
              title: 'إنتاج الشهر',
              value: '412.6 kWh',
              icon: Icons.calendar_month_outlined),
          MetricCard(
              title: 'أعلى إنتاج يومي',
              value: '22.3 kWh',
              icon: Icons.trending_up_outlined,
              color: AppColors.success),
          MetricCard(
              title: 'ساعات التتبع',
              value: '286 ساعة',
              icon: Icons.schedule_outlined,
              color: AppColors.info),
          MetricCard(
              title: 'مرات حماية الرياح',
              value: '4 مرات',
              icon: Icons.air,
              color: AppColors.danger),
        ],
      ),
      const SizedBox(height: 16),
      if (Responsive.isDesktop(context))
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: lineCard),
          const SizedBox(width: 16),
          Expanded(child: barCard),
        ])
      else ...[
        lineCard,
        const SizedBox(height: 16),
        barCard,
      ],
      const SizedBox(height: 24),
    ]);
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.legend,
    required this.height,
    required this.chart,
  });
  final String title, subtitle;
  final List<(Color, String)> legend;
  final double height;
  final Widget chart;
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    Text(subtitle,
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
            ),
            Wrap(spacing: 12, children: [
              for (final (color, label) in legend)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                      width: 10,
                      height: 10,
                      decoration:
                          BoxDecoration(color: color, shape: BoxShape.circle)),
                  const SizedBox(width: 5),
                  Text(label, style: Theme.of(context).textTheme.labelMedium),
                ]),
            ]),
          ]),
          const SizedBox(height: 18),
          SizedBox(height: height, child: chart),
        ]),
      );
}

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final alerts = context.watch<AppState>().alerts;
    if (alerts.isEmpty) {
      return const EmptyState(
          icon: Icons.check_circle_outline,
          title: 'لا تنبيهات',
          message: 'كل شيء يعمل بصورة طبيعية.');
    }
    return ListView(
      padding: Responsive.pagePadding(context),
      children: [
        const PageHeader(
          eyebrow: 'التنبيهات',
          title: 'تنبيهات المنظومة',
          subtitle: 'أحدث الأحداث والتحذيرات من أجهزتك.',
        ),
        for (final a in alerts) ...[
          Builder(builder: (context) {
            final (color, icon, label) = switch (a.severity) {
              'critical' => (AppColors.danger, Icons.error_outline, 'حرج'),
              'warning' => (
                  AppColors.primaryDark,
                  Icons.warning_amber_outlined,
                  'تحذير'
                ),
              _ => (AppColors.info, Icons.info_outline, 'معلومة'),
            };
            return AppCard(
              padding: const EdgeInsets.all(16),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                IconBadge(icon: icon, color: color, size: 46),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(a.description,
                            style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(DateFormat('yyyy-MM-dd HH:mm').format(a.createdAt),
                            style: Theme.of(context).textTheme.bodySmall),
                      ]),
                ),
                const SizedBox(width: 10),
                StatusPill(label: label, color: color),
              ]),
            );
          }),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
