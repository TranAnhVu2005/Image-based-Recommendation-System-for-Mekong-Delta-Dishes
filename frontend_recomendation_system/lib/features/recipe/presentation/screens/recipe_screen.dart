import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/utils/recipe_format_utils.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/recipe/data/models/recipe.dart';
import 'package:fe/features/recipe/data/services/recipe_service.dart';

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

  @override
  void initState() {
    super.initState();
    final String initial = (widget.initialIngredient ?? '').trim();
    _activeIngredientFilter = initial.isEmpty ? null : initial;
    _loadRecipes(reset: true);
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
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF4B5563),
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
            hintText: 'Tìm món ăn (vd: Canh chua, Thịt kho...)',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: Color(0xFF16A34A),
            ),
            suffixIcon: IconButton(
              tooltip: 'Xóa từ khóa',
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                if (_searchController.text.isEmpty) return;
                _searchController.clear();
                _loadRecipes(reset: true);
              },
            ),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.96),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFE2ECE6)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFE2ECE6)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFF16A34A), width: 1.5),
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
          color: const Color(0xFFECFDF5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFA7F3D0)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.eco_outlined,
              size: 16,
              color: Color(0xFF15803D),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Nguyên liệu: $_activeIngredientFilter',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF15803D),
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
                  color: Color(0xFF15803D),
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
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w500,
                    color: isSelected ? Colors.white : const Color(0xFF1F2937),
                  ),
                ),
                selected: isSelected,
                showCheckmark: false,
                selectedColor: const Color(0xFF16A34A),
                backgroundColor: Colors.white,
                side: isSelected
                    ? BorderSide.none
                    : const BorderSide(color: Color(0xFFE5E7EB)),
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
            color: const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _errorMessage!,
                style: GoogleFonts.inter(color: const Color(0xFF991B1B)),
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
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2ECE6)),
          ),
          child: Column(
            children: <Widget>[
              const Icon(
                Icons.restaurant_menu_rounded,
                size: 40,
                color: Color(0xFF9CA3AF),
              ),
              const SizedBox(height: 10),
              Text(
                _activeIngredientFilter != null
                    ? 'Không tìm thấy công thức chứa "$_activeIngredientFilter".'
                    : 'Không tìm thấy công thức phù hợp.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFF4B5563),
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
      color: Colors.white.withValues(alpha: 0.96),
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
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE5ECE7)),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Stack(
                children: <Widget>[
                  _buildRecipeImage(image),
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
                          Icon(
                            Icons.speed_rounded,
                            size: 13,
                            color: difficultyFg,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            difficultyLabel,
                            style: GoogleFonts.inter(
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
                          color: const Color(0xFFFEF3C7).withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: Color(0xFFD97706),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Nổi bật',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFFB45309),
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
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${recipe.cookTimeMinutes} phút',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF4B5563),
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Icon(
                          Icons.people_outline_rounded,
                          size: 16,
                          color: Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${recipe.servings} người',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: const Color(0xFF4B5563),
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
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          height: 1.4,
                          color: const Color(0xFF6B7280),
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
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              tag,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF15803D),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          const Icon(
                            Icons.restaurant_rounded,
                            size: 15,
                            color: Color(0xFF15803D),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Xem chi tiết công thức',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: const Color(0xFF15803D),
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
              color: const Color(0xFFF3F4F6),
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
      final RecipePage page = await _recipeService.fetchRecipes(
        page: 1,
        perPage: 10,
        search: _searchController.text,
        ingredient: _activeIngredientFilter,
        difficulty: _mapDifficultyFilter(_selectedFilter),
        isFeatured: _selectedFilter == 'Nổi bật' ? true : null,
      );

      if (!mounted) return;
      setState(() {
        _recipes
          ..clear()
          ..addAll(page.items);
        _currentPage = page.page;
        _totalCount = page.total;
        _hasNextPage = page.hasNextPage;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Không thể tải danh sách công thức. Vui lòng kiểm tra kết nối máy chủ trong Cài đặt.';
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
