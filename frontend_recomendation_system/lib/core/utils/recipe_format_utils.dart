import 'package:flutter/material.dart';

class RecipeFormatUtils {
  RecipeFormatUtils._();

  /// Chuẩn hóa hiển thị độ khó sang tiếng Việt thân thiện.
  static String formatDifficulty(String raw) {
    final String normalized = raw.trim().toLowerCase();
    switch (normalized) {
      case 'easy':
      case 'de':
      case 'dễ':
        return 'Dễ';
      case 'medium':
      case 'trung binh':
      case 'trung bình':
        return 'Trung bình';
      case 'hard':
      case 'kho':
      case 'khó':
        return 'Khó';
      default:
        return raw.trim().isEmpty ? 'Trung bình' : raw.trim();
    }
  }

  static Color difficultyTextColor(String raw) {
    switch (formatDifficulty(raw)) {
      case 'Dễ':
        return const Color(0xFF15803D);
      case 'Khó':
        return const Color(0xFFB91C1C);
      default:
        return const Color(0xFFB45309);
    }
  }

  static Color difficultyBadgeColor(String raw) {
    switch (formatDifficulty(raw)) {
      case 'Dễ':
        return const Color(0xFFDCFCE7);
      case 'Khó':
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFFEF3C7);
    }
  }
}
