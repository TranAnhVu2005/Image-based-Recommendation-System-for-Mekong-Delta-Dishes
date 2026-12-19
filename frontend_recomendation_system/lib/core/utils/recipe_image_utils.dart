import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:fe/core/config/api_config.dart';

/// Chuẩn hóa đường dẫn ảnh công thức (URL tuyệt đối, ảnh tĩnh `/static/images/*` từ Backend,
/// hoặc ảnh dự phòng ổn định theo tên món khi thiếu file ảnh).
class RecipeImageUtils {
  static const String _defaultImageUrl =
      'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=1200';

  static String resolveRecipeImageUrl({
    required String rawUrl,
    required String recipeName,
    String? apiBaseUrl,
  }) {
    final String trimmed = rawUrl.trim();
    if (_isLikelyImageUrl(trimmed)) {
      return trimmed;
    }

    if (trimmed.isNotEmpty) {
      final String normalized = trimmed.replaceAll('\\', '/').replaceFirst(RegExp(r'^/+'), '');
      if (normalized.startsWith('images/') || normalized.startsWith('static/')) {
        final String path = normalized.startsWith('static/')
            ? normalized.substring('static/'.length)
            : normalized;
        final String base = (apiBaseUrl ?? ApiConfig.baseUrl).replaceAll(RegExp(r'/+$'), '');
        return '$base/static/$path';
      }
    }

    final String generated = _buildNameBasedImageUrl(recipeName);
    return generated.isEmpty ? _defaultImageUrl : generated;
  }

  static bool _isLikelyImageUrl(String url) {
    if (url.isEmpty) return false;

    final Uri? uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) return false;
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;

    final String host = uri.host.toLowerCase();
    if (host.contains('source.unsplash.com')) {
      return false;
    }

    if (host.contains('images.unsplash.com') ||
        host.contains('picsum.photos') ||
        host.contains('dummyimage.com')) {
      return true;
    }

    final String path = uri.path.toLowerCase();
    const List<String> imageExt = <String>[
      '.jpg',
      '.jpeg',
      '.png',
      '.webp',
      '.gif',
      '.bmp',
      '.avif',
    ];

    return imageExt.any(path.endsWith);
  }

  static String _buildNameBasedImageUrl(String recipeName) {
    final String normalized = recipeName.trim();
    if (normalized.isEmpty) {
      return _defaultImageUrl;
    }

    final List<int> bytes = utf8.encode(normalized);
    final String seed = sha1.convert(bytes).toString().substring(0, 12);
    return 'https://picsum.photos/seed/$seed/1200/800';
  }
}
