import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/constants/visible_metrics.dart';

void main() {
  test('visible metrics contains heart rate and not resting heart rate', () {
    expect(kVisibleMetrics, contains('heart_rate'));
    expect(kVisibleMetrics, isNot(contains('resting_heart_rate')));
  });
}
