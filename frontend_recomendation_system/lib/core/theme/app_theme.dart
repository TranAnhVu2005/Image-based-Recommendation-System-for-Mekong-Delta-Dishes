import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Bảng màu "Ấm áp Miền Tây" (Botanical Pandan + Warm Terracotta + Rice Paper).
class AppColors {
  AppColors._();

  // Brand Botanical Pandan
  static const Color primary = Color(0xFF2D5A3D);
  static const Color primaryDark = Color(0xFF1B3A27);
  static const Color primarySoft = Color(0xFFE7F0E9);
  static const Color primaryBorder = Color(0xFFC5DACB);

  // Warm Terracotta Accent
  static const Color accent = Color(0xFFC86D3B);
  static const Color accentSoft = Color(0xFFF9ECE3);
  static const Color accentBorder = Color(0xFFEBCBB6);

  // Warm Surfaces & Linen
  static const Color canvas = Color(0xFFFAF6EF);
  static const Color surface = Color(0xFFFFFDF9);
  static const Color surfaceMuted = Color(0xFFF3ECE1);
  static const Color border = Color(0xFFE8DFD1);

  // Warm Espresso Typography
  static const Color ink = Color(0xFF261E18);
  static const Color inkSecondary = Color(0xFF6B5E52);
  static const Color inkMuted = Color(0xFF9A8D80);

  // Semantic States
  static const Color danger = Color(0xFFB43C2F);
  static const Color dangerSoft = Color(0xFFFCECE9);
  static const Color dangerBorder = Color(0xFFF0C6C0);

  static const Color warning = Color(0xFFB47420);
  static const Color warningSoft = Color(0xFFFBF3E4);
  static const Color warningBorder = Color(0xFFEAD4A8);
}

/// Kiểu chữ chuẩn sách nấu ăn truyền thống:
/// - `GoogleFonts.lora` cho tiêu đề, thương hiệu, tên món ăn
/// - `GoogleFonts.beVietnamPro` cho nội dung, nhãn, thông số & nút bấm
class AppTextStyles {
  AppTextStyles._();

  static TextStyle display({
    double fontSize = 22,
    FontWeight fontWeight = FontWeight.w700,
    Color color = AppColors.ink,
    double? height,
    double? letterSpacing,
    List<Shadow>? shadows,
  }) {
    return GoogleFonts.lora(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      shadows: shadows,
    );
  }

  static TextStyle heading({
    double fontSize = 18,
    FontWeight fontWeight = FontWeight.w700,
    Color color = AppColors.ink,
    double? height,
  }) {
    return GoogleFonts.lora(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle dishTitle({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w700,
    Color color = AppColors.ink,
    double? height,
  }) {
    return GoogleFonts.lora(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle body({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w400,
    Color color = AppColors.ink,
    double? height,
    FontStyle? fontStyle,
  }) {
    return GoogleFonts.beVietnamPro(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      fontStyle: fontStyle,
    );
  }

  static TextStyle label({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.ink,
    double? height,
  }) {
    return GoogleFonts.beVietnamPro(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle caption({
    double fontSize = 11.5,
    FontWeight fontWeight = FontWeight.w500,
    Color color = AppColors.inkSecondary,
    double? height,
  }) {
    return GoogleFonts.beVietnamPro(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }
}

/// Decoration chuẩn dùng chung cho thẻ bề mặt ấm, viền linen mảnh và đổ bóng dịu.
class AppDecorations {
  AppDecorations._();

  static const List<BoxShadow> softShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x0D3D2B1F),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static BoxDecoration card({
    double radius = 20,
    Color? color,
    Color? borderColor,
    double borderWidth = 0.9,
    List<BoxShadow>? boxShadow,
  }) {
    return BoxDecoration(
      color: color ?? AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? AppColors.border,
        width: borderWidth,
      ),
      boxShadow: boxShadow ?? softShadow,
    );
  }
}

/// Theme Material 3 đồng nhất toàn ứng dụng Bếp Quê.
class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.accent,
      surface: AppColors.surface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.canvas,
      textTheme: GoogleFonts.beVietnamProTextTheme().apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.primaryDark,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.beVietnamPro(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.beVietnamPro(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primaryBorder, width: 1.1),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.beVietnamPro(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: GoogleFonts.beVietnamPro(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.primary,
        labelStyle: GoogleFonts.beVietnamPro(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.ink,
        ),
        side: const BorderSide(color: AppColors.border, width: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryDark,
        contentTextStyle: GoogleFonts.beVietnamPro(
          color: Colors.white,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
