import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/core/utils/recipe_format_utils.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/ingredient/ingredient.dart';
import 'package:fe/features/pantry/data/models/pantry_item.dart';
import 'package:fe/features/pantry/data/services/pantry_api_service.dart';
import 'package:fe/features/recipe/recipe.dart';
import 'package:fe/shared/widgets/app_screen_background.dart';

class PantryScreen extends StatefulWidget {
  const PantryScreen({super.key});

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  bool _isLoading = true;
  bool _isSuggesting = false;
  String? _error;
  List<PantryItem> _items = <PantryItem>[];

  @override
  void initState() {
    super.initState();
    _loadPantry();
  }

  Future<void> _loadPantry() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final List<PantryItem> items = await PantryApiService.fetchPantry();
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được dữ liệu tủ lạnh: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteItem(PantryItem item) async {
    try {
      await PantryApiService.deleteItem(pantryItemId: item.id);
      if (!mounted) return;
      setState(() {
        _items = _items.where((PantryItem e) => e.id != item.id).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã xóa "${item.displayName}" khỏi tủ lạnh.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không xóa được nguyên liệu: $e')),
      );
    }
  }

  Future<void> _openEditQuantityDialog(PantryItem item) async {
    final TextEditingController controller = TextEditingController(
      text: item.quantity,
    );
    final String? updated = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('Cập nhật số lượng ${item.displayName}'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Ví dụ: 500g, 3 quả, 1 bó...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () {
                final String val = controller.text.trim();
                if (val.isEmpty) return;
                Navigator.of(dialogContext).pop(val);
              },
              child: const Text('Lưu'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (updated == null || updated.isEmpty) return;

    try {
      await PantryApiService.upsertItem(
        ingredientId: item.ingredientId,
        quantity: updated,
      );
      await _loadPantry();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cập nhật thất bại: $e')),
      );
    }
  }

  Future<void> _openAddIngredientSheet() async {
    final bool? added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) => const _AddPantryItemSheet(),
    );
    if (added == true) {
      await _loadPantry();
    }
  }

