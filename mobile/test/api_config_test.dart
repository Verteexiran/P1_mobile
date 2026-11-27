import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/network/api_config.dart';

void main() {
  test('debug API base URL defaults to the ADB-reversed backend', () {
    expect(ApiConfig.baseUrl, 'http://127.0.0.1:8000/api/v1');
  });
}
