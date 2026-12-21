import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/core/utils/recipe_format_utils.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/recipe/data/models/recipe.dart';
import 'package:fe/features/recipe/data/services/favorite_recipes_storage_service.dart';
import 'package:fe/features/recipe/data/services/recipe_service.dart';

/// Màn hình Kho công thức: tra cứu 96 món ăn truyền thống ĐBSCL theo từ khóa, độ khó, nổi bật hoặc nguyên liệu.
class RecipeScreen extends StatefulWidget {
  const RecipeScreen({super.key, this.initialIngredient});

  final String? initialIngredient;

  @override
  State<RecipeScreen> createState() => _RecipeScreenState();
}

class _RecipeScreenState extends State<RecipeScreen> {
  final RecipeService _recipeService = const RecipeService();
  final TextEditingController _searchController = TextEditingController();

  final List<Recipe> _recipes = <Recipe>[];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;

  int _currentPage = 1;
  int _totalCount = 0;
  bool _hasNextPage = true;

  String _selectedFilter = 'Tất cả';
  String? _activeIngredientFilter;
  Set<String> _favoriteIds = <String>{};

  @override
  void initState() {
    super.initState();
    final String initial = (widget.initialIngredient ?? '').trim();
    _activeIngredientFilter = initial.isEmpty ? null : initial;
    FavoriteRecipesStorageService.favoriteIdsNotifier.addListener(
      _onFavoritesChanged,
    );
    _loadFavorites();
    _loadRecipes(reset: true);
  }

  void _onFavoritesChanged() {
    if (!mounted) return;
    final Set<String> nextIds =
        FavoriteRecipesStorageService.favoriteIdsNotifier.value;
    final bool isFavoritesTab = _selectedFilter == 'Yêu thích';
    final bool hasNewFavorite =
        isFavoritesTab &&
        nextIds.any(
          (String id) => !_recipes.any((Recipe r) => r.id == id),
        );

    setState(() {
      _favoriteIds = nextIds;
      if (isFavoritesTab) {
        _recipes.removeWhere((Recipe r) => !nextIds.contains(r.id));
        _totalCount = _recipes.length;
      }
    });

    if (hasNewFavorite && !_isLoading) {
      _loadRecipes(reset: true);
    }
  }

  Future<void> _loadFavorites() async {
    final Set<String> ids =
        await FavoriteRecipesStorageService.loadFavoriteIds();
    if (!mounted) return;
    setState(() => _favoriteIds = ids);
  }

