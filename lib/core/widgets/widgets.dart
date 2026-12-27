import 'dart:math';

import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import '../l10n.dart';

/// Sun-Tracking-ST sun mark in a navy rounded square with an orange ring.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 84, this.onDark = false});
  final double size;
  final bool onDark;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [Color(0xFF1E4066), AppColors.navy, AppColors.navyDeep],
          ),
          borderRadius: BorderRadius.circular(size * .28),
          border: Border.all(
              color: AppColors.primary.withValues(alpha: .55),
              width: max(1, size * .02)),
          boxShadow: [
            BoxShadow(
                color: AppColors.navy.withValues(alpha: .35),
                blurRadius: size * .3,
                offset: Offset(0, size * .12))
          ],
        ),
        child: CustomPaint(painter: _SunPainter(), size: Size.square(size)),
      );
}

class _SunPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ray = Paint()
      ..color = AppColors.primary
      ..strokeWidth = size.width * .065
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, size.width * .30,
        Paint()..color = AppColors.primary.withValues(alpha: .16));
    canvas.drawCircle(
        center,
        size.width * .165,
        Paint()
          ..shader = AppColors.orangeGradient.createShader(
              Rect.fromCircle(center: center, radius: size.width * .17),
              textDirection: TextDirection.rtl));
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4 + pi / 8;
      final dir = Offset(cos(a), sin(a));
      canvas.drawLine(center + dir * size.width * .245,
          center + dir * size.width * .345, ray);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.onDark = false, this.compact = false});
  final bool onDark, compact;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        BrandLogo(size: compact ? 38 : 52, onDark: onDark),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(compact ? 'Sun-Tracking-ST' : 'Sun-Tracking-ST',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: onDark ? Colors.white : null,
                      fontSize: compact ? 15.5 : 21,
                      fontWeight: FontWeight.w800,
                      height: 1.2)),
              Text(
                  compact
                      ? 'Sun-Tracking-ST'.tr
                      : 'نظام ذكي لتتبع الشمس: يحرّك الألواح مع الشمس لطاقة مستمرة، مع مراقبة وتحكم لحظي.'
                          .tr,
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: onDark
                          ? const Color(0xFFFBBF24)
                          : AppColors.primaryDark,
                      fontSize: 9.5,
                      letterSpacing: 1.6,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ]);
}

/// Standard surface card: white, hairline border, soft shadow.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.color,
    this.borderColor,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color, borderColor;
  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.cardColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: borderColor ?? context.borderColor),
        boxShadow: context.cardShadow,
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: content,
      ),
    );
  }
}

/// Page heading: eyebrow + title + subtitle + optional trailing action.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.trailing,
  });
  final String title;
  final String? subtitle, eyebrow;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (eyebrow != null) ...[
                Text(eyebrow!,
                    style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .4)),
                const SizedBox(height: 4),
              ],
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: context.mutedColor)),
              ],
            ]),
          ),
          if (trailing != null) ...[const SizedBox(width: 16), trailing!],
        ]),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing, this.subtitle});
  final String text;
  final String? subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 14),
        child: Row(children: [
          Container(
            width: 5,
            height: 24,
            decoration: BoxDecoration(
                gradient: AppColors.orangeGradient,
                borderRadius: BorderRadius.circular(99)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge),
              if (subtitle != null)
                Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, this.color, this.size = 44});
  final IconData icon;
  final Color? color;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primaryDark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: context.isDark ? .22 : .12),
        borderRadius: BorderRadius.circular(size * .32),
      ),
      child: Icon(icon, color: c, size: size * .52),
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.color,
    this.caption,
    this.progress,
  });
  final String title, value;
  final IconData icon;
  final Color? color;
  final String? caption;
  final double? progress;
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              IconBadge(icon: icon, color: color, size: 40),
              const Spacer(),
              if (caption != null)
                Flexible(
                  child: Text(caption!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall),
                ),
            ]),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(value,
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: 23, fontWeight: FontWeight.w800, height: 1.15)),
            ),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall),
            if (progress != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress!.clamp(0, 1),
                  minHeight: 6,
                  backgroundColor: context.borderColor,
                  color: color ?? AppColors.primary,
                ),
              ),
            ],
          ],
        ),
      );
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.onDark = false,
  });
  final String label;
  final Color color;
  final IconData? icon;
  final bool onDark;
  factory StatusPill.online({bool onDark = false}) =>
      StatusPill(label: 'متصل'.tr, color: AppColors.success, onDark: onDark);
  factory StatusPill.offline({bool onDark = false}) =>
      StatusPill(label: 'غير متصل'.tr, color: AppColors.danger, onDark: onDark);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: onDark
              ? Colors.white.withValues(alpha: .14)
              : color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: onDark
                  ? Colors.white.withValues(alpha: .25)
                  : color.withValues(alpha: .35)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: onDark ? Colors.white : color,
                    fontSize: 12,
                    fontWeight: FontWeight.w800)),
          ),
        ]),
      );
}

