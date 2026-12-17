import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Quản lý cấu hình môi trường tập trung cho Flutter từ file `.env`.
///
/// Thứ tự ưu tiên:
/// 1. `--dart-define=...` truyền lúc build/run (nếu có)
/// 2. Giá trị khai báo trong `frontend_recomendation_system/.env`
/// 3. Giá trị mặc định an toàn theo nền tảng
class EnvConfig {
  EnvConfig._();

  static const String _defineApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Nạp file `.env` khi khởi động ứng dụng tại `main()`.
  static Future<void> load({String fileName = '.env'}) async {
    try {
      await dotenv.load(fileName: fileName);
    } catch (error) {
      debugPrint('EnvConfig: Không nạp được "$fileName" ($error). Dùng giá trị mặc định.');
    }
  }

  /// Đọc biến kiểu chuỗi từ `.env` (trả về [fallback] nếu chưa nạp hoặc rỗng).
  static String getString(String key, {String fallback = ''}) {
    if (!dotenv.isInitialized) {
      return fallback;
    }
    final String? raw = dotenv.maybeGet(key);
    if (raw == null || raw.trim().isEmpty) {
      return fallback;
    }
    return raw.trim();
  }

  /// Đọc biến kiểu số nguyên dương từ `.env`.
  static int getInt(String key, {required int fallback, int minValue = 1}) {
    final String raw = getString(key);
    final int? parsed = int.tryParse(raw);
    if (parsed == null || parsed < minValue) {
      return fallback;
    }
    return parsed;
  }

  /// Đọc biến kiểu boolean từ `.env` (`true/1/yes` hoặc `false/0/no`).
  static bool getBool(String key, {bool fallback = false}) {
    final String raw = getString(key).toLowerCase();
    if (raw == 'true' || raw == '1' || raw == 'yes') {
      return true;
    }
    if (raw == 'false' || raw == '0' || raw == 'no') {
      return false;
    }
    return fallback;
  }

  static String get apiBaseUrl {
    final String defineUrl = _defineApiBaseUrl.trim();
    if (defineUrl.isNotEmpty) {
      return _normalizeBaseUrl(defineUrl);
    }

    final String envUrl = getString('API_BASE_URL');
    if (envUrl.isNotEmpty) {
      return _normalizeBaseUrl(envUrl);
    }

    return kIsWeb ? 'http://localhost:5000' : 'http://127.0.0.1:5000';
  }

  static Duration get apiTimeout =>
      Duration(seconds: getInt('API_TIMEOUT_SECONDS', fallback: 15));

  static Duration get apiAiTimeout =>
      Duration(seconds: getInt('API_AI_TIMEOUT_SECONDS', fallback: 45));

  static Duration get apiScanTimeout =>
      Duration(seconds: getInt('API_SCAN_TIMEOUT_SECONDS', fallback: 60));

  static String _normalizeBaseUrl(String value) {
    return value.replaceAll(RegExp(r'/+$'), '');
  }
}
