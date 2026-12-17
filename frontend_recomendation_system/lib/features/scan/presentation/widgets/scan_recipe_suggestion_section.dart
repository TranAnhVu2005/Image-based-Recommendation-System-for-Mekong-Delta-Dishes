import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:fe/core/config/app_assets.dart';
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
  });

  final RecipeSuggestion suggestion;
  final OpenRecipeDetailCallback onOpenDetail;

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
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.restaurant_menu,
                color: Color(0xFF16A34A),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Gợi ý công thức',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF14532D),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Dựa trên ${suggestion.matchedIngredients.length} nguyên liệu bạn có',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (suggestion.source != null && suggestion.source!.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: suggestion.source!.startsWith('ai_rag')
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: suggestion.source!.startsWith('ai_rag')
                        ? const Color(0xFF86EFAC)
                        : const Color(0xFFBAE6FD),
                  ),
                ),
                child: Text(
                  suggestion.source == 'ai_rag'
                      ? 'AI RAG'
                      : suggestion.source == 'ai_rag_deterministic'
                      ? 'RAG Nội bộ'
                      : 'Khớp CSDL',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: suggestion.source!.startsWith('ai_rag')
                        ? const Color(0xFF166534)
                        : const Color(0xFF0369A1),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (suggestion.bestRecipe != null && suggestion.bestRecipe!.isNotEmpty)
          _BestRecipeCard(
            suggestion: suggestion,
            onOpenDetail: onOpenDetail,
          )
        else if (!suggestion.hasRecipe &&
            ((suggestion.reason != null && suggestion.reason!.isNotEmpty) ||
                (suggestion.errorMessage != null &&
                    suggestion.errorMessage!.isNotEmpty)))
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.info_outline,
                  color: Color(0xFFD97706),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    suggestion.reason ??
                        suggestion.errorMessage ??
                        'Không tìm thấy công thức phù hợp với nguyên liệu hiện có.',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF92400E),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (suggestion.alternativeRecipes.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            'Các món khác có thể làm',
            style: GoogleFonts.inter(
              color: const Color(0xFF475569),
              fontSize: 14,
              fontWeight: FontWeight.w600,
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
  });

  final RecipeSuggestion suggestion;
  final OpenRecipeDetailCallback onOpenDetail;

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
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF22C55E), width: 2),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x1422C55E),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Stack(
              children: <Widget>[
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(14),
                  ),
                  child: Image.network(
                    recipeImageUrl,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Image.asset(
                      AppAssets.feastBanner,
                      height: 160,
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
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[Color(0xFF22C55E), Color(0xFF16A34A)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Phù hợp nhất',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 12,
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
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${suggestion.matchedIngredients.length}/${suggestion.matchedIngredients.length + suggestion.missingIngredients.length} nguyên liệu',
                      style: GoogleFonts.inter(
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
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    suggestion.bestRecipe!,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF0F172A),
                      fontSize: 18,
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
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${suggestion.cookTimeMinutes} phút',
                          style: GoogleFonts.inter(
                            color: const Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (suggestion.difficulty != null) ...<Widget>[
                        const Icon(
                          Icons.signal_cellular_alt,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          RecipeFormatUtils.formatDifficulty(
                            suggestion.difficulty!,
                          ),
                          style: GoogleFonts.inter(
                            color: const Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (suggestion.servings != null) ...<Widget>[
                        const Icon(
                          Icons.people_outline,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${suggestion.servings} người',
                          style: GoogleFonts.inter(
                            color: const Color(0xFF64748B),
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
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Icon(
                            Icons.lightbulb_outline,
                            size: 16,
                            color: Color(0xFF16A34A),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              suggestion.reason!,
                              style: GoogleFonts.inter(
                                color: const Color(0xFF166534),
                                fontSize: 12,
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
                          color: Color(0xFFEA580C),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Cần mua: ${suggestion.missingIngredients.take(3).join(", ")}${suggestion.missingIngredients.length > 3 ? "..." : ""}',
                            style: GoogleFonts.inter(
                              color: const Color(0xFFEA580C),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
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
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF22C55E),
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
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
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(13),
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
                      style: GoogleFonts.inter(
                        color: const Color(0xFF0F172A),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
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
                            size: 14,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${recipe.cookTimeMinutes}\'',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF64748B),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (recipe.difficulty != null) ...<Widget>[
                          const Icon(
                            Icons.signal_cellular_alt,
                            size: 14,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            RecipeFormatUtils.formatDifficulty(
                              recipe.difficulty!,
                            ),
                            style: GoogleFonts.inter(
                              color: const Color(0xFF64748B),
                              fontSize: 11,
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
                              backgroundColor: const Color(0xFFE2E8F0),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                matchPercent >= 0.7
                                    ? const Color(0xFF22C55E)
                                    : matchPercent >= 0.5
                                    ? const Color(0xFFFBBF24)
                                    : const Color(0xFFFB923C),
                              ),
                              minHeight: 6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${recipe.matchedCount}/$total',
                          style: GoogleFonts.inter(
                            color: const Color(0xFF22C55E),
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
              child: Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      ),
    );
  }
}