/// Clear simulation / info banner — demo data is never disguised.
class InfoBanner extends StatelessWidget {
  const InfoBanner({
    super.key,
    required this.message,
    this.icon = Icons.science_outlined,
    this.color = AppColors.primaryDark,
    this.title,
  });
  final String message;
  final String? title;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: context.isDark ? .18 : .10),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: color.withValues(alpha: .35)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (title != null)
                Text(title!,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5)),
              Text(message,
                  style: TextStyle(
                      color: context.isDark
                          ? const Color(0xFFF3D9A8)
                          : const Color(0xFF7C4A03),
                      fontSize: 12.5,
                      height: 1.55,
                      fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
      );
}

/// Distinguishes simulated data from live ESP32 telemetry, with the
/// last-update time and connection state. Never disguises one as other.
class LiveDataBanner extends StatelessWidget {
  const LiveDataBanner({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    if (state.isSimulation) {
      return InfoBanner(
        title: 'وضع المحاكاة (Demo)'.tr,
        message:
            'البيانات المعروضة محاكاة موسومة وليست قراءات جهاز حقيقي، والأوامر لا تصل إلى أي جهاز.'
                .tr,
      );
    }
    final error = state.liveDataError;
    if (error != null) {
      return InfoBanner(
        title: 'تعذر قراءة البيانات الحية'.tr,
        message: error,
        icon: Icons.cloud_off_outlined,
        color: AppColors.danger,
      );
    }
    final last = state.lastLiveUpdate;
    if (!state.hasLiveTelemetry || last == null) {
      return InfoBanner(
        title: 'بانتظار بيانات الجهاز الحية'.tr,
        message: state.selectedDeviceOnline
            ? 'الجهاز متصل؛ ستظهر أول قراءة حقيقية من ESP32 خلال دقيقة.'.tr
            : 'لا قراءات حقيقية بعد. شغّل ESP32 ووصّله بالواي فاي، وستظهر قراءاته هنا من السحابة.'
                .tr,
        icon: Icons.sensors_outlined,
        color: AppColors.info,
      );
    }
    final local = last.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp =
        '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
    return InfoBanner(
      title: 'بيانات حية من الجهاز'.tr,
      message:
          '${'آخر تحديث'.tr}: $stamp • ${state.selectedDeviceOnline ? 'الجهاز متصل'.tr : 'الجهاز غير متصل حاليًا — هذه آخر قراءة وصلت'.tr}',
      icon: Icons.sensors,
      color: AppColors.success,
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String? message, actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: .13),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: .3)),
                ),
                child: Icon(icon, size: 44, color: AppColors.primaryDark),
              ),
              const SizedBox(height: 20),
              Text(title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge),
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(message!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: context.mutedColor)),
              ],
              if (actionLabel != null && onAction != null) ...[
                SizedBox(height: 20),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ]),
          ),
        ),
      );
}

class LoadingState extends StatelessWidget {
  LoadingState({super.key, String? message})
      : message = message ?? 'جارٍ التحميل…'.tr;
  final String message;
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(message, style: Theme.of(context).textTheme.bodyMedium),
        ]),
      );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'حدث خطأ'.tr,
        message: message,
        actionLabel: onRetry == null ? null : 'إعادة المحاولة'.tr,
        onAction: onRetry,
      );
}

