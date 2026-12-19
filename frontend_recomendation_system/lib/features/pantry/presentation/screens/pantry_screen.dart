import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/core/utils/recipe_format_utils.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/pantry/data/models/pantry_item.dart';
import 'package:fe/features/pantry/data/services/pantry_api_service.dart';
import 'package:fe/features/pantry/presentation/widgets/pantry_add_ingredient_sheet.dart';
import 'package:fe/features/recipe/recipe.dart';

/// Màn hình "Tủ bếp của tôi": quản lý nguyên liệu sẵn có (`/api/pantry`), minh họa kệ gỗ `shelf.png`
/// và gợi ý món nấu được ngay từ các nguyên liệu đã lưu.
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
        _error = 'Không tải được dữ liệu tủ bếp: $e';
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
        SnackBar(content: Text('Đã xóa "${item.displayName}" khỏi tủ bếp.')),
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
      builder: (BuildContext context) => const PantryAddIngredientSheet(),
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
                  'Món nấu được từ tủ bếp',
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
                      'Chưa tìm thấy món phù hợp với nguyên liệu trong tủ bếp.',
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
                  height: 176,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Image.asset(
                        AppAssets.pantryShelf,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, -0.05),
                        cacheWidth: 1080,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, _, _) => const ColoredBox(
                          color: AppColors.primarySoft,
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 36,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                AppColors.surface.withValues(alpha: 0.0),
                                AppColors.surface.withValues(alpha: 0.45),
                              ],
                            ),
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
                        'Tủ bếp đang trống',
                        style: AppTextStyles.heading(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Thêm nguyên liệu nhà đang có để tìm nhanh mâm cơm ngon mỗi ngày.',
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
        Container(
          decoration: AppDecorations.card(radius: 22),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  height: 148,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Image.asset(
                        AppAssets.pantryShelf,
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, -0.05),
                        cacheWidth: 1080,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, _, _) => const ColoredBox(
                          color: AppColors.primarySoft,
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 36,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                AppColors.surface.withValues(alpha: 0.0),
                                AppColors.surface.withValues(alpha: 0.45),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Đang có ${_items.length} nguyên liệu trong bếp',
                        style: AppTextStyles.display(
                          color: AppColors.ink,
                          fontSize: 18.5,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Lưu sẵn nguyên liệu nhà có để tìm nhanh món nấu được ngay.',
                        style: AppTextStyles.body(
                          color: AppColors.inkSecondary,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isSuggesting ? null : _suggestFromPantry,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.surface,
                            elevation: 0,
                            minimumSize: const Size(double.infinity, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: _isSuggesting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.restaurant_menu_rounded,
                                  size: 18,
                                ),
                          label: Text(
                            _isSuggesting
                                ? 'Đang tìm món phù hợp...'
                                : 'Tìm món nấu được ngay',
                            style: AppTextStyles.label(
                              color: AppColors.surface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
