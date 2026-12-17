import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/utils/ingredient_match_utils.dart';
import 'package:fe/core/utils/recipe_format_utils.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/recipe/data/models/recipe.dart';
import 'package:fe/features/recipe/data/models/recipe_detail.dart';
import 'package:fe/features/recipe/data/services/recipe_service.dart';
import 'package:fe/shared/widgets/app_screen_background.dart';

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
                    style: GoogleFonts.inter(color: const Color(0xFF991B1B)),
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
              backgroundColor: const Color(0xFF16A34A),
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
                          colors: <Color>[Color(0x33000000), Color(0xAA000000)],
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
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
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
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          height: 1.5,
                          color: const Color(0xFF4B5563),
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
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  tag,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF15803D),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    const SizedBox(height: 16),
                    _sectionCard(
                      title: _hasPantryContext
                          ? 'Nguyên liệu (${detail.ingredients.length}) — có / thiếu'
                          : 'Nguyên liệu (${detail.ingredients.length})',
                      child: Column(
                        children: detail.ingredients.map((
                          RecipeIngredient item,
                        ) {
                          final _IngredientAvailability availability =
                              _availabilityFor(item);
                          final Color backgroundColor = switch (availability) {
                            _IngredientAvailability.matched =>
                              const Color(0xFFDCFCE7),
                            _IngredientAvailability.missing =>
                              const Color(0xFFFEF3C7),
                            _IngredientAvailability.optional =>
                              const Color(0xFFF3F4F6),
                            _IngredientAvailability.required =>
                              const Color(0xFFDCFCE7),
                            _IngredientAvailability.neutral =>
                              const Color(0xFFF9FAFB),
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
                              const Color(0xFF22C55E),
                            _IngredientAvailability.missing =>
                              const Color(0xFFEA580C),
                            _IngredientAvailability.optional =>
                              const Color(0xFF6B7280),
                            _IngredientAvailability.required =>
                              const Color(0xFF22C55E),
                            _IngredientAvailability.neutral =>
                              const Color(0xFF9CA3AF),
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
                                Icon(
                                  icon,
                                  color: iconColor,
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    item.name.isNotEmpty
                                        ? item.name
                                        : 'Nguyên liệu',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF1F2937),
                                    ),
                                  ),
                                ),
                                if (availability ==
                                    _IngredientAvailability.missing)
                                  Text(
                                    'Thiếu',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFEA580C),
                                    ),
                                  )
                                else if (availability ==
                                    _IngredientAvailability.matched)
                                  Text(
                                    'Đã có',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF16A34A),
                                    ),
                                  )
                                else if (item.displayAmount.isNotEmpty)
                                  Text(
                                    item.displayAmount,
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: const Color(0xFF374151),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }).toList(),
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
                                style: GoogleFonts.inter(
                                  color: const Color(0xFF16A34A),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                      child: detail.steps.isEmpty
                          ? Text(
                              'Công thức này chưa cập nhật các bước nấu.',
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                color: const Color(0xFF6B7280),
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
                                          color: Color(0xFF16A34A),
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          '${step.stepNumber == 0 ? '?' : step.stepNumber}',
                                          style: GoogleFonts.inter(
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
                                                style: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w600,
                                                  color: const Color(
                                                    0xFF1F2937,
                                                  ),
                                                ),
                                              ),
                                            Text(
                                              step.description,
                                              style: GoogleFonts.inter(
                                                fontSize: 14,
                                                height: 1.45,
                                                color: const Color(0xFF374151),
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
                                                        style:
                                                            GoogleFonts.inter(
                                                              fontSize: 12,
                                                              color:
                                                                  const Color(
                                                                    0xFF6B7280,
                                                                  ),
                                                            ),
                                                      ),
                                                    if ((step.tip ?? '')
                                                        .isNotEmpty)
                                                      Text(
                                                        'Mẹo: ${step.tip}',
                                                        style:
                                                            GoogleFonts.inter(
                                                              fontSize: 12,
                                                              color:
                                                                  const Color(
                                                                    0xFFB45309,
                                                                  ),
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
                color: Colors.white.withValues(alpha: 0.96),
                border: const Border(
                  top: BorderSide(color: Color(0xFFE2ECE6)),
                ),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x14000000),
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
                        style: GoogleFonts.inter(
                          fontSize: 15.5,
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
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5ECE7)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1F2937),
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
        color: const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            text,
            style: GoogleFonts.inter(color: Colors.white, fontSize: 13),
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
