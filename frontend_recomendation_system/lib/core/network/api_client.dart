import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'package:fe/core/config/api_config.dart';

/// HTTP client dùng chung, gọi trực tiếp tới [ApiConfig.baseUrl] mà không lặp fallback đa host.
class ApiClient {
  ApiClient._();

  static final http.Client _defaultClient = http.Client();

  /// Callback cung cấp headers xác thực (`Authorization: Bearer ...`, `X-User-Id`)
  /// được đăng ký trong `main.dart` để giữ `core/` không phụ thuộc ngược vào `features/`.
  static Map<String, String> Function()? authHeaderProvider;

  static Map<String, String> _mergeHeaders(Map<String, String>? extra) {
    final Map<String, String> auth =
        authHeaderProvider?.call() ?? const <String, String>{};
    return <String, String>{...auth, ...?extra};
  }

  static Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
    Duration? timeout,
    http.Client? client,
  }) async {
    final Uri uri = ApiConfig.buildUri(path, query: query);
    final Map<String, String> mergedHeaders = _mergeHeaders(headers);
    final http.Response response = await (client ?? _defaultClient)
        .get(uri, headers: mergedHeaders.isEmpty ? null : mergedHeaders)
        .timeout(timeout ?? ApiConfig.defaultTimeout);
    return _decodeMapResponse(response);
  }

  static Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    Duration? timeout,
    int? expectedStatus,
    http.Client? client,
  }) async {
    final Uri uri = ApiConfig.buildUri(path);
    final Map<String, String> mergedHeaders = _mergeHeaders(<String, String>{
      'Content-Type': 'application/json',
      ...?headers,
    });
    final http.Response response = await (client ?? _defaultClient)
        .post(
          uri,
          headers: mergedHeaders,
          body: jsonEncode(body ?? const <String, dynamic>{}),
        )
        .timeout(timeout ?? ApiConfig.aiTimeout);
    return _decodeMapResponse(response, expectedStatus: expectedStatus);
  }

  static Future<void> delete(
    String path, {
    Map<String, String>? headers,
    Duration? timeout,
    http.Client? client,
  }) async {
    final Uri uri = ApiConfig.buildUri(path);
    final Map<String, String> mergedHeaders = _mergeHeaders(headers);
    final http.Response response = await (client ?? _defaultClient)
        .delete(uri, headers: mergedHeaders.isEmpty ? null : mergedHeaders)
        .timeout(timeout ?? ApiConfig.defaultTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(_extractErrorMessage(response.statusCode, response.body));
    }
  }

  static Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String fieldName,
    required Uint8List bytes,
    required String fileName,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    final Uri uri = ApiConfig.buildUri(path);
    final http.MultipartRequest request = http.MultipartRequest('POST', uri);
    final Map<String, String> mergedHeaders = _mergeHeaders(headers);
    if (mergedHeaders.isNotEmpty) {
      request.headers.addAll(mergedHeaders);
    }
    request.files.add(
      http.MultipartFile.fromBytes(fieldName, bytes, filename: fileName),
    );

    final http.StreamedResponse streamed = await request
        .send()
        .timeout(timeout ?? ApiConfig.scanTimeout);
    final String bodyText = await streamed.stream.bytesToString();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception(_extractErrorMessage(streamed.statusCode, bodyText));
    }
    return _parseMap(bodyText);
  }

  static Map<String, dynamic> _decodeMapResponse(
    http.Response response, {
    int? expectedStatus,
  }) {
    final bool statusOk = expectedStatus != null
        ? response.statusCode == expectedStatus
        : (response.statusCode >= 200 && response.statusCode < 300);
    if (!statusOk) {
      throw Exception(_extractErrorMessage(response.statusCode, response.body));
    }
    return _parseMap(response.body);
  }

  static Map<String, dynamic> _parseMap(String rawBody) {
    if (rawBody.trim().isEmpty) {
      return <String, dynamic>{};
    }
    final dynamic decoded = jsonDecode(rawBody);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw const FormatException('Expected a JSON object response.');
  }

  static String _extractErrorMessage(int statusCode, String bodyText) {
    try {
      final dynamic decoded = jsonDecode(bodyText);
      if (decoded is Map<String, dynamic>) {
        final String msg = (decoded['message'] ?? decoded['error'] ?? '')
            .toString()
            .trim();
        if (msg.isNotEmpty) {
          return 'Request failed (HTTP $statusCode): $msg';
        }
      }
    } catch (_) {
      // Fall through to status code message when response body is not JSON.
    }
    return 'Request failed (HTTP $statusCode)';
  }
}
