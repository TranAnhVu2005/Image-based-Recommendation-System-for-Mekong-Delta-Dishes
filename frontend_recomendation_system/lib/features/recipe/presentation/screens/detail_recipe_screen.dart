import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/core/utils/ingredient_match_utils.dart';
import 'package:fe/core/utils/recipe_format_utils.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/chat/chat.dart';
import 'package:fe/features/pantry/pantry.dart';
import 'package:fe/features/recipe/data/models/recipe.dart';
import 'package:fe/features/recipe/data/models/recipe_detail.dart';
import 'package:fe/features/recipe/data/services/favorite_recipes_storage_service.dart';
import 'package:fe/features/recipe/data/services/recipe_service.dart';
import 'package:fe/shared/widgets/app_gradient_widgets.dart';
import 'package:fe/shared/widgets/app_screen_background.dart';

/// Màn hình Chi tiết công thức: hiển thị ảnh món, danh sách nguyên liệu (tô màu đã có / còn thiếu) và nút bắt đầu nấu.
class DetailRecipeScreen extends StatefulWidget {
  const DetailRecipeScreen({
    super.key,
    required this.recipeId,
    this.matchedIngredients = const <String>{},
    this.missingIngredients = const <String>{},
  });

  final String recipeId;
  final Set<String> matchedIngredients;
  final Set<String> missingIngredients;

  @override
  State<DetailRecipeScreen> createState() => _DetailRecipeScreenState();
}

class _DetailRecipeScreenState extends State<DetailRecipeScreen> {
  final RecipeService _service = const RecipeService();

  bool _isLoading = true;
  String? _error;
  RecipeDetail? _detail;
  bool _isFavorite = false;
  final Set<String> _addedToShopping = <String>{};

  Future<void> _loadFavoriteState() async {
    final bool fav = await FavoriteRecipesStorageService.isFavorite(
      widget.recipeId,
    );
    if (!mounted) return;
    setState(() => _isFavorite = fav);
  }

