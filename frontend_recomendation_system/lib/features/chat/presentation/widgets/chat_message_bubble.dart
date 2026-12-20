import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/chat/data/models/chat_models.dart';

/// Bong bóng tin nhắn trong Chatbox Opop (hỗ trợ Markdown và danh sách thẻ món ăn gợi ý có thể bấm xem chi tiết).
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
    if (isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.84,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            gradient: AppGradients.brand,
            boxShadow: AppDecorations.softShadow,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Text(
            message.content,
            style: AppTextStyles.body(
              color: Colors.white,
              fontSize: 14.5,
              height: 1.45,
            ),
          ),
        ),
      );
    }

    final String opopAvatar = message.suggestedRecipes.isNotEmpty
        ? AppAssets.opopCelebrate
        : AppAssets.opopWelcome;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryBorder, width: 1.1),
              boxShadow: AppDecorations.softShadow,
            ),
            child: ClipOval(
              child: Image.asset(
                opopAvatar,
                fit: BoxFit.cover,
                cacheWidth: 100,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.restaurant_menu_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 3),
                  child: Text(
                    'Opop',
                    style: AppTextStyles.caption(
                      color: AppColors.primary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.78,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border, width: 0.9),
                    boxShadow: AppDecorations.softShadow,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                      bottomLeft: Radius.circular(4),
                      bottomRight: Radius.circular(18),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      MarkdownBody(
                        data: message.content,
                        styleSheet: MarkdownStyleSheet(
                          p: AppTextStyles.body(
                            color: AppColors.ink,
                            fontSize: 14.5,
                            height: 1.55,
                          ),
                          strong: AppTextStyles.body(
                            color: AppColors.primaryDark,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                          em: AppTextStyles.body(
                            color: AppColors.inkSecondary,
                            fontSize: 14.5,
                            fontStyle: FontStyle.italic,
                          ),
                          listBullet: AppTextStyles.body(
                            color: AppColors.primary,
                            fontSize: 14.5,
                          ),
                          h1: AppTextStyles.heading(
                            color: AppColors.primaryDark,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                          h2: AppTextStyles.heading(
                            color: AppColors.primary,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                          ),
                          h3: AppTextStyles.heading(
                            color: AppColors.primary,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          code: AppTextStyles.caption(
                            color: AppColors.primaryDark,
                            fontSize: 13,
                          ),
                          codeblockDecoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        selectable: true,
                      ),
                      if (message.suggestedRecipes.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        const Divider(
                          color: AppColors.border,
                          height: 1,
                          thickness: 1,
                        ),
                        const SizedBox(height: 10),
                        if (message.suggestedRecipes.length == 1)
                          _SingleRecipeHeroCard(
                            recipe: message.suggestedRecipes.first,
                            onTap: () =>
                                onRecipeTap(message.suggestedRecipes.first),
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
              ],
            ),
          ),
        ],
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
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: AppDecorations.card(
            radius: 14,
            borderColor: AppColors.primaryBorder,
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
                      style: AppTextStyles.dishTitle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.schedule,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${recipe.cookTimeMinutes}p',
                          style: AppTextStyles.caption(
                            fontSize: 12,
                            color: AppColors.inkSecondary,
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
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Khớp ${recipe.matchedIngredients.length} NL',
                              style: AppTextStyles.caption(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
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
                          style: AppTextStyles.caption(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: AppColors.accent,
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
              color: AppColors.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Món ngon Opop gợi ý (${recipes.length} món):',
                style: AppTextStyles.label(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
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
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 175,
          decoration: AppDecorations.card(
            radius: 14,
            borderColor: isTop ? AppColors.primaryBorder : AppColors.border,
            borderWidth: isTop ? 1.4 : 0.9,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Stack(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(13),
                      topRight: Radius.circular(13),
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
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Phù hợp nhất',
                          style: AppTextStyles.caption(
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
                      style: AppTextStyles.dishTitle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.schedule,
                          size: 12,
                          color: AppColors.inkMuted,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${recipe.cookTimeMinutes}p',
                          style: AppTextStyles.caption(
                            fontSize: 11,
                            color: AppColors.inkSecondary,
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
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Có ${recipe.matchedIngredients.length}',
                              style: AppTextStyles.caption(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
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
                          style: AppTextStyles.caption(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 13,
                          color: AppColors.accent,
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
