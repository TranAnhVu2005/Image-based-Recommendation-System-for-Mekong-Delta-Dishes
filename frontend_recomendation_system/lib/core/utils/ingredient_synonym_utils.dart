import 'package:fe/features/ingredient/data/models/ingredient_item.dart';

/// Tiện ích bỏ dấu tiếng Việt, ánh xạ tên gọi vùng miền tương đương (Bắc – Trung – Nam)
/// và lọc tức thì danh mục nguyên liệu chuẩn trong modal Thêm nguyên liệu.
class IngredientSynonymUtils {
  IngredientSynonymUtils._();

  static const Map<String, List<String>> _regionalAliasesByNormName =
      <String, List<String>>{
        'muop dang': <String>['Khổ qua'],
        'kho qua': <String>['Mướp đắng'],
        'thit lon': <String>['Thịt heo', 'Thịt ba chỉ'],
        'thit heo': <String>['Thịt lợn'],
        'dau phu': <String>['Đậu hũ', 'Tàu hũ'],
        'dau hu': <String>['Đậu phụ', 'Tàu hũ'],
        'tau hu': <String>['Đậu phụ', 'Đậu hũ'],
        'dua chuot': <String>['Dưa leo'],
        'dua leo': <String>['Dưa chuột'],
        'bap ngo': <String>['Bắp', 'Ngô'],
        'ngo': <String>['Bắp'],
        'bap': <String>['Ngô'],
        'hanh la': <String>['Hành hoa'],
        'hanh hoa': <String>['Hành lá'],
        'mo nuoc': <String>['Mỡ heo'],
        'mo heo': <String>['Mỡ nước'],
        'bi ngo': <String>['Bí đỏ'],
        'bi do': <String>['Bí ngô'],
        'bi xanh': <String>['Bí đao'],
        'bi dao': <String>['Bí xanh'],
        'trung vit': <String>['Hột vịt'],
        'trung ga': <String>['Hột gà'],
        'cu dau': <String>['Củ sắn'],
        'cu san': <String>['Củ đậu'],
        'ca loc': <String>['Cá quả'],
        'ca qua': <String>['Cá lóc'],
        'dau phong': <String>['Lạc'],
        'lac': <String>['Đậu phộng'],
      };

  /// Chuyển về chữ thường, bỏ dấu tiếng Việt (kể cả `đ`/`Đ`) và gộp khoảng trắng thừa.
  static String removeDiacritics(String input) {
    final String lower = input.trim().toLowerCase();
    if (lower.isEmpty) return '';

    const String from =
        'àáạảãâầấậẩẫăằắặẳẵ'
        'èéẹẻẽêềếệểễ'
        'ìíịỉĩ'
        'òóọỏõôồốộổỗơờớợởỡ'
        'ùúụủũưừứựửữ'
        'ỳýỵỷỹ'
        'đ';
    const String to =
        'aaaaaaaaaaaaaaaaa'
        'eeeeeeeeeee'
        'iiiii'
        'ooooooooooooooooo'
        'uuuuuuuuuuu'
        'yyyyy'
        'd';

    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < lower.length; i++) {
      final String ch = lower[i];
      final int idx = from.indexOf(ch);
      buffer.write(idx >= 0 ? to[idx] : ch);
    }

    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Trả về danh sách tên gọi vùng miền tương đương để hiển thị cạnh tên chuẩn.
  static List<String> regionalDisplayAliases(String ingredientName) {
    final String norm = removeDiacritics(ingredientName);
    return _regionalAliasesByNormName[norm] ?? const <String>[];
  }

  /// Lọc danh mục nguyên liệu chuẩn theo từ khóa đã bỏ dấu trên cả `name`,
  /// `regionalDisplayAliases` và `item.aliases`; xếp hạng ưu tiên:
  /// khớp chính xác > khớp tiền tố > khớp chuỗi con.
  static List<IngredientItem> filterIngredients(
    List<IngredientItem> catalog,
    String query,
  ) {
    final String q = removeDiacritics(query);
    if (q.isEmpty) return catalog;

    final List<({IngredientItem item, int score})> ranked =
        <({IngredientItem item, int score})>[];

    for (final IngredientItem item in catalog) {
      final Set<String> terms = <String>{
        removeDiacritics(item.name),
        ...regionalDisplayAliases(item.name).map(removeDiacritics),
        ...item.aliases.map(removeDiacritics),
      }..removeWhere((String s) => s.isEmpty);

      int bestScore = 99;
      for (final String term in terms) {
        if (term == q) {
          bestScore = 0;
          break;
        }
        if (term.startsWith(q) && bestScore > 1) {
          bestScore = 1;
        } else if (term.contains(q) && bestScore > 2) {
          bestScore = 2;
        }
      }

      if (bestScore < 99) {
        ranked.add((item: item, score: bestScore));
      }
    }

    ranked.sort((a, b) {
      final int cmp = a.score.compareTo(b.score);
      if (cmp != 0) return cmp;
      return a.item.name.compareTo(b.item.name);
    });

    return ranked.map((entry) => entry.item).toList();
  }
}
