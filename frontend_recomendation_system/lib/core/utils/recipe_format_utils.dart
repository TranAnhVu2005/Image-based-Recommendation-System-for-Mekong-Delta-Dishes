import 'package:flutter/material.dart';

import 'package:fe/core/theme/app_theme.dart';

/// Tiện ích chuyển đổi nhãn độ khó sang tiếng Việt thân thiện và màu badge tương ứng.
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
        return AppColors.primary;
      case 'Khó':
        return AppColors.danger;
      default:
        return AppColors.warning;
    }
  }

  static Color difficultyBadgeColor(String raw) {
    switch (formatDifficulty(raw)) {
      case 'Dễ':
        return AppColors.primarySoft;
      case 'Khó':
        return AppColors.dangerSoft;
      default:
        return AppColors.warningSoft;
    }
  }
}
