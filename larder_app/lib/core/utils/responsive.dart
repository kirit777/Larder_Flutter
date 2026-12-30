import 'package:flutter/material.dart';

class Responsive {
  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;
  static double height(BuildContext context) => MediaQuery.sizeOf(context).height;

  static bool isCompactPhone(BuildContext context) => width(context) < 360;
  static bool isPhone(BuildContext context) => width(context) < 600;
  static bool isTablet(BuildContext context) => width(context) >= 600;
  static bool isLargeTablet(BuildContext context) => width(context) >= 960;

  /// True on iPads, tablets, foldables, or wide landscape devices where a 2-column layout shines.
  static bool isTwoColumn(BuildContext context) => width(context) >= 680;

  static double horizontalPadding(BuildContext context) {
    final w = width(context);
    if (w >= 1100) return 40;
    if (w >= 680) return 28;
    if (w < 360) return 14;
    return 20;
  }

  static int recipeGridColumns(BuildContext context) {
    final w = width(context);
    if (w >= 1100) return 4;
    if (w >= 720) return 3;
    return 2;
  }

  static double maxFormWidth(BuildContext context) {
    final w = width(context);
    if (w >= 1100) return 1040;
    if (w >= 680) return 860;
    return double.infinity;
  }

  static double maxContentWidth(BuildContext context) {
    final w = width(context);
    if (w >= 1200) return 1180;
    if (w >= 680) return 960;
    return double.infinity;
  }

  static double scaleFont(BuildContext context, double phoneSize, {double? tabletSize}) {
    if (isCompactPhone(context)) return phoneSize * 0.92;
    if (isTablet(context)) return tabletSize ?? (phoneSize * 1.08);
    return phoneSize;
  }
}

class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? Responsive.maxContentWidth(context),
        ),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: padding ??
                EdgeInsets.symmetric(horizontal: Responsive.horizontalPadding(context)),
            child: child,
          ),
        ),
      ),
    );
  }
}
