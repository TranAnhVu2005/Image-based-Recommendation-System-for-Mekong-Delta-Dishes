import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Bảng màu & token theo Bếp Quê Gradient UI Skill:
/// - Trục chính (Lá Dứa → Ngọc Bích): `#155E3F → #227F53 → #2E9E66`
/// - Trục năng lượng (Lửa Bếp → Mật Đường): `#D94E28 → #E8761A → #F59E0B`
/// - Nền giấy gạo chuyển sắc ấm (`#FFFDF9 → #F5EDE2`) để tôn ảnh món ăn thật.
class AppColors {
  AppColors._();

  // Brand Gradient Axis — Lá Dứa → Ngọc Bích
  static const Color brandStart = Color(0xFF155E3F);
  static const Color brandMid = Color(0xFF227F53);
  static const Color brandEnd = Color(0xFF2E9E66);

  // Alias giữ tương thích toàn bộ widget hiện hữu
  static const Color primary = brandStart;
  static const Color primaryDark = Color(0xFF0E442D);
  static const Color primarySoft = Color(0xFFE6F4EC);
  static const Color primaryBorder = Color(0xFFB7DEC8);

  // Energy Gradient Axis — Lửa Bếp → Mật Đường
  static const Color energyStart = Color(0xFFD94E28);
  static const Color energyMid = Color(0xFFE8761A);
  static const Color energyEnd = Color(0xFFF59E0B);

  static const Color accent = energyStart;
  static const Color accentSoft = Color(0xFFFFF1E9);
  static const Color accentBorder = Color(0xFFF4C6AA);

  // Warm Surfaces & Linen
  static const Color canvas = Color(0xFFF5EDE2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceWarm = Color(0xFFFFFDF9);
  static const Color surfaceMuted = Color(0xFFF3ECE1);
  static const Color border = Color(0xFFE8DFD1);

  // High-contrast Typography (WCAG AA)
  static const Color ink = Color(0xFF111827);
  static const Color inkSecondary = Color(0xFF4B5563);
  static const Color inkMuted = Color(0xFF6B7280);

  // Semantic States
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFEAF7EF);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEECEC);
  static const Color dangerBorder = Color(0xFFF5BABA);

  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF6E7);
  static const Color warningBorder = Color(0xFFF2D29A);
}

/// Các trục chuyển sắc chuẩn dùng thống nhất toàn ứng dụng Bếp Quê.
abstract final class AppGradients {
  /// Trục thương hiệu chính: Lá Dứa → Ngọc Bích (CTA, nút Camera, progress, display text).
  static const LinearGradient brand = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[
      AppColors.brandStart,
      AppColors.brandMid,
      AppColors.brandEnd,
    ],
  );

  /// Trục năng lượng ẩm thực: Lửa Bếp → Mật Đường (viền nổi bật, Peak-End, thanh tiến độ bước cuối).
  static const LinearGradient energy = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: <Color>[
      AppColors.energyStart,
      AppColors.energyMid,
      AppColors.energyEnd,
    ],
  );

  /// Bản đậm hơn của trục năng lượng để chữ trắng trên badge nhỏ luôn đạt tương phản AA.
  static const LinearGradient energyDeep = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFFC2410C), AppColors.energyStart, Color(0xFFE06419)],
  );

  /// Nền chuyển sắc dịu phủ nhẹ lên ảnh nền toàn ứng dụng.
  static const LinearGradient ambientSurface = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Color(0xEBFFFDF9), Color(0xF2F9F3EA), Color(0xF5F5EDE2)],
    stops: <double>[0.0, 0.5, 1.0],
  );

  /// Scrim tối phủ dưới ảnh món ăn thật để chữ trắng luôn rõ nét.
  static const LinearGradient imageScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Colors.transparent, Color(0xCC111827)],
  );
}

/// Hệ thống kiểu chữ 3 họ font (tối ưu 100% dấu tiếng Việt):
/// - `GoogleFonts.plusJakartaSans` cho tiêu đề hiển thị, thương hiệu & tên món (thay Space Grotesk)
/// - `GoogleFonts.beVietnamPro` cho nội dung, nhãn và nút bấm
/// - `GoogleFonts.jetBrainsMono` cho định lượng, thời gian nấu, tỷ lệ khớp và số bước
class AppTextStyles {
  AppTextStyles._();

  static TextStyle display({
    double fontSize = 24,
    FontWeight fontWeight = FontWeight.w800,
    Color color = AppColors.ink,
    double? height,
    double? letterSpacing,
    List<Shadow>? shadows,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing ?? -0.4,
      shadows: shadows,
    );
  }

  static TextStyle heading({
    double fontSize = 18,
    FontWeight fontWeight = FontWeight.w700,
    Color color = AppColors.ink,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: -0.2,
    );
  }

  static TextStyle dishTitle({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w700,
    Color color = AppColors.ink,
    double? height,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: -0.15,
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
    double fontSize = 12,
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

  static TextStyle mono({
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.ink,
    double? height,
  }) {
    return GoogleFonts.jetBrainsMono(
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
