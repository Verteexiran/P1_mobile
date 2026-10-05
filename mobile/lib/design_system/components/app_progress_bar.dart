import 'package:flutter/material.dart';

import '../tokens.dart';

/// An 8 px progress track with a leaf (success) fill.
///
/// The fill is a ratio of [value] to [total]; it never implies a judgement
/// about the data it represents.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.total = 1,
    this.color = AppColors.success,
    this.trackColor = AppColors.surfaceSunken,
    this.semanticLabel,
  });

  /// Current amount. May be any number; it is clamped against [total].
  final double value;
  final double total;
  final Color color;
  final Color trackColor;

  /// Already-localized description of what is progressing.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final double safeTotal = total <= 0 ? 1 : total;
    final double clamped = value.clamp(0.0, safeTotal);
    final double ratio = safeTotal == 0 ? 0 : clamped / safeTotal;

    return Semantics(
      label: semanticLabel,
      value: '${(ratio * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: Stack(
          children: <Widget>[
            Container(
              key: const ValueKey<String>('progress-track'),
              height: AppSizes.progressBarHeight,
              color: trackColor,
            ),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return AnimatedContainer(
                  key: const ValueKey<String>('progress-fill'),
                  duration: AppMotion.durationOf(context),
                  curve: Curves.easeOut,
                  height: AppSizes.progressBarHeight,
                  width: constraints.maxWidth * ratio,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
