/// Tiện ích chuẩn hóa, đóng/mở danh sách nguyên liệu trên query string URL (`a|b|c`)
/// và so khớp tên nguyên liệu giữa kết quả Quét ảnh/Tủ bếp với màn Chi tiết công thức.
class IngredientMatchUtils {
  static String normalize(String input) => input.trim().toLowerCase();

  static Set<String> parseQueryList(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return <String>{};
    }

    return raw
        .split('|')
        .map(normalize)
        .where((String item) => item.isNotEmpty)
        .toSet();
  }

  static String joinQueryList(Iterable<String> items) {
    return items
        .map((String item) => item.trim())
        .where((String item) => item.isNotEmpty)
        .join('|');
  }

  static bool matchesAny(String name, Set<String> candidates) {
    if (candidates.isEmpty) {
      return false;
    }

    final String normalized = normalize(name);
    if (candidates.contains(normalized)) {
      return true;
    }

    for (final String candidate in candidates) {
      if (normalized.contains(candidate) || candidate.contains(normalized)) {
        return true;
      }
    }

    return false;
  }
}
