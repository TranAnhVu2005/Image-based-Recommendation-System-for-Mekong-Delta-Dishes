import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/config/env_config.dart';

void main() {
  group('EnvConfig & ApiConfig (.env)', () {
    test('reads API_BASE_URL and timeout values from .env', () {
      dotenv.loadFromString(
        envString: '''
API_BASE_URL=http://10.0.2.2:5000/
API_TIMEOUT_SECONDS=20
API_AI_TIMEOUT_SECONDS=50
API_SCAN_TIMEOUT_SECONDS=90
FEATURE_DEBUG=true
''',
      );

      expect(EnvConfig.apiBaseUrl, 'http://10.0.2.2:5000');
      expect(ApiConfig.baseUrl, 'http://10.0.2.2:5000');
      expect(ApiConfig.defaultTimeout, const Duration(seconds: 20));
      expect(ApiConfig.aiTimeout, const Duration(seconds: 50));
      expect(ApiConfig.scanTimeout, const Duration(seconds: 90));
      expect(EnvConfig.getBool('FEATURE_DEBUG'), isTrue);
      expect(
        ApiConfig.buildUri('/api/recipes', query: <String, String>{'page': '1'}),
        Uri.parse('http://10.0.2.2:5000/api/recipes?page=1'),
      );
    });

    test('falls back to safe defaults when keys are empty or invalid', () {
      dotenv.loadFromString(
        envString: '''
API_BASE_URL=
API_TIMEOUT_SECONDS=abc
API_AI_TIMEOUT_SECONDS=0
API_SCAN_TIMEOUT_SECONDS=-5
''',
      );

      expect(ApiConfig.baseUrl, 'http://127.0.0.1:5000');
      expect(ApiConfig.defaultTimeout, const Duration(seconds: 15));
      expect(ApiConfig.aiTimeout, const Duration(seconds: 45));
      expect(ApiConfig.scanTimeout, const Duration(seconds: 60));
    });
  });
}
