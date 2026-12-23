// Service gửi ảnh multipart lên `POST /api/scan` để Backend chuyển sang AI Service RF-DETR nhận diện.
import 'dart:typed_data';

import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/network/api_client.dart';
import '../models/scan_result.dart';

class ScanApiService {
  static Future<ScanResult> scanImageBytes({
    required String userId,
    required Uint8List imageBytes,
    String fileName = 'capture.jpg',
  }) async {
    final Map<String, dynamic> body = await ApiClient.postMultipart(
      ApiConfig.scanPath,
      fieldName: 'image',
      bytes: imageBytes,
      fileName: fileName,
      headers: <String, String>{'X-User-Id': userId},
      timeout: ApiConfig.scanTimeout,
    );

    final Map<String, dynamic> data =
        (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return ScanResult.fromJson(data);
  }
}
