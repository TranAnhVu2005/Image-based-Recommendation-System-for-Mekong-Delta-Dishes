/// Chuẩn hóa icon emoji và phân loại 32 nguyên liệu thuộc tập dữ liệu AI (RF-DETR-Medium v5).
class IngredientIconUtils {
  IngredientIconUtils._();

  /// 5 icon danh mục mặc định cũ trong DB; nếu backend vẫn trả icon chung này,
  /// ưu tiên ánh xạ sang emoji riêng sát nghĩa hơn cho từng nguyên liệu.
  static const Set<String> _genericCategoryIcons = <String>{
    '🥬',
    '🍗',
    '🧂',
    '🍚',
    '🥚',
  };

  /// 32 nguyên liệu chính khớp với 32 lớp của mô hình nhận diện RF-DETR-Medium v5.
  static const Set<String> _datasetIngredientKeys = <String>{
    'thit bo',
    'thit lon',
    'thit ga',
    'dui ga',
    'canh ga',
    'tom',
    'trung ga',
    'trung vit',
    'ca chua',
    'ca rot',
    'bong cai xanh',
    'sup lo',
    'bap cai',
    'su su',
    'ca tim',
    'toi',
    'gung',
    'hanh tay',
    'hanh la',
    'cu cai',
    'cu dau',
    'khoai tay',
    'khoai lang',
    'ngo',
    'bi do',
    'bi dao',
    'muop dang',
    'muop huong',
    'dua chuot',
    'dau bap',
    'ot chuong',
    'dau phu',
  };

  /// Bảng ánh xạ icon riêng cho 47 nguyên liệu đồng bộ với `generate_init_sql.py`.
  static const Map<String, String> _iconByKey = <String, String>{
    'thit bo': '🥩',
    'thit lon': '🥓',
    'thit ga': '🍗',
    'dui ga': '🍗',
    'canh ga': '🍗',
    'tom': '🦐',
    'trung ga': '🥚',
    'trung vit': '🥚',
    'ca chua': '🍅',
    'ca rot': '🥕',
    'bong cai xanh': '🥦',
    'sup lo': '🥦',
    'hanh tay': '🧅',
    'hanh kho': '🧅',
    'toi': '🧄',
    'ngo': '🌽',
    'dua chuot': '🥒',
    'muop dang': '🥒',
    'muop huong': '🥒',
    'bi dao': '🥒',
    'dau bap': '🫛',
    'ca tim': '🍆',
    'ot chuong': '🫑',
    'khoai tay': '🥔',
    'khoai lang': '🍠',
    'bi do': '🎃',
    'bap cai': '🥬',
    'su su': '🍐',
    'dau phu': '🧈',
    'hanh la': '🌿',
    'gung': '🫚',
    'cu cai': '🌱',
    'cu dau': '🌱',
    'bot mi': '🌾',
    'ruou vang do': '🍷',
    'mo nuoc': '🧈',
    'dau an': '🫒',
    'nuoc mam': '🫙',
    'xi dau': '🫙',
    'giam': '🫙',
    'nuoc hang': '🍯',
    'mam tom': '🦐',
    'muoi': '🧂',
    'duong': '🧂',
    'hat tieu': '🧂',
    'mi chinh': '🧂',
    'hat nem': '🧂',
  };

  static bool isDatasetIngredient(String name) {
    return _datasetIngredientKeys.contains(_normalizeKey(name));
  }

  static String resolveIcon({required String name, String? rawIcon}) {
    final String cleaned = (rawIcon ?? '').trim();
    final String? mapped = _iconByKey[_normalizeKey(name)];

    if (mapped != null &&
        (cleaned.isEmpty || _genericCategoryIcons.contains(cleaned))) {
      return mapped;
    }

    if (cleaned.isNotEmpty) {
      return cleaned;
    }
    return mapped ?? '🥬';
  }

  static String _normalizeKey(String raw) {
    final String lower = raw.trim().toLowerCase();
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < lower.length; i++) {
      final String ch = lower[i];
      buffer.write(_diacriticMap[ch] ?? ch);
    }
    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static const Map<String, String> _diacriticMap = <String, String>{
    'à': 'a', 'á': 'a', 'ạ': 'a', 'ả': 'a', 'ã': 'a',
    'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ậ': 'a', 'ẩ': 'a', 'ẫ': 'a',
    'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ặ': 'a', 'ẳ': 'a', 'ẵ': 'a',
    'è': 'e', 'é': 'e', 'ẹ': 'e', 'ẻ': 'e', 'ẽ': 'e',
    'ê': 'e', 'ề': 'e', 'ế': 'e', 'ệ': 'e', 'ể': 'e', 'ễ': 'e',
    'ì': 'i', 'í': 'i', 'ị': 'i', 'ỉ': 'i', 'ĩ': 'i',
    'ò': 'o', 'ó': 'o', 'ọ': 'o', 'ỏ': 'o', 'õ': 'o',
    'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ộ': 'o', 'ổ': 'o', 'ỗ': 'o',
    'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ợ': 'o', 'ở': 'o', 'ỡ': 'o',
    'ù': 'u', 'ú': 'u', 'ụ': 'u', 'ủ': 'u', 'ũ': 'u',
    'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ự': 'u', 'ử': 'u', 'ữ': 'u',
    'ỳ': 'y', 'ý': 'y', 'ỵ': 'y', 'ỷ': 'y', 'ỹ': 'y',
    'đ': 'd',
  };
}
