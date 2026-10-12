/// Clinical circular health gauge for the Home dashboard.
///
/// A display-only dial: a 270-degree track ring plus a value arc over the
/// dark surface. The arc color follows the clinical band of the reading:
/// green (normal), amber (caution), red (danger) per standard reference
/// ranges (see metric_bands.dart). Color is never the only signal: every
/// dial also carries an icon plus a Farsi band word. Bands are
/// informational context only, not a diagnosis.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/metric_bands.dart';

/// Fixed dial geometry, shared by the widget and the painter.
///
/// The gap sits at the bottom (from 45 degrees to 135 degrees in canvas
/// terms), so the arc reads like a classic gauge opening downward.
class HealthGaugeGeometry {
  const HealthGaugeGeometry._();

  /// Where the track starts, in radians (135 degrees).
  static const double startAngle = 3 * math.pi / 4;

  /// How far the track reaches, in radians (270 degrees).
  static const double sweepAngle = 3 * math.pi / 2;

  /// The value arc always covers this fraction of the track. Fixed so the
  /// dial never implies false precision; the band color carries the signal.
  static const double valueFraction = 0.75;

  /// Sweep of the value arc, in radians.
  static double valueSweep() => sweepAngle * valueFraction;

  /// Kept for backwards compatibility with existing tests.
  static double neutralSweep() => valueSweep();
}

/// Arc color, icon and semantics for one band.
class HealthGaugeBandStyle {
  const HealthGaugeBandStyle._();

  /// Arc color for [band].
  static Color colorOf(MetricBand band) {
    return switch (band) {
      MetricBand.normal => AppColors.success,
      MetricBand.caution => AppColors.warning,
      MetricBand.danger => AppColors.danger,
      MetricBand.unknown => AppColors.primary,
    };
  }

  /// Icon for [band], so color is never the only signal.
  static IconData iconOf(MetricBand band) {
    return switch (band) {
      MetricBand.normal => Icons.check_circle_outline,
      MetricBand.caution => Icons.warning_amber_outlined,
      MetricBand.danger => Icons.error_outline,
      MetricBand.unknown => Icons.info_outline,
    };
  }
}

/// One circular dial: Farsi metric label, Persian value and unit in the
/// center, a band-colored arc plus icon and band word around them.
class HealthGauge extends StatelessWidget {
  const HealthGauge({
    super.key,
    required this.metricKey,
    required this.label,
    required this.valueText,
    this.unit,
    this.band = MetricBand.unknown,
    this.bandLabel,
    this.onTap,
    this.size = 120,
  });

  /// Stable metric key, surfaced to the tap callback for Insights routing.
  final String metricKey;

  /// Localized metric name (Farsi), shown above the value.
  final String label;

  /// Localized value text (Persian digits, `120/80` for blood pressure).
  final String valueText;

  /// Unit shown under the value. Null hides the line.
  final String? unit;

  /// Clinical band of this reading; drives arc color and icon.
  final MetricBand band;

  /// Localized band word (Farsi), shown under the value. Null hides it.
  final String? bandLabel;

  /// Fired when the dial is tapped. Null renders a non-interactive dial.
  final ValueChanged<String>? onTap;

  /// Dial diameter. Defaults to 120 px per the design brief.
  final double size;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? tap = onTap == null ? null : () => onTap!(metricKey);
    final Color bandColor = HealthGaugeBandStyle.colorOf(band);
    final IconData bandIcon = HealthGaugeBandStyle.iconOf(band);
    return Semantics(
      button: onTap != null,
      label: '$label $valueText ${unit ?? ''} ${bandLabel ?? ''}'.trim(),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadii.card),
              border: Border.all(
                color: AppColors.outline,
                width: AppSizes.borderWidth,
              ),
            ),
            child: CustomPaint(
              painter: _GaugeRingPainter(bandColor: bandColor),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          label,
                          style: AppTypeScale.small,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          valueText,
                          style: AppTypeScale.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                        if ((unit ?? '').isNotEmpty ||
                            (bandLabel ?? '').isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(bandIcon, size: 14, color: bandColor),
                              if ((unit ?? '').isNotEmpty) ...<Widget>[
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  unit!,
                                  style: AppTypeScale.caption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                              if ((bandLabel ?? '').isNotEmpty) ...<Widget>[
                                const SizedBox(width: AppSpacing.xs),
                                Text(
                                  bandLabel!,
                                  style: AppTypeScale.caption.copyWith(
                                    color: bandColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints the track plus the band-colored value arc.
class _GaugeRingPainter extends CustomPainter {
  const _GaugeRingPainter({required this.bandColor});

  final Color bandColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double stroke = size.width * 0.09;
    final double inset = stroke / 2 + 2;
    final Rect rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - inset * 2,
      size.height - inset * 2,
    );
    final Paint track = Paint()
      ..color = AppColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      HealthGaugeGeometry.startAngle,
      HealthGaugeGeometry.sweepAngle,
      false,
      track,
    );
    final Paint value = Paint()
      ..color = bandColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      HealthGaugeGeometry.startAngle,
      HealthGaugeGeometry.valueSweep(),
      false,
      value,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugeRingPainter oldDelegate) =>
      oldDelegate.bandColor != bandColor;
}
