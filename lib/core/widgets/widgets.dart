import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 84});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppColors.primary, Color(0xFFD97706)]),
          borderRadius: BorderRadius.circular(size * .28),
          boxShadow: [
            BoxShadow(
                color: AppColors.primary.withValues(alpha: .4),
                blurRadius: 24,
                offset: const Offset(0, 10))
          ],
        ),
        child:
            Icon(Icons.wb_sunny_rounded, size: size * .58, color: Colors.white),
      );
}

class MetricCard extends StatelessWidget {
  const MetricCard(
      {super.key,
      required this.title,
      required this.value,
      required this.icon,
      this.color});
  final String title, value;
  final IconData icon;
  final Color? color;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child:
              Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
            Icon(icon, color: color ?? AppColors.primary),
            const SizedBox(height: 6),
            FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(value,
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.bold))),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12)),
          ]),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Container(width: 4, height: 20, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold))),
        ]),
      );
}

/// Isometric-style solar panel visual driven by rotation/tilt angles.
class SolarPanelVisual extends StatelessWidget {
  const SolarPanelVisual(
      {super.key,
      required this.rotation,
      required this.tilt,
      required this.elevation});
  final double rotation, tilt, elevation;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => SizedBox(
            height: (c.maxWidth * 0.45).clamp(170.0, 260.0),
        child: CustomPaint(
                painter: _PanelPainter(rotation, tilt, elevation),
                size: Size.infinite)),
      );
}

class _PanelPainter extends CustomPainter {
  _PanelPainter(this.rotation, this.tilt, this.elevation);
  final double rotation, tilt, elevation;
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, groundY = size.height - 28;
    final sunPaint = Paint()..color = AppColors.primary;
    final sunX = cx + sin(rotation * pi / 180) * size.width * .36;
    final sunY = 34 + (1 - (elevation / 90).clamp(0.0, 1.0)) * 50;
    canvas.drawCircle(Offset(sunX, sunY), 17, sunPaint);
    canvas.drawCircle(Offset(sunX, sunY), 26,
        Paint()..color = AppColors.primary.withValues(alpha: .18));
    final ground = Paint()
      ..color = AppColors.navy.withValues(alpha: .18)
      ..strokeWidth = 3;
    canvas.drawLine(
        Offset(20, groundY), Offset(size.width - 20, groundY), ground);
    final post = Paint()
      ..color = AppColors.navy
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, groundY), Offset(cx, groundY - 62), post);
    final double w = (size.width * .58).clamp(180.0, 560.0), h = 74.0;
    final double skew = sin(rotation * pi / 180) * 26;
    final double lift = (tilt / 60) * 34;
    final top = groundY - 62 - h / 2;
    final panel = Path()
      ..moveTo(cx - w / 2 + skew, top + lift)
      ..lineTo(cx + w / 2 + skew, top)
      ..lineTo(cx + w / 2 - skew, top + h - lift)
      ..lineTo(cx - w / 2 - skew, top + h)
      ..close();
    canvas.drawPath(panel, Paint()..color = const Color(0xFF1D4ED8));
    canvas.drawPath(
        panel,
        Paint()
          ..color = Colors.white.withValues(alpha: .55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: .35)
      ..strokeWidth = 1.4;
    for (var i = 1; i < 6; i++) {
      final t = i / 6;
      canvas.drawLine(
          Offset(cx - w / 2 + w * t + skew * (1 - 2 * t), top + lift * (1 - t)),
          Offset(cx - w / 2 + w * t - skew * (1 - 2 * t), top + h - lift * t),
          grid);
    }
    for (var i = 1; i < 3; i++) {
      final t = i / 3;
      canvas.drawLine(
          Offset(
              cx - w / 2 + skew * (1 - 2 * t), top + lift + (h - 2 * lift) * t),
          Offset(cx + w / 2 + skew * (1 - 2 * t), top + (h - 2 * lift) * t),
          grid);
    }
  }

  @override
  bool shouldRepaint(_PanelPainter old) =>
      old.rotation != rotation ||
      old.tilt != tilt ||
      old.elevation != elevation;
}

Future<bool> confirmAction(
        BuildContext context, String title, String message) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('تأكيد')),
        ],
      ),
    ) ??
    false;


class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key, required this.icon, required this.title, this.message});
  final IconData icon;
  final String title;
  final String? message;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: .14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 42, color: const Color(0xFFD97706)),
            ),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.5)),
            ],
          ]),
        ),
      );
}
