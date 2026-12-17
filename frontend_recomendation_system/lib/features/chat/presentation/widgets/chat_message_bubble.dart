import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/chat/data/models/chat_models.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.onRecipeTap,
  });

  final ChatMessage message;
  final ValueChanged<SuggestedRecipeItem> onRecipeTap;

  @override
  Widget build(BuildContext context) {
    final bool isUser = message.isUser;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.86,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isUser
              ? const Color(0xFF16A34A)
              : Colors.white.withValues(alpha: 0.97),
          border: isUser
              ? null
              : Border.all(color: const Color(0xFFDCEEE2), width: 1),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x10000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
        ),
        child: isUser
            ? Text(
                message.content,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 14.5,
                  height: 1.45,
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MarkdownBody(
                    data: message.content,
                    styleSheet: MarkdownStyleSheet(
                      p: GoogleFonts.inter(
                        color: const Color(0xFF1F2937),
                        fontSize: 14.5,
                        height: 1.5,
                      ),
                      strong: GoogleFonts.inter(
                        color: const Color(0xFF14532D),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                      em: GoogleFonts.inter(
                        color: const Color(0xFF374151),
                        fontSize: 14.5,
                        fontStyle: FontStyle.italic,
                      ),
                      listBullet: GoogleFonts.inter(
                        color: const Color(0xFF16A34A),
                        fontSize: 14.5,
                      ),
                      h1: GoogleFonts.inter(
                        color: const Color(0xFF14532D),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                      h2: GoogleFonts.inter(
                        color: const Color(0xFF15803D),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      h3: GoogleFonts.inter(
                        color: const Color(0xFF15803D),
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      code: GoogleFonts.firaCode(
                        color: const Color(0xFF166534),
                        fontSize: 13,
                        backgroundColor: const Color(0xFFECFDF5),
                      ),
                      codeblockDecoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    selectable: true,
                  ),
                  if (message.suggestedRecipes.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    const Divider(
                      color: Color(0xFF86EFAC),
                      height: 1,
                      thickness: 1,
                    ),
                    const SizedBox(height: 10),
                    if (message.suggestedRecipes.length == 1)
                      _SingleRecipeHeroCard(
                        recipe: message.suggestedRecipes.first,
                        onTap: () => onRecipeTap(message.suggestedRecipes.first),
                      )
                    else
                      _MultipleRecipesSection(
                        recipes: message.suggestedRecipes,
                        onRecipeTap: onRecipeTap,
                      ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _SingleRecipeHeroCard extends StatelessWidget {
  const _SingleRecipeHeroCard({
    required this.recipe,
    required this.onTap,
  });

  final SuggestedRecipeItem recipe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String imageUrl = RecipeImageUtils.resolveRecipeImageUrl(
      rawUrl: recipe.imageUrl,
      recipeName: recipe.name,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF86EFAC), width: 1.2),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(10),
          child: Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Image.asset(
                      AppAssets.feastBanner,
                      fit: BoxFit.cover,
                      cacheWidth: 160,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      recipe.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF166534),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.schedule,
                          size: 13,
                          color: Color(0xFF15803D),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${recipe.cookTimeMinutes}p',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: const Color(0xFF374151),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (recipe.matchedIngredients.isNotEmpty) ...<Widget>[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Khớp ${recipe.matchedIngredients.length} NL',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF166534),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'Xem chi tiết công thức',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF16A34A),
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: Color(0xFF16A34A),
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
    );
  }
}

class _MultipleRecipesSection extends StatelessWidget {
  const _MultipleRecipesSection({
    required this.recipes,
    required this.onRecipeTap,
  });

  final List<SuggestedRecipeItem> recipes;
  final ValueChanged<SuggestedRecipeItem> onRecipeTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Icon(
              Icons.restaurant_menu_rounded,
              size: 16,
              color: Color(0xFF15803D),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Món ăn gợi ý từ CSDL (${recipes.length} món):',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF166534),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 180,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: recipes.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (BuildContext context, int index) {
              final SuggestedRecipeItem item = recipes[index];
              return _RecipeCardItem(
                recipe: item,
                isTop: index == 0,
                onTap: () => onRecipeTap(item),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RecipeCardItem extends StatelessWidget {
  const _RecipeCardItem({
    required this.recipe,
    required this.isTop,
    required this.onTap,
  });

  final SuggestedRecipeItem recipe;
  final bool isTop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String imageUrl = RecipeImageUtils.resolveRecipeImageUrl(
      rawUrl: recipe.imageUrl,
      recipeName: recipe.name,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 175,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isTop
                  ? const Color(0xFF22C55E)
                  : const Color(0xFFE5E7EB),
              width: isTop ? 1.5 : 1,
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Stack(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(11),
                      topRight: Radius.circular(11),
                    ),
                    child: SizedBox(
                      width: 175,
                      height: 80,
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Image.asset(
                              AppAssets.feastBanner,
                              fit: BoxFit.cover,
                              cacheWidth: 320,
                            ),
                      ),
                    ),
                  ),
                  if (isTop)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A),
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: const <BoxShadow>[
                            BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 3,
                            ),
                          ],
                        ),
                        child: Text(
                          '⭐ Khớp nhất',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      recipe.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.schedule,
                          size: 12,
                          color: Color(0xFF6B7280),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${recipe.cookTimeMinutes}p',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                        const Spacer(),
                        if (recipe.matchedIngredients.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Có ${recipe.matchedIngredients.length}',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF166534),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        Text(
                          'Xem món',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF16A34A),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 13,
                          color: Color(0xFF16A34A),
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
    );
  }
}
