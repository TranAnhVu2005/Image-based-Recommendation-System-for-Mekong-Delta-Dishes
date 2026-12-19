import 'package:flutter/material.dart';

import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/features/ingredient/ingredient.dart';
import 'package:fe/features/pantry/data/services/pantry_api_service.dart';

/// Bottom sheet thêm nguyên liệu vào **Tủ bếp** kèm tìm kiếm và gợi ý định lượng nhanh.
class PantryAddIngredientSheet extends StatefulWidget {
  const PantryAddIngredientSheet({super.key});

  @override
  State<PantryAddIngredientSheet> createState() =>
      _PantryAddIngredientSheetState();
}

class _PantryAddIngredientSheetState extends State<PantryAddIngredientSheet> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController(
    text: '500g',
  );

  bool _loading = true;
  bool _saving = false;
  List<IngredientItem> _ingredients = <IngredientItem>[];
  IngredientItem? _selected;

  static const List<String> _quickQuantities = <String>[
    '200g',
    '500g',
    '1 kg',
    '2 quả',
    '1 bó',
    'Vừa đủ',
  ];

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() => _loading = true);
    try {
      final List<IngredientItem> list =
          await IngredientApiService.getRandomIngredients(limit: 20);
      if (!mounted) return;
      setState(() {
        _ingredients = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _search(String keyword) async {
    final String clean = keyword.trim();
    if (clean.isEmpty) {
      await _loadInitial();
      return;
    }
    setState(() => _loading = true);
    try {
      final List<IngredientItem> list =
          await IngredientApiService.searchIngredients(
            keyword: clean,
            limit: 20,
          );
      if (!mounted) return;
      setState(() {
        _ingredients = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_selected == null || _saving) return;
    final String quantity = _quantityController.text.trim();
    if (quantity.isEmpty) return;

    setState(() => _saving = true);
    try {
      await PantryApiService.upsertItem(
        ingredientId: _selected!.id,
        quantity: quantity,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không lưu được vào tủ bếp: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: const EdgeInsets.only(top: 56),
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Thêm nguyên liệu vào tủ bếp',
            style: AppTextStyles.heading(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: _search,
            onChanged: (String v) {
              if (v.trim().isEmpty) _loadInitial();
            },
            decoration: InputDecoration(
              hintText: 'Tìm nguyên liệu (vd: Thịt bò, Cà chua, Tôm...)',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_forward_rounded),
                onPressed: () => _search(_searchController.text),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 190,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _ingredients.isEmpty
                ? const Center(child: Text('Không tìm thấy nguyên liệu phù hợp.'))
                : SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _ingredients.map((IngredientItem ing) {
                        final bool isSelected = _selected?.id == ing.id;
                        return ChoiceChip(
                          selected: isSelected,
                          selectedColor: AppColors.primarySoft,
                          label: Text('${ing.icon} ${ing.name}'),
                          onSelected: (_) {
                            setState(() {
                              _selected = ing;
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          Text(
            'Định lượng',
            style: AppTextStyles.label(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _quickQuantities.map((String q) {
              return ActionChip(
                label: Text(q, style: const TextStyle(fontSize: 12)),
                onPressed: () {
                  _quantityController.text = q;
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _quantityController,
            decoration: InputDecoration(
              hintText: 'Nhập số lượng (vd: 300g, 2 quả...)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: (_selected == null || _saving) ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _selected == null
                          ? 'Chọn nguyên liệu ở trên'
                          : 'Lưu "${_selected!.name}" vào tủ bếp',
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