  Future<void> _toggleRecipeFavorite(String recipeId) async {
    final bool nowFav = await FavoriteRecipesStorageService.toggleFavorite(
      recipeId,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nowFav
              ? 'Đã thêm vào Món yêu thích.'
              : 'Đã bỏ khỏi Món yêu thích.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant RecipeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final String next = (widget.initialIngredient ?? '').trim();
    final String prev = (oldWidget.initialIngredient ?? '').trim();
    if (next != prev) {
      setState(() {
        _activeIngredientFilter = next.isEmpty ? null : next;
      });
      _loadRecipes(reset: true);
    }
  }

  @override
  void dispose() {
    FavoriteRecipesStorageService.favoriteIdsNotifier.removeListener(
      _onFavoritesChanged,
    );
    _searchController.dispose();
    super.dispose();
  }

  void _clearIngredientFilter() {
    setState(() {
      _activeIngredientFilter = null;
    });
    context.go(AppRoutes.recipe);
    _loadRecipes(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => _loadRecipes(reset: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildSearchBox(),
            if (_activeIngredientFilter != null) ...<Widget>[
              const SizedBox(height: 12),
              _buildActiveIngredientBanner(),
            ],
            const SizedBox(height: 14),
            _buildFilterButtons(),
            if (!_isLoading && _errorMessage == null) ...<Widget>[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Tìm thấy $_totalCount công thức',
                  style: AppTextStyles.label(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            _buildRecipeList(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _loadRecipes(reset: true),
          decoration: InputDecoration(
            hintText: 'Tìm kiếm món ăn...',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.primary,
            ),
            suffixIcon: IconButton(
              tooltip: 'Xóa từ khóa',
              icon: const Icon(Icons.close_rounded, color: AppColors.inkMuted),
              onPressed: () {
                if (_searchController.text.isEmpty) return;
                _searchController.clear();
                _loadRecipes(reset: true);
              },
            ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveIngredientBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primaryBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.eco_outlined, size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Nguyên liệu: $_activeIngredientFilter',
                style: AppTextStyles.label(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: _clearIngredientFilter,
              borderRadius: BorderRadius.circular(999),
              child: const Padding(
                padding: EdgeInsets.all(2),
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterButtons() {
    const List<String> filters = <String>[
      'Tất cả',
      'Yêu thích',
      'Dễ',
      'Trung bình',
      'Khó',
      'Nổi bật',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List<Widget>.generate(filters.length, (int index) {
            final String filter = filters[index];
            final bool isSelected = _selectedFilter == filter;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(
                  filter,
                  style: AppTextStyles.label(
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.ink,
                  ),
                ),
                selected: isSelected,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.surface,
                side: isSelected
                    ? BorderSide.none
                    : const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                onSelected: (bool selected) {
                  if (!selected || _selectedFilter == filter) return;
                  setState(() {
                    _selectedFilter = filter;
                  });
                  _loadRecipes(reset: true);
                },
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildRecipeList() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.only(top: 48),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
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
                _errorMessage!,
                style: AppTextStyles.body(color: AppColors.danger),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => _loadRecipes(reset: true),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    if (_recipes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: AppDecorations.card(radius: 20),
          child: Column(
            children: <Widget>[
              const Icon(
                Icons.restaurant_menu_rounded,
                size: 40,
                color: AppColors.inkMuted,
              ),
              const SizedBox(height: 10),
              Text(
                _activeIngredientFilter != null
                    ? 'Không tìm thấy công thức chứa "$_activeIngredientFilter".'
                    : 'Không tìm thấy công thức phù hợp.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body(
                  fontSize: 14,
                  color: AppColors.inkSecondary,
                ),
              ),
              if (_activeIngredientFilter != null ||
                  _searchController.text.isNotEmpty ||
                  _selectedFilter != 'Tất cả') ...<Widget>[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _selectedFilter = 'Tất cả';
                      _activeIngredientFilter = null;
                    });
                    context.go(AppRoutes.recipe);
                    _loadRecipes(reset: true);
                  },
                  child: const Text('Xóa bộ lọc'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: <Widget>[
          ...List<Widget>.generate(_recipes.length, (int index) {
            final Recipe recipe = _recipes[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == _recipes.length - 1 ? 0 : 16,
              ),
              child: _buildRecipeCard(recipe: recipe),
            );
          }),
          const SizedBox(height: 16),
          if (_hasNextPage)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _isLoadingMore ? null : _loadMore,
                child: _isLoadingMore
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Tải thêm công thức'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecipeCard({required Recipe recipe}) {
    final String image = RecipeImageUtils.resolveRecipeImageUrl(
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
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          if (recipe.id.isEmpty) return;
          context.push(
            '${AppRoutes.detailRecipeBase}/${Uri.encodeComponent(recipe.id)}',
          );
        },
        child: Container(
          decoration: AppDecorations.card(radius: 22),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Stack(
                children: <Widget>[
                  _buildRecipeImage(image),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => _toggleRecipeFavorite(recipe.id),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.4),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _favoriteIds.contains(recipe.id)
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 19,
                          color: _favoriteIds.contains(recipe.id)
                              ? const Color(0xFFFF6B6B)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: difficultyBg.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const SizedBox(width: 4),
                          Text(
                            difficultyLabel,
                            style: AppTextStyles.caption(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: difficultyFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (recipe.isFeatured)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Nổi bật',
                              style: AppTextStyles.caption(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      recipe.name,
                      style: AppTextStyles.dishTitle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: AppColors.inkSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${recipe.cookTimeMinutes} phút',
                          style: AppTextStyles.caption(
                            fontSize: 13,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Icon(
                          Icons.people_outline_rounded,
                          size: 16,
                          color: AppColors.inkSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${recipe.servings} người',
                          style: AppTextStyles.caption(
                            fontSize: 13,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                      ],
                    ),
                    if (recipe.description.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 10),
                      Text(
                        recipe.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body(
                          fontSize: 13,
                          height: 1.45,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                    if (recipe.dietTags.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: recipe.dietTags.take(3).map((String tag) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              tag,
                              style: AppTextStyles.caption(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          const Icon(
                            Icons.restaurant_rounded,
                            size: 15,
                            color: AppColors.primaryDark,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Xem chi tiết công thức',
                            style: AppTextStyles.label(
                              fontSize: 13,
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w600,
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
        ),
      ),
    );
  }

  Widget _buildRecipeImage(String imageUrl) {
    return Image.network(
      imageUrl,
      width: double.infinity,
      height: 196,
      fit: BoxFit.cover,
      loadingBuilder:
          (BuildContext context, Widget child, ImageChunkEvent? progress) {
            if (progress == null) {
              return child;
            }

            return Container(
              width: double.infinity,
              height: 196,
              color: AppColors.surfaceMuted,
              alignment: Alignment.center,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          },
      errorBuilder:
          (BuildContext context, Object error, StackTrace? stackTrace) {
            return Image.asset(
              AppAssets.feastBanner,
              width: double.infinity,
              height: 196,
              fit: BoxFit.cover,
              cacheWidth: 720,
            );
          },
    );
  }

  Future<void> _loadRecipes({required bool reset}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _currentPage = 1;
        _hasNextPage = true;
      });
    }

    try {
      final bool favoritesOnly = _selectedFilter == 'Yêu thích';
      final Set<String> favIds = favoritesOnly
          ? await FavoriteRecipesStorageService.loadFavoriteIds()
          : _favoriteIds;
      final RecipePage page = await _recipeService.fetchRecipes(
        page: 1,
        perPage: favoritesOnly ? 100 : 10,
        search: _searchController.text,
        ingredient: _activeIngredientFilter,
        difficulty: _mapDifficultyFilter(_selectedFilter),
        isFeatured: _selectedFilter == 'Nổi bật' ? true : null,
      );

      final List<Recipe> visibleItems = favoritesOnly
          ? page.items
                .where((Recipe r) => favIds.contains(r.id))
                .toList()
          : page.items;

      if (!mounted) return;
      setState(() {
        _recipes
          ..clear()
          ..addAll(visibleItems);
        _currentPage = page.page;
        _totalCount = favoritesOnly ? visibleItems.length : page.total;
        _hasNextPage = favoritesOnly ? false : page.hasNextPage;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Không thể tải danh sách công thức. Vui lòng kiểm tra kết nối máy chủ.';
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasNextPage) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final int nextPage = _currentPage + 1;
      final RecipePage page = await _recipeService.fetchRecipes(
        page: nextPage,
        perPage: 10,
        search: _searchController.text,
        ingredient: _activeIngredientFilter,
        difficulty: _mapDifficultyFilter(_selectedFilter),
        isFeatured: _selectedFilter == 'Nổi bật' ? true : null,
      );

      if (!mounted) return;
      setState(() {
        _recipes.addAll(page.items);
        _currentPage = page.page;
        _totalCount = page.total;
        _hasNextPage = page.hasNextPage;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  String? _mapDifficultyFilter(String filterLabel) {
    switch (filterLabel) {
      case 'Dễ':
        return 'easy';
      case 'Trung bình':
        return 'medium';
      case 'Khó':
        return 'hard';
      default:
        return null;
    }
  }
}
