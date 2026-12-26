import 'package:flutter/material.dart';

/// Breakpoints: phone < 600, tablet 600–1023, desktop >= 1024.
class Responsive {
  static double width(BuildContext context) =>
      MediaQuery.sizeOf(context).width;
  static bool isPhone(BuildContext context) => width(context) < 600;
  static bool isTablet(BuildContext context) =>
      width(context) >= 600 && width(context) < 1024;
  static bool isDesktop(BuildContext context) => width(context) >= 1024;

  /// Metric-card columns per breakpoint.
  static int metricColumns(BuildContext context) =>
      isPhone(context) ? 2 : 4;

  /// Control-button columns per breakpoint.
  static int controlColumns(BuildContext context) =>
      isDesktop(context) ? 4 : 2;

  static double metricAspect(BuildContext context) =>
      isPhone(context) ? 1.15 : (isTablet(context) ? 1.2 : 1.55);

  static EdgeInsets pagePadding(BuildContext context) => EdgeInsets.all(
      isPhone(context) ? 16 : (isTablet(context) ? 24 : 32));
}

/// Centers page content and caps its width on large screens so lines,
/// cards and charts never stretch across a whole desktop monitor.
class ResponsivePage extends StatelessWidget {
  const ResponsivePage({super.key, required this.child, this.maxWidth = 1240});
  final Widget child;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}