  Future<void> _suggestFromPantry() async {
    if (_items.isEmpty || _isSuggesting) return;

    final List<String> ingredientNames = _items
        .map((PantryItem e) => e.displayName)
        .where((String n) => n.isNotEmpty)
        .toSet()
        .toList();

    setState(() {
      _isSuggesting = true;
    });

    try {
      final RecipeSuggestion suggestion =
          await RecipeSuggestionApiService.suggestRecipes(
            ingredients: ingredientNames,
          );
      if (!mounted) return;
      setState(() {
        _isSuggesting = false;
      });
      await _showSuggestionSheet(suggestion);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSuggesting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không gợi ý được món ăn: $e')),
      );
    }
  }

  Future<void> _showSuggestionSheet(RecipeSuggestion suggestion) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        final List<AlternativeRecipe> allOptions = <AlternativeRecipe>[
          if (suggestion.bestRecipe != null)
            AlternativeRecipe(
              id: suggestion.recipeId ?? '',
              name: suggestion.bestRecipe!,
              cookTimeMinutes: suggestion.cookTimeMinutes,
              difficulty: suggestion.difficulty,
              imageUrl: suggestion.imageUrl,
              matchedCount: suggestion.matchedIngredients.length,
              missingCount: suggestion.missingIngredients.length,
              matchedIngredients: suggestion.matchedIngredients,
              missingIngredients: suggestion.missingIngredients,
            ),
          ...suggestion.alternativeRecipes,
        ].where((AlternativeRecipe item) => item.id.isNotEmpty).toList();

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (_, ScrollController scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Gợi ý món từ tủ lạnh',
                  style: AppTextStyles.heading(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if (suggestion.reason != null &&
                    suggestion.reason!.trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    suggestion.reason!,
                    style: AppTextStyles.body(
                      fontSize: 13,
                      color: AppColors.inkSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                if (allOptions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Chưa tìm thấy món phù hợp với nguyên liệu trong tủ lạnh.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...allOptions.map((AlternativeRecipe option) {
                    final String imgUrl = RecipeImageUtils.resolveRecipeImageUrl(
                      rawUrl: option.imageUrl ?? '',
                      recipeName: option.name,
                    );
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          context.push(
                            AppRoutes.detailRecipeLocation(
                              recipeId: option.id,
                              matched: option.matchedIngredients,
                              missing: option.missingIngredients,
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: AppDecorations.card(
                            radius: 16,
                            color: AppColors.surfaceMuted,
                          ),
                          child: Row(
                            children: <Widget>[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  imgUrl,
                                  width: 68,
                                  height: 68,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Image.asset(
                                    AppAssets.feastBanner,
                                    width: 68,
                                    height: 68,
                                    fit: BoxFit.cover,
                                    cacheWidth: 180,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      option.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.dishTitle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${option.cookTimeMinutes ?? 20} phút • ${RecipeFormatUtils.formatDifficulty(option.difficulty ?? 'medium')}',
                                      style: AppTextStyles.caption(
                                        fontSize: 12.5,
                                        color: AppColors.inkSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Khớp ${option.matchedCount} nguyên liệu • Thiếu ${option.missingCount}',
                                      style: AppTextStyles.caption(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.inkMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        RefreshIndicator(
          onRefresh: _loadPantry,
          child: _buildBody(),
        ),
        if (!_isLoading && _error == null && _items.isNotEmpty)
          Positioned(
            right: 18,
            bottom: 18,
            child: FloatingActionButton.extended(
              heroTag: 'pantry-add-fab',
              onPressed: _openAddIngredientSheet,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 4,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                'Thêm nguyên liệu',
                style: AppTextStyles.label(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.dangerSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.dangerBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _error!,
                  style: AppTextStyles.body(color: AppColors.danger),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _loadPantry,
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 100),
        children: <Widget>[
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: AppDecorations.card(radius: 24),
            child: Column(
              children: <Widget>[
                SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Image.asset(
                        AppAssets.feastBanner,
                        fit: BoxFit.cover,
                        cacheWidth: 960,
                        errorBuilder: (_, _, _) => const ColoredBox(
                          color: AppColors.primarySoft,
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Color(0x261B140E),
                              Color(0x9918261C),
                            ],
                          ),
                        ),
                      ),
                      const Center(
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: Color(0xEDFFFDF9),
                          child: Icon(
                            Icons.kitchen_rounded,
                            size: 28,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  child: Column(
                    children: <Widget>[
                      Text(
                        'Tủ lạnh đang trống',
                        style: AppTextStyles.heading(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Thêm các nguyên liệu bạn đang có sẵn để hệ thống gợi ý mâm cơm truyền thống phù hợp ngay lập tức.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body(
                          fontSize: 13.5,
                          color: AppColors.inkSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: _openAddIngredientSheet,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Thêm nguyên liệu đầu tiên'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
      children: <Widget>[
        AppFeastBannerCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Đang có ${_items.length} nguyên liệu sẵn trong bếp',
                style: AppTextStyles.heading(
                  color: AppColors.surface,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Nhấn bên dưới để hệ thống gợi ý món ăn khớp nhiều nguyên liệu nhất.',
                style: AppTextStyles.body(
                  color: AppColors.canvas.withValues(alpha: 0.92),
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSuggesting ? null : _suggestFromPantry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.primaryDark,
                    minimumSize: const Size(0, 44),
                  ),
                  icon: _isSuggesting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(
                    _isSuggesting
                        ? 'Đang tìm món phù hợp...'
                        : 'Gợi ý món từ tủ lạnh',
                    style: AppTextStyles.label(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ..._items.map((PantryItem item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: AppDecorations.card(radius: 18),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      item.displayIcon,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          item.displayName,
                          style: AppTextStyles.label(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                item.quantity,
                                style: AppTextStyles.caption(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            if (item.categoryName != null &&
                                item.categoryName!.isNotEmpty)
                              Text(
                                item.categoryName!,
                                style: AppTextStyles.caption(
                                  fontSize: 12,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sửa số lượng',
                    onPressed: () => _openEditQuantityDialog(item),
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Xóa nguyên liệu',
                    onPressed: () => _deleteItem(item),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _AddPantryItemSheet extends StatefulWidget {
  const _AddPantryItemSheet();

  @override
  State<_AddPantryItemSheet> createState() => _AddPantryItemSheetState();
}

class _AddPantryItemSheetState extends State<_AddPantryItemSheet> {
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
        SnackBar(content: Text('Không lưu được vào tủ lạnh: $e')),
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
            'Thêm nguyên liệu vào tủ lạnh',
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
                          : 'Lưu "${_selected!.name}" vào tủ lạnh',
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
