import 'package:flutter/material.dart';

import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/shared/widgets/app_gradient_widgets.dart';
import 'package:fe/core/utils/recipe_format_utils.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/recipe/recipe.dart';

typedef OpenRecipeDetailCallback = void Function(
  BuildContext context, {
  required String recipeId,
  List<String> matched,
  List<String> missing,
});

/// Widget hiển thị gợi ý công thức từ AI / DB fallback trên màn hình Quét AI.
class ScanRecipeSuggestionSection extends StatelessWidget {
  const ScanRecipeSuggestionSection({
    super.key,
    required this.suggestion,
    required this.onOpenDetail,
    this.onAddMissingToShoppingList,
  });

  final RecipeSuggestion suggestion;
  final OpenRecipeDetailCallback onOpenDetail;
  final void Function(List<String> missingIngredients, String recipeName)?
      onAddMissingToShoppingList;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: AppGradients.brand,
                borderRadius: BorderRadius.circular(12),
                boxShadow: AppDecorations.softShadow,
              ),
              child: const Icon(
                Icons.restaurant_menu,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Món ngon gợi ý',
                    style: AppTextStyles.heading(
                      color: AppColors.ink,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Từ ${suggestion.matchedIngredients.length} nguyên liệu bạn đang có',
                    style: AppTextStyles.caption(
                      color: AppColors.inkSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (suggestion.bestRecipe != null && suggestion.bestRecipe!.isNotEmpty)
          _BestRecipeCard(
            suggestion: suggestion,
            onOpenDetail: onOpenDetail,
            onAddMissingToShoppingList: onAddMissingToShoppingList,
          )
        else if (!suggestion.hasRecipe &&
            ((suggestion.reason != null && suggestion.reason!.isNotEmpty) ||
                (suggestion.errorMessage != null &&
                    suggestion.errorMessage!.isNotEmpty)))
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warningSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.warningBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.info_outline,
                  color: AppColors.warning,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    suggestion.reason ??
                        suggestion.errorMessage ??
                        'Không tìm thấy công thức phù hợp với nguyên liệu hiện có.',
                    style: AppTextStyles.body(
                      color: AppColors.ink,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (suggestion.alternativeRecipes.isNotEmpty) ...<Widget>[
          const SizedBox(height: 18),
          Text(
            'Các món khác có thể làm',
            style: AppTextStyles.heading(
              color: AppColors.ink,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ...suggestion.alternativeRecipes.map(
            (AlternativeRecipe alt) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AlternativeRecipeCard(
                recipe: alt,
                onOpenDetail: onOpenDetail,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _BestRecipeCard extends StatelessWidget {
  const _BestRecipeCard({
    required this.suggestion,
    required this.onOpenDetail,
    this.onAddMissingToShoppingList,
  });

  final RecipeSuggestion suggestion;
  final OpenRecipeDetailCallback onOpenDetail;
  final void Function(List<String> missingIngredients, String recipeName)?
      onAddMissingToShoppingList;

  @override
  Widget build(BuildContext context) {
    final String recipeImageUrl = RecipeImageUtils.resolveRecipeImageUrl(
      rawUrl: suggestion.imageUrl ?? '',
      recipeName: suggestion.bestRecipe ?? 'Mon an',
    );

    return GestureDetector(
      onTap: () {
        final String? recipeId = suggestion.recipeId;
        if (recipeId != null && recipeId.isNotEmpty) {
          onOpenDetail(
            context,
            recipeId: recipeId,
            matched: suggestion.matchedIngredients,
            missing: suggestion.missingIngredients,
          );
        }
      },
      child: GradientBorderCard(
        gradient: AppGradients.energy,
        borderWidth: 1.8,
        borderRadius: 20,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Stack(
              children: <Widget>[
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(18.5),
                  ),
                  child: Image.network(
                    recipeImageUrl,
                    height: 168,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Image.asset(
                      AppAssets.feastBanner,
                      height: 168,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      cacheWidth: 720,
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppGradients.energyDeep,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: AppDecorations.softShadow,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(Icons.star_rounded, color: Colors.white, size: 15),
                        const SizedBox(width: 4),
                        Text(
                          'Phù hợp nhất',
                          style: AppTextStyles.caption(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xAD1B140E),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${suggestion.matchedIngredients.length}/${suggestion.matchedIngredients.length + suggestion.missingIngredients.length} nguyên liệu',
                      style: AppTextStyles.caption(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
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
                    suggestion.bestRecipe!,
                    style: AppTextStyles.dishTitle(
                      color: AppColors.ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      if (suggestion.cookTimeMinutes != null) ...<Widget>[
                        const Icon(
                          Icons.schedule,
                          size: 15,
                          color: AppColors.inkSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${suggestion.cookTimeMinutes} phút',
                          style: AppTextStyles.caption(
                            color: AppColors.inkSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (suggestion.difficulty != null) ...<Widget>[
                        const Icon(
                          Icons.signal_cellular_alt,
                          size: 15,
                          color: AppColors.inkSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          RecipeFormatUtils.formatDifficulty(
                            suggestion.difficulty!,
                          ),
                          style: AppTextStyles.caption(
                            color: AppColors.inkSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (suggestion.servings != null) ...<Widget>[
                        const Icon(
                          Icons.people_outline,
                          size: 15,
                          color: AppColors.inkSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${suggestion.servings} người',
                          style: AppTextStyles.caption(
                            color: AppColors.inkSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (suggestion.reason != null &&
                      suggestion.reason!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Icon(
                            Icons.lightbulb_outline,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              suggestion.reason!,
                              style: AppTextStyles.body(
                                color: AppColors.primaryDark,
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (suggestion.missingIngredients.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.shopping_cart_outlined,
                          size: 14,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Cần mua: ${suggestion.missingIngredients.take(3).join(", ")}${suggestion.missingIngredients.length > 3 ? "..." : ""}',
                            style: AppTextStyles.caption(
                              color: AppColors.accent,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (onAddMissingToShoppingList != null) ...<Widget>[
                          const SizedBox(width: 8),
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => onAddMissingToShoppingList!(
                              suggestion.missingIngredients,
                              suggestion.bestRecipe ?? 'Món gợi ý',
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accentSoft,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: AppColors.accentBorder,
                                ),
                              ),
                              child: Text(
                                '+ Đi chợ (${suggestion.missingIngredients.length})',
                                style: AppTextStyles.caption(
                                  color: AppColors.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        final String primaryRecipeId =
                            (suggestion.recipeId ?? '').trim();
                        if (primaryRecipeId.isNotEmpty) {
                          onOpenDetail(
                            context,
                            recipeId: primaryRecipeId,
                            matched: suggestion.matchedIngredients,
                            missing: suggestion.missingIngredients,
                          );
                          return;
                        }

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Chưa có id công thức chi tiết. Vui lòng thử gợi ý lại.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: Text(
                        'Xem công thức',
                        style: AppTextStyles.label(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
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

class _AlternativeRecipeCard extends StatelessWidget {
  const _AlternativeRecipeCard({
    required this.recipe,
    required this.onOpenDetail,
  });

  final AlternativeRecipe recipe;
  final OpenRecipeDetailCallback onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final int total = recipe.matchedCount + recipe.missingCount;
    final double matchPercent = total > 0 ? recipe.matchedCount / total : 0;
    final String recipeImageUrl = RecipeImageUtils.resolveRecipeImageUrl(
      rawUrl: recipe.imageUrl ?? '',
      recipeName: recipe.name,
    );

    return GestureDetector(
      onTap: () {
        if (recipe.id.isNotEmpty) {
          onOpenDetail(
            context,
            recipeId: recipe.id,
            matched: recipe.matchedIngredients,
            missing: recipe.missingIngredients,
          );
        }
      },
      child: Container(
        decoration: AppDecorations.card(radius: 18),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(17),
              ),
              child: Image.network(
                recipeImageUrl,
                width: 100,
                height: 100,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Image.asset(
                  AppAssets.feastBanner,
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                  cacheWidth: 260,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      recipe.name,
                      style: AppTextStyles.dishTitle(
                        color: AppColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        if (recipe.cookTimeMinutes != null) ...<Widget>[
                          const Icon(
                            Icons.schedule,
                            size: 13.5,
                            color: AppColors.inkMuted,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${recipe.cookTimeMinutes}\'',
                            style: AppTextStyles.caption(
                              color: AppColors.inkSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (recipe.difficulty != null) ...<Widget>[
                          const Icon(
                            Icons.signal_cellular_alt,
                            size: 13.5,
                            color: AppColors.inkMuted,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            RecipeFormatUtils.formatDifficulty(
                              recipe.difficulty!,
                            ),
                            style: AppTextStyles.caption(
                              color: AppColors.inkSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: matchPercent,
                              backgroundColor: AppColors.surfaceMuted,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                matchPercent >= 0.7
                                    ? AppColors.primary
                                    : matchPercent >= 0.5
                                    ? AppColors.warning
                                    : AppColors.accent,
                              ),
                              minHeight: 6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${recipe.matchedCount}/$total',
                          style: AppTextStyles.caption(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.chevron_right, color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
