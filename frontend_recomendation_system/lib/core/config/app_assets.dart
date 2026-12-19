/// Đường dẫn các tài nguyên hình ảnh cục bộ trong `assets/img/`.
class AppAssets {
  AppAssets._();

  /// Logo thương hiệu Bếp Quê (`assets/img/logo.png`).
  static const String appLogo = 'assets/img/logo.png';

  /// Ảnh nền món ăn truyền thống dùng làm backdrop mềm cho toàn ứng dụng.
  static const String appBackground = 'assets/img/background.jpg';

  /// Ảnh mâm cơm truyền thống dùng cho các hero banner nội dung và fallback ảnh món ăn.
  static const String feastBanner = 'assets/img/banan.jpg';

  /// Ảnh tủ bếp gỗ miền Tây dùng cho màn hình Tủ bếp của tôi.
  static const String pantryShelf = 'assets/img/shelf.png';

  // --- Bộ linh vật chú ếch Opop (`assets/opop_ai_chat/`) ---

  /// Opop chào đón thân thiện (dùng ở màn chào Chat AI & avatar mặc định).
  static const String opopWelcome = 'assets/opop_ai_chat/1.png';

  /// Opop đang suy nghĩ tìm món (dùng khi Chat AI đang phản hồi).
  static const String opopThinking = 'assets/opop_ai_chat/2.png';

  /// Opop ăn mừng "Ngon bá cháy!" (dùng khi gợi ý món & hoàn thành công thức).
  static const String opopCelebrate = 'assets/opop_ai_chat/3.png';

  static const String opopStep1 = 'assets/opop_ai_chat/step_1.png';
  static const String opopStep2 = 'assets/opop_ai_chat/step_2.png';
  static const String opopStep3 = 'assets/opop_ai_chat/step_3.png';
  static const String opopStep4 = 'assets/opop_ai_chat/step_4.png';
  static const String opopStep5 = 'assets/opop_ai_chat/step_5.png';

  /// Chọn ảnh chú ếch Opop linh hoạt theo số bước nấu và tổng số bước của công thức.
  ///
  /// - Bước 1..5 dùng đúng `step_1.png`..`step_5.png` để khớp số bước hiển thị trên ảnh.
  /// - Từ bước 6 trở đi: bước cuối dùng ảnh ăn mừng (`3.png`), các bước giữa xen kẽ
  ///   `2.png` / `1.png` để tránh hiển thị lệch số bước.
  static String opopForCookingStep({
    required int stepNumber,
    required int totalSteps,
  }) {
    switch (stepNumber) {
      case 1:
        return opopStep1;
      case 2:
        return opopStep2;
      case 3:
        return opopStep3;
      case 4:
        return opopStep4;
      case 5:
        return opopStep5;
      default:
        if (totalSteps > 5 && stepNumber >= totalSteps) {
          return opopCelebrate;
        }
        return stepNumber.isEven ? opopThinking : opopWelcome;
    }
  }
}