class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });
  final IconData icon;
  final String label, value;
  final Color? valueColor;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
          IconBadge(icon: icon, size: 38),
          const SizedBox(width: 12),
          Expanded(
              child: Text(label,
                  style: TextStyle(color: context.mutedColor, fontSize: 13.5))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: valueColor)),
          ),
        ]),
      );
}

Future<bool> confirmAction(BuildContext context, String title, String message,
        {String? confirmLabel, bool danger = false}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(danger ? Icons.warning_amber_rounded : Icons.help_outline,
            color: danger ? AppColors.danger : AppColors.primaryDark, size: 36),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(message, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text('إلغاء'.tr)),
          FilledButton(
              style: danger
                  ? FilledButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      foregroundColor: Colors.white)
                  : null,
              onPressed: () => Navigator.pop(c, true),
              child: Text(confirmLabel ?? 'تأكيد'.tr)),
        ],
      ),
    ) ??
    false;

void showAppSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(children: [
      Icon(error ? Icons.error_outline : Icons.check_circle_outline,
          color: error ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC),
          size: 20),
      const SizedBox(width: 10),
      Expanded(child: Text(message)),
    ]),
  ));
}

/// Solar tracker visual: sun arc, glowing sun, gradient panel with cell
/// grid, mast and ground shadow. Driven by live rotation/tilt/elevation.
class SolarPanelVisual extends StatelessWidget {
  const SolarPanelVisual({
    super.key,
    required this.rotation,
    required this.tilt,
    required this.elevation,
    this.onDark = false,
    this.height,
  });
  final double rotation, tilt, elevation;
  final bool onDark;
  final double? height;
  @override
  Widget build(BuildContext context) {
    if (height != null) {
      return SizedBox(
        height: height,
        child: CustomPaint(
          painter: _PanelPainter(rotation, tilt, elevation, onDark),
          size: Size.infinite,
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, c) => SizedBox(
        height: (c.maxWidth * 0.42).clamp(180.0, 280.0),
        child: CustomPaint(
          painter: _PanelPainter(rotation, tilt, elevation, onDark),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _PanelPainter extends CustomPainter {
  _PanelPainter(this.rotation, this.tilt, this.elevation, this.onDark);
  final double rotation, tilt, elevation;
  final bool onDark;
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final groundY = size.height - 26;
    final arcRect = Rect.fromCenter(
        center: Offset(cx, groundY - 10),
        width: size.width * .86,
        height: size.height * 1.55);
    final arcPaint = Paint()
      ..color = (onDark ? Colors.white : AppColors.navy).withValues(alpha: .22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    // Dashed sun-path arc.
    const dash = 7.0, gap = 6.0;
    var start = pi;
    while (start < 2 * pi) {
      final sweep = dash / (arcRect.width / 2);
      canvas.drawArc(arcRect, start, sweep, false, arcPaint);
      start += (dash + gap) / (arcRect.width / 2);
    }
    final t = ((rotation % 360) / 360).clamp(0.0, 1.0);
    final ang = pi + t * pi;
    final sunPos = Offset(
      cx + cos(ang) * arcRect.width / 2,
      (groundY - 10) + sin(ang) * arcRect.height / 2,
    );
    final clampedSun = Offset(sunPos.dx.clamp(26.0, size.width - 26),
        sunPos.dy.clamp(30.0, groundY - 90));
    // Sun glow + core + rays.
    canvas.drawCircle(clampedSun, 34,
        Paint()..color = AppColors.primary.withValues(alpha: .20));
    canvas.drawCircle(clampedSun, 23,
        Paint()..color = AppColors.primary.withValues(alpha: .28));
    canvas.drawCircle(
        clampedSun,
        15,
        Paint()
          ..shader = AppColors.orangeGradient.createShader(
              Rect.fromCircle(center: clampedSun, radius: 15),
              textDirection: TextDirection.rtl));
    final ray = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4;
      final d = Offset(cos(a), sin(a));
      canvas.drawLine(clampedSun + d * 20, clampedSun + d * 27, ray);
    }
    // Ground + shadow.
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(cx, groundY + 6),
            width: size.width * .52,
            height: 16),
        Paint()
          ..color = (onDark ? Colors.black : AppColors.navy)
              .withValues(alpha: onDark ? .4 : .12));
    canvas.drawLine(
        Offset(16, groundY),
        Offset(size.width - 16, groundY),
        Paint()
          ..color =
              (onDark ? Colors.white : AppColors.navy).withValues(alpha: .25)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round);
    // Mast + cross arm.
    final mast = Paint()
      ..color = onDark ? const Color(0xFFD7E3F2) : AppColors.navy
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    final pivotY = groundY - 66;
    canvas.drawLine(Offset(cx, groundY), Offset(cx, pivotY), mast);
    canvas.drawLine(Offset(cx - 34, groundY), Offset(cx, groundY - 26),
        mast..strokeWidth = 5);
    canvas.drawLine(Offset(cx + 34, groundY), Offset(cx, groundY - 26),
        mast..strokeWidth = 5);
    // Panel (parallelogram skewed by rotation, lifted by tilt).
    final w = (size.width * .60).clamp(190.0, 580.0);
    const h = 82.0;
    final skew = sin(rotation * pi / 180) * 30;
    final lift = (tilt.clamp(0, 60) / 60) * 36;
    final top = pivotY - h / 2;
    final panel = Path()
      ..moveTo(cx - w / 2 + skew, top + lift)
      ..lineTo(cx + w / 2 + skew, top)
      ..lineTo(cx + w / 2 - skew, top + h - lift)
      ..lineTo(cx - w / 2 - skew, top + h)
      ..close();
    canvas.drawPath(panel.shift(const Offset(0, 7)),
        Paint()..color = Colors.black.withValues(alpha: .22));
    canvas.drawPath(
        panel,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2E6BD8), Color(0xFF17457F), Color(0xFF10243A)],
          ).createShader(panel.getBounds()));
    // Cell grid.
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: .38)
      ..strokeWidth = 1.3;
    for (var i = 1; i < 8; i++) {
      final f = i / 8;
      canvas.drawLine(
          Offset(cx - w / 2 + w * f + skew * (1 - 2 * f), top + lift * (1 - f)),
          Offset(cx - w / 2 + w * f - skew * (1 - 2 * f), top + h - lift * f),
          grid);
    }
    for (var i = 1; i < 4; i++) {
      final f = i / 4;
      canvas.drawLine(
          Offset(
              cx - w / 2 + skew * (1 - 2 * f), top + lift + (h - 2 * lift) * f),
          Offset(cx + w / 2 + skew * (1 - 2 * f), top + (h - 2 * lift) * f),
          grid);
    }
    // Frame + glass shine.
    canvas.drawPath(
        panel,
        Paint()
          ..color = onDark ? Colors.white70 : const Color(0xFFB9C9DB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4);
    canvas.save();
    canvas.clipPath(panel);
    final shine = Path()
      ..moveTo(cx - w * .28, top + h)
      ..lineTo(cx - w * .02, top - 6)
      ..lineTo(cx + w * .14, top - 6)
      ..lineTo(cx - w * .12, top + h)
      ..close();
    canvas.drawPath(
        shine, Paint()..color = Colors.white.withValues(alpha: .14));
    canvas.restore();
    canvas.drawCircle(
        Offset(cx, pivotY), 7, Paint()..color = AppColors.primary);
  }

  @override
  bool shouldRepaint(_PanelPainter old) =>
      old.rotation != rotation ||
      old.tilt != tilt ||
      old.elevation != elevation ||
      old.onDark != onDark;
}

/// Clear language (عربي/English) + dark-mode toggles, persisted in AppState.
class LanguageThemeToggle extends StatelessWidget {
  const LanguageThemeToggle({super.key, this.onDark = false});
  final bool onDark;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final fg = onDark ? Colors.white : null;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      TextButton(
        onPressed: state.toggleLocale,
        style: TextButton.styleFrom(foregroundColor: fg),
        child: Text(state.isEnglish ? 'عربي' : 'English',
            style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      IconButton(
        tooltip: context.isDark ? 'Light mode' : 'الوضع الداكن'.tr,
        color: fg,
        icon: Icon(context.isDark
            ? Icons.light_mode_outlined
            : Icons.dark_mode_outlined),
        onPressed: () => state.toggleDark(context.isDark),
      ),
    ]);
  }
}
