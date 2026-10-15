/// Minimal latest-value gauge tile for the Home dashboard.
///
/// Tile order, top to bottom, and nothing else: a full 360-degree status
/// ring (84 dp, 6 dp stroke), the Persian value plus unit only inside the
/// ring, a small icon-only status badge on the ring edge (none for no
/// range), and the metric name below. Status ranges stay in
/// [MetricRanges]; this file is presentation only.
library;

import 'package:flutter/material.dart';

import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/metric_bands.dart';

/// Geometry for the minimal gauge tile.
class HealthGaugeGeometry {
  const HealthGaugeGeometry._();

  /// Ring diameter, 84 dp per the minimal brief.
  static const double diameter = 84;

  /// Ring stroke, 6 dp per the minimal brief.
  static const double stroke = 6;

  /// Status badge diameter, 18 dp per the minimal brief.
  static const double badgeSize = 18;

  /// Badge icon size inside the 18 dp circle.
  static const double badgeIconSize = 12;

  /// Ring color cross-fade when the status changes; no fill animation.
  static const Duration colorDuration = Duration(milliseconds: 240);
}

/// Ring color and badge icon for one status, from theme tokens only.
class HealthGaugeBandStyle {
  const HealthGaugeBandStyle._();

  /// Ring color for [band] in the active theme.
  static Color colorOfBand(BuildContext context, MetricBand band) {
    return colorOfStatus(context, band.status);
  }

  /// Ring color for [status] in the active theme.
  static Color colorOfStatus(BuildContext context, MetricStatus status) {
    final AppThemeTokens tokens = context.tokens;
    return switch (status) {
      MetricStatus.normal => tokens.success,
      MetricStatus.attention => tokens.warning,
      // Danger and implausible share the error token so a full red ring
      // never reads as empty; no partial arc is drawn.
      MetricStatus.danger => tokens.error,
      // Soft gray for metrics with no range, never dark slate.
      MetricStatus.none => tokens.outlineStrong,
    };
  }

  /// Arc color for [band] in the dark palette, kept for legacy unit tests.
  static Color colorOf(MetricBand band) {
    return switch (band) {
      MetricBand.normal => const Color(0xFF22C55E),
      MetricBand.caution => const Color(0xFFF59E0B),
      MetricBand.danger => const Color(0xFFEF4444),
      MetricBand.unknown => const Color(0xFF94A3B8),
    };
  }

  /// Badge icon for [band], so color is never the only signal.
  static IconData? iconOf(MetricBand band) {
    return iconOfStatus(band.status);
  }

  /// Badge icon for [status]; null means no badge (no range).
  static IconData? iconOfStatus(MetricStatus status) {
    return switch (status) {
      MetricStatus.normal => Icons.check,
      MetricStatus.attention => Icons.priority_high,
      MetricStatus.danger => Icons.error_outline,
      MetricStatus.none => null,
    };
  }
}

/// One minimal gauge tile: ring, value, unit, badge, name. Nothing else.
class HealthGauge extends StatelessWidget {
  const HealthGauge({
    super.key,
    required this.metricKey,
    required this.label,
    required this.valueText,
    this.unit,
    this.band = MetricBand.unknown,
    this.status,
    this.bandLabel,
    this.onTap,
    this.size = HealthGaugeGeometry.diameter,
  });

  /// Stable metric key, surfaced to the tap callback for the details sheet.
  final String metricKey;

  /// Localized metric name (Farsi), shown below the ring.
  final String label;

  /// Localized value text (Persian digits, `120/80` for blood pressure).
  final String valueText;

  /// Unit shown under the value inside the ring. Null hides the line.
  final String? unit;

  /// Legacy clinical band; drives color and badge when [status] is null.
  final MetricBand band;

  /// New status; takes precedence over [band] when provided.
  final MetricStatus? status;

  /// Localized status word (Farsi), used only for semantics and the sheet.
  final String? bandLabel;

  /// Fired when the tile is tapped. Null renders a non-interactive tile.
  final ValueChanged<String>? onTap;

  /// Ring diameter, always 84 dp per the minimal brief.
  final double size;

  MetricStatus get _status => status ?? band.status;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? tap = onTap == null ? null : () => onTap!(metricKey);
    final MetricStatus st = _status;
    final String statusWord = (bandLabel ?? '').trim();
    final String unitText = (unit ?? '').trim();
    final String semantics = unitText.isEmpty
        ? '$label، $valueText، $statusWord'
        : '$label، $valueText $unitText، $statusWord';
    return Semantics(
      button: onTap != null,
      label: semantics.trim(),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(AppRadii.card),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56, minWidth: 56),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _GaugeRing(
                    valueText: valueText,
                    unit: unit,
                    status: st,
                    size: size,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    label,
                    style: AppTypeScale.small.copyWith(
                      color: context.tokens.text,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full 360-degree status ring with the value inside.
class _GaugeRing extends StatelessWidget {
  const _GaugeRing({
    required this.valueText,
    required this.unit,
    required this.status,
    required this.size,
  });
  final String valueText;
  final String? unit;
  final MetricStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color ringColor = HealthGaugeBandStyle.colorOfStatus(context, status);
    final IconData? badgeIcon = HealthGaugeBandStyle.iconOfStatus(status);
    final bool reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final Duration duration = reduce
        ? Duration.zero
        : HealthGaugeGeometry.colorDuration;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          AnimatedContainer(
            duration: duration,
            curve: Curves.easeOut,
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: ringColor,
                width: HealthGaugeGeometry.stroke,
              ),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _GaugeCenter(valueText: valueText, unit: unit),
                ),
              ),
            ),
          ),
          if (badgeIcon != null)
            Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Container(
                width: HealthGaugeGeometry.badgeSize,
                height: HealthGaugeGeometry.badgeSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.tokens.surfaceElevated,
                  border: Border.all(color: ringColor, width: 1.5),
                ),
                child: Icon(
                  badgeIcon,
                  size: HealthGaugeGeometry.badgeIconSize,
                  color: ringColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Center content of the ring: bold value plus caption unit.
class _GaugeCenter extends StatelessWidget {
  const _GaugeCenter({required this.valueText, required this.unit});
  final String valueText;
  final String? unit;
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          valueText,
          style: const TextStyle(
            fontFamily: AppTypeScale.fontFamily,
            fontSize: 18,
            height: 24 / 18,
            fontWeight: FontWeight.w700,
          ).copyWith(color: context.tokens.text),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        if ((unit ?? '').isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            unit!,
            style: AppTypeScale.caption.copyWith(
              color: context.tokens.textMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
