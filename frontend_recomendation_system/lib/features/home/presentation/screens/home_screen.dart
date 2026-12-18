import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/core/utils/ingredient_icon_utils.dart';
import 'package:fe/core/utils/recipe_format_utils.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/ingredient/ingredient.dart';
import 'package:fe/features/recipe/recipe.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _ingredientError;

  List<IngredientItem> _popularIngredients = const <IngredientItem>[];
  List<Recipe> _featuredRecipes = const <Recipe>[];

  void _openHomeSearch() {
    if (_loading) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return _HomeSearchSheet(
          ingredients: _popularIngredients,
          recipes: _featuredRecipes,
          onTapIngredient: (IngredientItem item) {
            Navigator.of(context).pop();
            this.context.go(
              '/recipe?ingredient=${Uri.encodeComponent(item.name)}',
            );
          },
          onTapRecipe: (Recipe recipe) {
            Navigator.of(context).pop();
            this.context.push(
              '${AppRoutes.detailRecipeBase}/${Uri.encodeComponent(recipe.id)}',
            );
          },
        );
      },
    );
  }

  void _goRecipeByIngredient(IngredientItem item) {
    context.go('/recipe?ingredient=${Uri.encodeComponent(item.name)}');
  }

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    setState(() {
      _loading = true;
      _ingredientError = null;
    });

    try {
      debugPrint('[Home] Loading data from ${ApiConfig.baseUrl}');
      final List<dynamic> results =
          await Future.wait<dynamic>(<Future<dynamic>>[
            IngredientApiService.getRandomIngredients(
              limit: 20,
              datasetOnly: true,
            ),
            RecipeService.getRandomRecipes(limit: 4),
          ]);

      final List<IngredientItem> rawItems = results[0] as List<IngredientItem>;
      final List<IngredientItem> datasetItems = rawItems
          .where(
            (IngredientItem item) =>
                IngredientIconUtils.isDatasetIngredient(item.name),
          )
          .take(12)
          .toList();
      final List<IngredientItem> items = datasetItems.isNotEmpty
          ? datasetItems
          : rawItems.take(12).toList();
      final List<Recipe> recipes = results[1] as List<Recipe>;

      debugPrint(
        '[Home] API success: ingredients=${items.length}, recipes=${recipes.length}',
      );

      if (!mounted) return;
      setState(() {
        _popularIngredients = items;
        _featuredRecipes = recipes;
        _loading = false;
      });
    } catch (e) {
      debugPrint('[Home] API failed: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _ingredientError = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: _loadHomeData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: <Widget>[
            _SearchBox(onTap: _openHomeSearch),
            const SizedBox(height: 16),
            _ScanCtaCard(onOpenCamera: () => context.go(AppRoutes.scan)),
            const SizedBox(height: 22),
            _SectionTitle(
              title: 'Nguyên liệu chính',
              trailingText: 'Đổi gợi ý',
              onTrailingTap: _loadHomeData,
            ),
            const SizedBox(height: 12),
            _buildIngredientsSection(),
            const SizedBox(height: 24),
            _SectionTitle(
              title: 'Gợi ý hôm nay',
              trailingText: 'Xem thêm',
              onTrailingTap: () => context.go(AppRoutes.recipe),
            ),
            const SizedBox(height: 12),
            if (_loading)
              ...List<Widget>.generate(
                3,
                (_) => const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: _RecipeSkeletonCard(),
                ),
              )
            else
              ..._featuredRecipes.map(
                (Recipe recipe) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _RecipeCard(
                    recipe: recipe,
                    onTap: () => context.push(
                      '${AppRoutes.detailRecipeBase}/${Uri.encodeComponent(recipe.id)}',
                    ),
                  ),
                ),
              ),
            if (!_loading && _featuredRecipes.isEmpty)
              const _EmptyHint(
                message: 'Chưa có công thức nổi bật từ hệ thống.',
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientsSection() {
    if (_loading) {
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 8,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.82,
        ),
        itemBuilder: (BuildContext context, int index) =>
            const _IngredientSkeletonCard(),
      );
    }

    if (_ingredientError != null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          border: Border.all(color: AppColors.dangerBorder),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Không tải được danh sách nguyên liệu.',
              style: AppTextStyles.label(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _ingredientError!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption(
                color: AppColors.danger,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    final List<IngredientItem> items = _popularIngredients;
    if (items.isEmpty) {
      return const _EmptyHint(message: 'Chưa có nguyên liệu từ hệ thống.');
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.82,
      ),
      itemBuilder: (_, int index) => _IngredientCard(
        item: items[index],
        onTap: () => _goRecipeByIngredient(items[index]),
      ),
    );
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(18),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 50,
          decoration: AppDecorations.card(radius: 18),
          child: Row(
            children: <Widget>[
              const SizedBox(width: 14),
              const Icon(Icons.search_rounded, color: AppColors.primary),
              const SizedBox(width: 10),
              Text(
                'Tìm món ăn hoặc nguyên liệu...',
                style: AppTextStyles.body(
                  color: AppColors.inkMuted,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanCtaCard extends StatelessWidget {
  const _ScanCtaCard({required this.onOpenCamera});

  final VoidCallback onOpenCamera;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecorations.card(radius: 22),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              height: 156,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.asset(
                    AppAssets.feastBanner,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    cacheWidth: 1080,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: <Color>[
                            AppColors.primary,
                            AppColors.primaryDark,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 40,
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
                    'Hôm nay nấu gì nhỉ?',
                    style: AppTextStyles.display(
                      color: AppColors.ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Cho tôi xem ké gian bếp của bạn nào!!!',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body(
                      color: AppColors.inkMuted,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[
                          AppColors.primary,
                          AppColors.primaryDark,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const <BoxShadow>[
                        BoxShadow(
                          color: Color(0x2E2D5A3D),
                          blurRadius: 12,
                          offset: Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onOpenCamera,
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          height: 46,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              const Icon(
                                Icons.photo_camera_rounded,
                                size: 19,
                                color: AppColors.surface,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Chụp ảnh các nguyên liệu ngay',
                                style: AppTextStyles.label(
                                  color: AppColors.surface,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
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
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.trailingText,
    required this.onTrailingTap,
  });

  final String title;
  final String trailingText;
  final VoidCallback onTrailingTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(
          title,
          style: AppTextStyles.heading(
            color: AppColors.ink,
            fontSize: 18.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        InkWell(
          onTap: onTrailingTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              trailingText,
              style: AppTextStyles.label(
                color: AppColors.accent,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _IngredientCard extends StatelessWidget {
  const _IngredientCard({required this.item, required this.onTap});

  final IngredientItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: AppDecorations.card(radius: 18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(item.icon, style: const TextStyle(fontSize: 22)),
              ),
              const SizedBox(height: 6),
              Flexible(
                child: Text(
                  item.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption(
                    color: AppColors.ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeSearchSheet extends StatefulWidget {
  const _HomeSearchSheet({
    required this.ingredients,
    required this.recipes,
    required this.onTapIngredient,
    required this.onTapRecipe,
  });

  final List<IngredientItem> ingredients;
  final List<Recipe> recipes;
  final void Function(IngredientItem) onTapIngredient;
  final void Function(Recipe) onTapRecipe;

  @override
  State<_HomeSearchSheet> createState() => _HomeSearchSheetState();
}

class _HomeSearchSheetState extends State<_HomeSearchSheet> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String q = _query.trim().toLowerCase();
    final List<IngredientItem> ingredientResults = q.isEmpty
        ? widget.ingredients
        : widget.ingredients
              .where(
                (IngredientItem item) => item.name.toLowerCase().contains(q),
              )
              .toList();
    final List<Recipe> recipeResults = q.isEmpty
        ? widget.recipes
        : widget.recipes
              .where((Recipe item) => item.name.toLowerCase().contains(q))
              .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.55,
      maxChildSize: 0.92,
      builder: (_, ScrollController scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                onChanged: (String value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Tìm nguyên liệu hoặc món ăn...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.primary,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceMuted,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Nguyên liệu',
                style: AppTextStyles.heading(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              if (ingredientResults.isEmpty)
                Text(
                  'Không có nguyên liệu phù hợp.',
                  style: AppTextStyles.body(color: AppColors.inkSecondary),
                )
              else
                ...ingredientResults.map((IngredientItem item) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(
                      item.icon,
                      style: const TextStyle(fontSize: 24),
                    ),
                    title: Text(item.name),
                    subtitle: const Text('Xem công thức theo nguyên liệu này'),
                    onTap: () => widget.onTapIngredient(item),
                  );
                }),
              const SizedBox(height: 10),
              Text(
                'Món ăn',
                style: AppTextStyles.heading(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              if (recipeResults.isEmpty)
                Text(
                  'Không có món ăn phù hợp.',
                  style: AppTextStyles.body(color: AppColors.inkSecondary),
                )
              else
                ...recipeResults.map((Recipe item) {
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.restaurant_menu),
                    title: Text(item.name),
                    subtitle: Text(
                      '${item.cookTimeMinutes} phút • ${RecipeFormatUtils.formatDifficulty(item.difficulty)}',
                    ),
                    onTap: () => widget.onTapRecipe(item),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({required this.recipe, required this.onTap});

  final Recipe recipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String imageUrl = RecipeImageUtils.resolveRecipeImageUrl(
      rawUrl: recipe.imageUrl,
      recipeName: recipe.name,
    );
    final String difficultyLabel = RecipeFormatUtils.formatDifficulty(
      recipe.difficulty,
    );
    final Color difficultyBg = RecipeFormatUtils.difficultyBadgeColor(
      recipe.difficulty,
    );
    final Color difficultyFg = RecipeFormatUtils.difficultyTextColor(
      recipe.difficulty,
    );

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: AppDecorations.card(radius: 20),
          child: Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Image.asset(
                          AppAssets.feastBanner,
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                          cacheWidth: 200,
                        ),
                      )
                    : Image.asset(
                        AppAssets.feastBanner,
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                        cacheWidth: 200,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            recipe.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.dishTitle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (recipe.isFeatured) ...<Widget>[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Icon(
                              Icons.star_rounded,
                              size: 13,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: difficultyBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            difficultyLabel,
                            style: AppTextStyles.caption(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: difficultyFg,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.schedule_rounded,
                              size: 13.5,
                              color: AppColors.inkSecondary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${recipe.cookTimeMinutes} phút',
                              style: AppTextStyles.caption(
                                fontSize: 12,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.people_outline_rounded,
                              size: 13.5,
                              color: AppColors.inkSecondary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${recipe.servings} người',
                              style: AppTextStyles.caption(
                                fontSize: 12,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(
        radius: 16,
        color: AppColors.surfaceMuted,
      ),
      child: Text(
        message,
        style: AppTextStyles.body(color: AppColors.inkSecondary),
      ),
    );
  }
}

class _IngredientSkeletonCard extends StatelessWidget {
  const _IngredientSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const _PulseSkeleton(borderRadius: 16, child: SizedBox.expand());
  }
}

class _RecipeSkeletonCard extends StatelessWidget {
  const _RecipeSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const _PulseSkeleton(
      borderRadius: 16,
      child: SizedBox(height: 84, width: double.infinity),
    );
  }
}

class _PulseSkeleton extends StatefulWidget {
  const _PulseSkeleton({required this.child, this.borderRadius = 12});

  final Widget child;
  final double borderRadius;

  @override
  State<_PulseSkeleton> createState() => _PulseSkeletonState();
}

class _PulseSkeletonState extends State<_PulseSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
      lowerBound: 0.45,
      upperBound: 1,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? _) {
        return Opacity(
          opacity: _controller.value,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(widget.borderRadius),
            ),
            child: widget.child,
          ),
        );
      },
    );
  }
}
