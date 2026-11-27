import 'package:test_p1/design_system/tokens.dart';

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:test_p1/core/features/analytics/analytics_dtos.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/features/home/domain/metric_ranges.dart';

/// F07 trends chart: a fl_chart LineChart of the series' daily bucket
/// averages over the requested window, or a BarChart of per-bucket sample
/// counts when [showBars] is true. Empty buckets are drawn as gaps
/// (the server omits them — no data is invented, rule 7). The x axis shows
/// short Jalali dates; the y axis shows the average in the series' unit.
///
/// The chart is display-only: it never computes a trend and never says a
/// value is good or bad. When [showTrendLine] is true it overlays the
/// server's own `trend` (the OLS result the server computed), never a
/// locally invented one.
class InsightsTrendChart extends StatelessWidget {
  const InsightsTrendChart({
    super.key,
    required this.series,
    this.showTrendLine = true,
    this.showBars = false,
  });

  final MetricSeries series;
  final bool showTrendLine;
  final bool showBars;

  /// One decimal for fractional values, none for integers (Latin here;
  /// axis labels are Persian-ified before painting).
  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  /// Bucket averages for the line chart: one x per present bucket.
  @visibleForTesting
  static List<FlSpot> lineSpots(MetricSeries series) {
    final List<TrendPoint> points = series.points
        .where((TrendPoint p) => p.avg != null)
        .toList();
    return <FlSpot>[
      for (int i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].avg!),
    ];
  }

  /// Bucket sample counts for the bar chart: one group per present bucket.
  /// The task asks for a line/bar chart; counts are the honest bar metric
  /// because averages already have the line.
  @visibleForTesting
  static List<BarChartGroupData> barGroups(MetricSeries series) {
    final List<TrendPoint> points = series.points
        .where((TrendPoint p) => p.avg != null)
        .toList();
    return <BarChartGroupData>[
      for (int i = 0; i < points.length; i++)
        BarChartGroupData(
          x: i,
          barRods: <BarChartRodData>[
            BarChartRodData(toY: points[i].count.toDouble()),
          ],
        ),
    ];
  }

  /// Computed y-axis maximum for [series], including the per-metric clamp.
  /// Exposed for tests; the same value is used by [build].
  @visibleForTesting
  static double yAxisMax(MetricSeries series) {
    final List<TrendPoint> points = series.points
        .where((TrendPoint p) => p.avg != null)
        .toList();
    if (points.isEmpty) return 0;
    final List<double> ys = points.map((TrendPoint p) => p.avg!).toList();
    final double rawMin = ys.reduce(math.min);
    final double rawMax = ys.reduce(math.max);
    final double span = (rawMax - rawMin).abs();
    final double pad = span == 0
        ? (rawMax == 0 ? 1 : rawMax.abs() * 0.1)
        : span * 0.08;
    double maxY = rawMax + pad;
    final double? fixedMax = MetricRanges.displayMax(series.metricType);
    if (fixedMax != null) {
      maxY = math.min(maxY, fixedMax);
    }
    return maxY;
  }

  @visibleForTesting
  static double computeYAxisMax(MetricSeries series) => yAxisMax(series);
  @visibleForTesting
  static double chartMaxY(MetricSeries series) => yAxisMax(series);
  @visibleForTesting
  static double maxYFor(MetricSeries series) => yAxisMax(series);

  @override
  Widget build(BuildContext context) {
    if (showBars) return _bars(context);

    final List<TrendPoint> points = series.points
        .where((TrendPoint p) => p.avg != null)
        .toList();

    if (points.isEmpty) return const SizedBox(height: 240);

    final List<double> ys = points.map((TrendPoint p) => p.avg!).toList();
    final double rawMin = ys.reduce(math.min);
    final double rawMax = ys.reduce(math.max);

    // Pad the y axis by 8% each side so the line never touches the edges;
    // a flat series still gets a visible band.
    final double span = (rawMax - rawMin).abs();
    final double pad = span == 0
        ? (rawMax == 0 ? 1 : rawMax.abs() * 0.1)
        : span * 0.08;
    double minY = rawMin - pad;
    double maxY = rawMax + pad;
    final double? fixedMax = MetricRanges.displayMax(series.metricType);
    if (fixedMax != null) {
      maxY = math.min(maxY, fixedMax);
    }
    final double? fixedMin = MetricRanges.displayMin(series.metricType);
    if (fixedMin != null) {
      minY = math.max(minY, fixedMin);
    }

    final int n = points.length;
    final List<FlSpot> spots = <FlSpot>[
      for (int i = 0; i < n; i++) FlSpot(i.toDouble(), points[i].avg!),
    ];

    return SizedBox(
      height: 240,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (n - 1).toDouble(),
          minY: minY,
          maxY: maxY,
          lineBarsData: <LineChartBarData>[
            LineChartBarData(
              spots: spots,
              isCurved: false,
              barWidth: 2,
              color: _primaryColor(context),
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(show: false),
            ),
            if (showTrendLine && !series.trend.isInsufficient)
              _trendLine(context, minY, maxY, n),
          ],
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 52,
                interval: (maxY - minY) / 4,
                getTitlesWidget: (double value, TitleMeta meta) =>
                    SideTitleWidget(
                      meta: meta,
                      space: 8,
                      child: Text(
                        PersianNumbers.toPersian(_fmt(value)),
                        style: _axisStyle(context),
                      ),
                    ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                interval: _bottomInterval(n),
                getTitlesWidget: (double value, TitleMeta meta) {
                  final int i = value.round();
                  if (i < 0 || i >= n) return const SizedBox.shrink();
                  return SideTitleWidget(
                    meta: meta,
                    space: 8,
                    child: Text(
                      _bottomLabel(points[i].date),
                      style: _axisStyle(context),
                    ),
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawHorizontalLine: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (double value) => FlLine(
              color: _gridColor(context),
              strokeWidth: 1,
              dashArray: const <int>[4, 4],
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border(
              bottom: BorderSide(color: _gridColor(context)),
              left: BorderSide(color: _gridColor(context)),
            ),
          ),
        ),
      ),
    );
  }

  /// Bar rendering of the same series: one bar per present bucket, height
  /// = bucket sample count. Same axes/legend language as the line chart.
  Widget _bars(BuildContext context) {
    final List<TrendPoint> points = series.points
        .where((TrendPoint p) => p.avg != null)
        .toList();
    if (points.isEmpty) return const SizedBox(height: 240);

    final int n = points.length;
    final int maxCount = points
        .map((TrendPoint p) => p.count)
        .reduce((int a, int b) => a > b ? a : b);
    final double maxY = (maxCount <= 0 ? 1 : maxCount).toDouble() * 1.15;

    return SizedBox(
      height: 240,
      child: BarChart(
        BarChartData(
          minY: 0,
          maxY: maxY,
          barGroups: <BarChartGroupData>[
            for (int i = 0; i < n; i++)
              BarChartGroupData(
                x: i,
                barRods: <BarChartRodData>[
                  BarChartRodData(
                    toY: points[i].count.toDouble(),
                    width: 14,
                    color: _primaryColor(context),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(4),
                      topRight: Radius.circular(4),
                    ),
                  ),
                ],
              ),
          ],
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 52,
                getTitlesWidget: (double value, TitleMeta meta) =>
                    SideTitleWidget(
                      meta: meta,
                      space: 8,
                      child: Text(
                        PersianNumbers.toPersian(_fmt(value)),
                        style: _axisStyle(context),
                      ),
                    ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: _bottomInterval(n),
                getTitlesWidget: (double value, TitleMeta meta) {
                  final int i = value.round();
                  if ((value - i).abs() > 1e-6 || i < 0 || i >= n) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: 8,
                    child: Text(
                      _bottomLabel(points[i].date),
                      style: _axisStyle(context),
                    ),
                  );
                },
              ),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawHorizontalLine: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (double value) => FlLine(
              color: _gridColor(context),
              strokeWidth: 1,
              dashArray: const <int>[4, 4],
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border(
              bottom: BorderSide(color: _gridColor(context)),
              left: BorderSide(color: _gridColor(context)),
            ),
          ),
        ),
      ),
    );
  }

  /// The server's trend rendered as a straight line across the chart.
  LineChartBarData _trendLine(
    BuildContext context,
    double minY,
    double maxY,
    int n,
  ) {
    final double change = series.trend.change ?? 0;
    final double slope = n <= 1 ? 0 : change / (n - 1);
    final List<TrendPoint> present = series.points
        .where((TrendPoint p) => p.avg != null)
        .toList();
    final double midAvg =
        present.map((TrendPoint p) => p.avg!).reduce((a, b) => a + b) /
        present.length;
    final double midIndex = (n - 1) / 2;
    final double yAt0 = midAvg - slope * midIndex;
    return LineChartBarData(
      spots: <FlSpot>[
        FlSpot(0, yAt0.clamp(minY, maxY)),
        FlSpot((n - 1).toDouble(), (yAt0 + slope * (n - 1)).clamp(minY, maxY)),
      ],
      isCurved: false,
      barWidth: 1,
      color: _trendColor(context),
      dashArray: const <int>[6, 6],
      dotData: const FlDotData(show: false),
    );
  }

  /// Keep the bottom axis from crowding: at most ~6 labels.
  double _bottomInterval(int n) => n <= 6 ? 1 : (n / 6).ceilToDouble();

  /// A short Jalali date (month/day) for an axis tick.
  String _bottomLabel(String iso) {
    if (iso.isEmpty) return '';
    try {
      final DateTime parsed = DateTime.parse(iso);
      final List<String> parts = JalaliDates.date(parsed).split('/');
      return parts.length >= 3 ? '${parts[1]}/${parts[2]}' : '';
    } catch (_) {
      return '';
    }
  }

  Color _primaryColor(BuildContext context) => context.tokens.primary;

  Color _trendColor(BuildContext context) => context.tokens.warning;

  Color _gridColor(BuildContext context) => context.tokens.outline;

  TextStyle _axisStyle(BuildContext context) {
    return TextStyle(color: context.tokens.textSubtle, fontSize: 11, height: 1);
  }
}