  Future<void> _toggleFavorite() async {
    final bool nowFav = await FavoriteRecipesStorageService.toggleFavorite(
      widget.recipeId,
    );
    if (!mounted) return;
    setState(() => _isFavorite = nowFav);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nowFav
              ? 'Đã thêm vào danh sách Món yêu thích.'
              : 'Đã bỏ khỏi danh sách Món yêu thích.',
        ),
      ),
    );
  }

  void _askOpopAboutRecipe(RecipeDetail detail) {
    final String recipeName = detail.recipe.name.trim();
    final List<String> missingNames = detail.ingredients
        .where(
          (RecipeIngredient i) =>
              _availabilityFor(i) == _IngredientAvailability.missing,
        )
        .map((RecipeIngredient i) => i.name.trim())
        .where((String n) => n.isNotEmpty)
        .toList();

    final String prompt = missingNames.isNotEmpty
        ? 'Opop ơi, mình định nấu "$recipeName" nhưng đang thiếu ${missingNames.join(", ")}. Có thể thay bằng gì và nấu sao cho đậm vị miền Tây?'
        : 'Opop ơi, chỉ mình mẹo nấu món "$recipeName" sao cho thơm ngon, chuẩn vị miền Tây với!';

    ChatPromptBus.requestPrompt(prompt);
    context.go(AppRoutes.chat);
  }

  Future<void> _addSingleMissingToShopping(
    RecipeIngredient item,
    String recipeName,
  ) async {
    final String name = item.name.trim();
    if (name.isEmpty) return;
    final int added = await ShoppingListStorageService.addItems(
      <ShoppingListItem>[
        ShoppingListItem(
          id: '${name.toLowerCase()}_${DateTime.now().microsecondsSinceEpoch}',
          name: name,
          quantity: item.displayAmount.isNotEmpty ? item.displayAmount : 'Vừa đủ',
          recipeName: recipeName,
          createdAt: DateTime.now(),
        ),
      ],
    );
    if (!mounted) return;
    setState(() => _addedToShopping.add(name.toLowerCase()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added > 0
              ? 'Đã thêm "$name" vào danh sách đi chợ.'
              : '"$name" đã có sẵn trong danh sách đi chợ.',
        ),
      ),
    );
  }

  Future<void> _addAllMissingToShopping(
    List<RecipeIngredient> missingItems,
    String recipeName,
  ) async {
    if (missingItems.isEmpty) return;
    final int now = DateTime.now().microsecondsSinceEpoch;
    final int added = await ShoppingListStorageService.addItems(
      missingItems.asMap().entries.map((entry) {
        final RecipeIngredient item = entry.value;
        return ShoppingListItem(
          id: '${item.name.toLowerCase()}_${now + entry.key}',
          name: item.name,
          quantity: item.displayAmount.isNotEmpty ? item.displayAmount : 'Vừa đủ',
          recipeName: recipeName,
          createdAt: DateTime.now(),
        );
      }).toList(),
    );
    if (!mounted) return;
    setState(() {
      for (final RecipeIngredient item in missingItems) {
        _addedToShopping.add(item.name.trim().toLowerCase());
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added > 0
              ? 'Đã thêm $added nguyên liệu thiếu vào danh sách đi chợ.'
              : 'Tất cả nguyên liệu thiếu đã có trong danh sách đi chợ.',
        ),
      ),
    );
  }

  bool get _hasPantryContext =>
      widget.matchedIngredients.isNotEmpty ||
      widget.missingIngredients.isNotEmpty;

  _IngredientAvailability _availabilityFor(RecipeIngredient item) {
    if (!_hasPantryContext) {
      return item.isOptional
          ? _IngredientAvailability.optional
          : _IngredientAvailability.required;
    }

    if (IngredientMatchUtils.matchesAny(
      item.name,
      widget.matchedIngredients,
    )) {
      return _IngredientAvailability.matched;
    }

    if (IngredientMatchUtils.matchesAny(
      item.name,
      widget.missingIngredients,
    )) {
      return _IngredientAvailability.missing;
    }

    return _IngredientAvailability.neutral;
  }

  @override
  void initState() {
    super.initState();
    _load();
    _loadFavoriteState();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final RecipeDetail detail = await _service.fetchRecipeDetail(
        widget.recipeId,
      );
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được chi tiết công thức: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const AppScreenBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_error != null) {
      return AppScreenBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.recipe);
                }
              },
            ),
          ),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body(color: AppColors.danger),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _load,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final RecipeDetail detail = _detail!;
    final Recipe recipe = detail.recipe;

    return AppScreenBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            slivers: <Widget>[
              SliverAppBar(
                expandedHeight: 280,
                pinned: true,
                stretch: true,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: IconButton(
                    tooltip: 'Quay lại',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.36),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                    ),
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                        return;
                      }
                      context.go(AppRoutes.recipe);
                    },
                  ),
                ),
                actions: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                    child: IconButton(
                      tooltip: _isFavorite
                          ? 'Bỏ khỏi Món yêu thích'
                          : 'Lưu vào Món yêu thích',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.36),
                        foregroundColor: _isFavorite
                            ? const Color(0xFFFF6B6B)
                            : Colors.white,
                      ),
                      icon: Icon(
                        _isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 20,
                      ),
                      onPressed: _toggleFavorite,
                    ),
                  ),
                ],
              backgroundColor: AppColors.primary,
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    _buildImage(recipe.imageUrl, recipe.name),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[Color(0x331B140E), Color(0xBA1B140E)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            recipe.name,
                            style: AppTextStyles.display(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: <Widget>[
                              _metaChip(
                                Icons.timer,
                                '${recipe.cookTimeMinutes} phút',
                              ),
                              _metaChip(
                                Icons.people_outline,
                                '${detail.servings ?? recipe.servings} người',
                              ),
                              _metaChip(
                                Icons.speed,
                                RecipeFormatUtils.formatDifficulty(
                                  recipe.difficulty,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (recipe.description.isNotEmpty) ...<Widget>[
                      Text(
                        recipe.description,
                        style: AppTextStyles.body(
                          fontSize: 15,
                          height: 1.55,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (detail.dietTags.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: detail.dietTags
                            .map(
                              (String tag) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primarySoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  tag,
                                  style: AppTextStyles.caption(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    const SizedBox(height: 16),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _askOpopAboutRecipe(detail),
                      child: GradientBorderCard(
                        gradient: AppGradients.brand,
                        borderWidth: 1.5,
                        borderRadius: 20,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: <Widget>[
                            ClipOval(
                              child: Image.asset(
                                AppAssets.opopWelcome,
                                width: 42,
                                height: 42,
                                fit: BoxFit.cover,
                                cacheWidth: 120,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Hỏi Opop về món này',
                                    style: AppTextStyles.label(
                                      fontSize: 14,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Thiếu nguyên liệu hoặc cần mẹo nêm nếm? Hỏi ngay!',
                                    style: AppTextStyles.caption(
                                      fontSize: 12,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 15,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _sectionCard(
                      title: _hasPantryContext
                          ? 'Nguyên liệu (${detail.ingredients.length}) — có / thiếu'
                          : 'Nguyên liệu (${detail.ingredients.length})',
                      child: Column(
                        children: <Widget>[
                          ...detail.ingredients.map((RecipeIngredient item) {
                            final _IngredientAvailability availability =
                                _availabilityFor(item);
                            final bool alreadyInShopping = _addedToShopping
                                .contains(item.name.trim().toLowerCase());
                            final Color backgroundColor = switch (availability) {
                              _IngredientAvailability.matched =>
                                AppColors.primarySoft,
                              _IngredientAvailability.missing =>
                                AppColors.accentSoft,
                              _IngredientAvailability.optional =>
                                AppColors.surfaceMuted,
                              _IngredientAvailability.required =>
                                AppColors.primarySoft,
                              _IngredientAvailability.neutral =>
                                AppColors.surfaceMuted,
                            };
                            final IconData icon = switch (availability) {
                              _IngredientAvailability.matched =>
                                Icons.check_circle,
                              _IngredientAvailability.missing =>
                                Icons.shopping_cart_outlined,
                              _IngredientAvailability.optional =>
                                Icons.check_box_outline_blank,
                              _IngredientAvailability.required =>
                                Icons.check_circle,
                              _IngredientAvailability.neutral =>
                                Icons.circle_outlined,
                            };
                            final Color iconColor = switch (availability) {
                              _IngredientAvailability.matched =>
                                AppColors.primary,
                              _IngredientAvailability.missing =>
                                AppColors.accent,
                              _IngredientAvailability.optional =>
                                AppColors.inkSecondary,
                              _IngredientAvailability.required =>
                                AppColors.primary,
                              _IngredientAvailability.neutral =>
                                AppColors.inkMuted,
                            };

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: backgroundColor,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: <Widget>[
                                  Icon(icon, color: iconColor, size: 18),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      item.name.isNotEmpty
                                          ? item.name
                                          : 'Nguyên liệu',
                                      style: AppTextStyles.body(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ),
                                  if (availability ==
                                      _IngredientAvailability.missing)
                                    InkWell(
                                      borderRadius: BorderRadius.circular(999),
                                      onTap: () => _addSingleMissingToShopping(
                                        item,
                                        recipe.name,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: alreadyInShopping
                                              ? AppColors.primarySoft
                                              : AppColors.surface,
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(
                                            color: alreadyInShopping
                                                ? AppColors.primaryBorder
                                                : AppColors.accentBorder,
                                          ),
                                        ),
                                        child: Text(
                                          alreadyInShopping
                                              ? 'Đã thêm'
                                              : '+ Đi chợ',
                                          style: AppTextStyles.caption(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: alreadyInShopping
                                                ? AppColors.primary
                                                : AppColors.accent,
                                          ),
                                        ),
                                      ),
                                    )
                                  else if (availability ==
                                      _IngredientAvailability.matched)
                                    Text(
                                      'Đã có',
                                      style: AppTextStyles.caption(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    )
                                  else if (item.displayAmount.isNotEmpty)
                                    Text(
                                      item.displayAmount,
                                      style: AppTextStyles.mono(
                                        fontSize: 12,
                                        color: AppColors.inkSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }),
                          Builder(
                            builder: (_) {
                              final List<RecipeIngredient> missingList = detail
                                  .ingredients
                                  .where(
                                    (RecipeIngredient i) =>
                                        _availabilityFor(i) ==
                                        _IngredientAvailability.missing,
                                  )
                                  .toList();
                              if (missingList.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => _addAllMissingToShopping(
                                      missingList,
                                      recipe.name,
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.accent,
                                      side: const BorderSide(
                                        color: AppColors.accentBorder,
                                      ),
                                      backgroundColor: AppColors.accentSoft,
                                      minimumSize: const Size.fromHeight(44),
                                    ),
                                    icon: const Icon(
                                      Icons.add_shopping_cart_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      'Thêm ${missingList.length} nguyên liệu thiếu vào đi chợ',
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _sectionCard(
                      title: 'Các bước nấu (${detail.steps.length})',
                      trailing: detail.steps.isEmpty
                          ? null
                          : TextButton(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () {
                                context.push(
                                  '${AppRoutes.detailStepBase}/${Uri.encodeComponent(widget.recipeId)}?step=0',
                                );
                              },
                              child: Text(
                                'Từng bước',
                                style: AppTextStyles.label(
                                  color: AppColors.accent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                      child: detail.steps.isEmpty
                          ? Text(
                              'Công thức này chưa cập nhật các bước nấu.',
                              style: AppTextStyles.body(
                                fontSize: 13.5,
                                color: AppColors.inkSecondary,
                              ),
                            )
                          : Column(
                              children: detail.steps.map((RecipeStep step) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Container(
                                        width: 30,
                                        height: 30,
                                        decoration: const BoxDecoration(
                                          color: AppColors.primary,
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '${step.stepNumber == 0 ? '?' : step.stepNumber}',
                                          style: AppTextStyles.label(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            if (step.title.isNotEmpty)
                                              Text(
                                                step.title,
                                                style: AppTextStyles.label(
                                                  fontWeight: FontWeight.w600,
                                                  color: AppColors.ink,
                                                ),
                                              ),
                                            Text(
                                              step.description,
                                              style: AppTextStyles.body(
                                                fontSize: 14,
                                                height: 1.5,
                                                color: AppColors.ink,
                                              ),
                                            ),
                                            if (step.durationMinutes != null ||
                                                (step.tip ?? '').isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 6,
                                                ),
                                                child: Wrap(
                                                  spacing: 8,
                                                  runSpacing: 6,
                                                  children: <Widget>[
                                                    if (step.durationMinutes !=
                                                        null)
                                                      Text(
                                                        '${step.durationMinutes} phút',
                                                        style: AppTextStyles.caption(
                                                          fontSize: 12,
                                                          color: AppColors.inkSecondary,
                                                        ),
                                                      ),
                                                    if ((step.tip ?? '')
                                                        .isNotEmpty)
                                                      Text(
                                                        'Mẹo: ${step.tip}',
                                                        style: AppTextStyles.caption(
                                                          fontSize: 12,
                                                          color: AppColors.accent,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: detail.steps.isEmpty
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.98),
                border: const Border(
                  top: BorderSide(color: AppColors.border, width: 0.9),
                ),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x143D2B1F),
                    blurRadius: 14,
                    offset: Offset(0, -3),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        context.push(
                          '${AppRoutes.detailStepBase}/${Uri.encodeComponent(widget.recipeId)}?step=0',
                        );
                      },
                      icon: const Icon(Icons.play_arrow_rounded, size: 22),
                      label: Text(
                        'Bắt đầu nấu (${detail.steps.length} bước)',
                        style: AppTextStyles.label(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.heading(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _metaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x3D1B140E),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x47FFFDF9), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppTextStyles.caption(color: Colors.white, fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  Widget _buildImage(String rawUrl, String recipeName) {
    final String url = RecipeImageUtils.resolveRecipeImageUrl(
      rawUrl: rawUrl,
      recipeName: recipeName,
    );

    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Image.asset(
          AppAssets.feastBanner,
          fit: BoxFit.cover,
          cacheWidth: 960,
        );
      },
    );
  }
}

enum _IngredientAvailability {
  matched,
  missing,
  optional,
  required,
  neutral,
}
