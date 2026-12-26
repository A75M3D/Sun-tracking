import 'package:flutter/material.dart';

/// Breakpoints: phone < 600, tablet 600–1023, desktop >= 1024.
class Responsive {
  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;
  static bool isPhone(BuildContext context) => width(context) < 600;
  static bool isTablet(BuildContext context) =>
      width(context) >= 600 && width(context) < 1024;
  static bool isDesktop(BuildContext context) => width(context) >= 1024;

  static int columnsFor(double w, {double minTile = 240, int max = 4}) =>
      (w / minTile).floor().clamp(1, max);

  static int metricColumns(BuildContext context) => isPhone(context) ? 2 : 4;
  static int controlColumns(BuildContext context) => isDesktop(context) ? 4 : 2;
  static double metricAspect(BuildContext context) =>
      isPhone(context) ? 1.02 : (isTablet(context) ? 1.25 : 1.5);

  static EdgeInsets pagePadding(BuildContext context) => EdgeInsets.symmetric(
        horizontal: isPhone(context) ? 16 : (isTablet(context) ? 24 : 32),
        vertical: isPhone(context) ? 16 : 24,
      );
}

/// Centers page content and caps width on large screens.
class ResponsivePage extends StatelessWidget {
  const ResponsivePage({super.key, required this.child, this.maxWidth = 1280});
  final Widget child;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );
}

/// Grid that adapts column count to available width (no fixed aspect
/// surprises): tiles get a fixed main-axis extent.
class AdaptiveGrid extends StatelessWidget {
  const AdaptiveGrid({
    super.key,
    required this.children,
    this.minTileWidth = 230,
    this.tileHeight = 132,
    this.maxColumns = 4,
    this.spacing = 16,
    this.phoneColumns,
  });
  final List<Widget> children;
  final double minTileWidth, tileHeight, spacing;
  final int maxColumns;
  final int? phoneColumns;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        var cols = Responsive.columnsFor(c.maxWidth,
            minTile: minTileWidth, max: maxColumns);
        if (c.maxWidth < 600 && phoneColumns != null) cols = phoneColumns!;
        final tileWidth = (c.maxWidth - spacing * (cols - 1)) / cols;
        return GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
          childAspectRatio: tileWidth / tileHeight,
          children: children,
        );
      });
}
