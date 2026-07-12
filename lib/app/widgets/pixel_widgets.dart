import 'package:flutter/material.dart';

import '../theme.dart';

/// A bordered dark panel used across the menu screens.
class PixelPanel extends StatelessWidget {
  const PixelPanel({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.soil, width: 1.5),
      ),
      child: child,
    );
  }
}

/// A label/value row for statistics.
class StatRow extends StatelessWidget {
  const StatRow(this.label, this.value, {super.key, this.highlight = false});

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppColors.parchmentDim, fontSize: 14)),
            Text(
              value,
              style: TextStyle(
                color: highlight ? AppColors.accent : AppColors.parchment,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section heading in the pixel style.
class PixelHeading extends StatelessWidget {
  const PixelHeading(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: color ?? AppColors.accent,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.5,
      ),
    );
  }
}

/// A pixel-art illustration loaded crisply (nearest-neighbour scaling).
class PixelImage extends StatelessWidget {
  const PixelImage(this.asset, {super.key, this.height});
  final String asset;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      height: height,
      filterQuality: FilterQuality.none,
      isAntiAlias: false,
      fit: BoxFit.contain,
    );
  }
}
