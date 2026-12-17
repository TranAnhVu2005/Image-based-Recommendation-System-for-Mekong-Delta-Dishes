import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/core/utils/ingredient_match_utils.dart';
import 'package:fe/features/chat/chat.dart';
import 'package:fe/features/home/home.dart';
import 'package:fe/features/pantry/pantry.dart';
import 'package:fe/features/recipe/recipe.dart';
import 'package:fe/features/scan/scan.dart';
import 'package:fe/features/settings/settings.dart';
import 'package:fe/shared/widgets/app_bottom_nav_bar.dart';
import 'package:fe/shared/widgets/app_header_bar.dart';
import 'package:fe/shared/widgets/app_screen_background.dart';

class AppRoutes {
  static const String home = '/home';
  static const String recipe = '/recipe';
  static const String scan = '/scan';
  static const String pantry = '/pantry';
  static const String chat = '/chat';
  static const String settings = '/settings';
  static const String detailRecipeBase = '/detail-recipe';
  static const String detailRecipe = '/detail-recipe/:recipeId';
  static const String detailStepBase = '/detail-step';
  static const String detailStep = '/detail-step/:recipeId';
  static const String historyRecognize = '/history-recognize';

  static String detailRecipeLocation({
    required String recipeId,
    Iterable<String> matched = const <String>[],
    Iterable<String> missing = const <String>[],
  }) {
    final String encodedId = Uri.encodeComponent(recipeId);
    final Map<String, String> query = <String, String>{};
    final String matchedRaw = IngredientMatchUtils.joinQueryList(matched);
    final String missingRaw = IngredientMatchUtils.joinQueryList(missing);
    if (matchedRaw.isNotEmpty) {
      query['matched'] = matchedRaw;
    }
    if (missingRaw.isNotEmpty) {
      query['missing'] = missingRaw;
    }

    return Uri(
      path: '$detailRecipeBase/$encodedId',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  static final GoRouter router = GoRouter(
    initialLocation: home,
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (
          BuildContext context,
          GoRouterState state,
          StatefulNavigationShell navigationShell,
        ) {
          final int index = navigationShell.currentIndex;
          return AppScreenBackground(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppHeaderBar(
                title: _titleForIndex(index),
                subtitle: _subtitleForIndex(index),
                leadingIcon: _iconForIndex(index),
                showBrandLogo: index == 0,
                showHistoryAction: index == AppBottomNavBar.scanCenterIndex,
                onHistoryPressed: () => context.push(historyRecognize),
                onSettingsPressed: () => context.push(settings),
              ),
              body: navigationShell,
              bottomNavigationBar: AppBottomNavBar(
                currentIndex: index,
                onTapIndex: (int targetIndex) {
                  navigationShell.goBranch(
                    targetIndex,
                    initialLocation:
                        targetIndex == navigationShell.currentIndex,
                  );
                },
              ),
            ),
          );
        },
        branches: <StatefulShellBranch>[
          // Tab 0: Trang chủ
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: home,
                builder: (BuildContext context, GoRouterState state) =>
                    const HomeScreen(),
              ),
            ],
          ),
          // Tab 1: Kho công thức
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: recipe,
                builder: (BuildContext context, GoRouterState state) =>
                    RecipeScreen(
                      initialIngredient: state.uri.queryParameters['ingredient'],
                    ),
              ),
            ],
          ),
          // Tab 2 (Trung tâm nổi bật): Quét AI
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: scan,
                builder: (BuildContext context, GoRouterState state) =>
                    const ScanScreen(),
              ),
            ],
          ),
          // Tab 3: Tủ lạnh nguyên liệu
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: pantry,
                builder: (BuildContext context, GoRouterState state) =>
                    const PantryScreen(),
              ),
            ],
          ),
          // Tab 4: Trợ lý Chat AI
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: chat,
                builder: (BuildContext context, GoRouterState state) =>
                    const ChatScreen(),
              ),
            ],
          ),
        ],
      ),
      // Redirect các đường dẫn legacy để không gãy deep-link
      GoRoute(
        path: '/search',
        redirect: (_, _) => scan,
      ),
      GoRoute(
        path: '/favorites',
        redirect: (_, _) => chat,
      ),
      GoRoute(
        path: '/profile',
        redirect: (_, _) => settings,
      ),
      GoRoute(
        path: settings,
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsScreen(),
      ),
      GoRoute(
        path: detailRecipe,
        builder: (BuildContext context, GoRouterState state) {
          final String recipeId = state.pathParameters['recipeId'] ?? '';
          return DetailRecipeScreen(
            recipeId: recipeId,
            matchedIngredients: IngredientMatchUtils.parseQueryList(
              state.uri.queryParameters['matched'],
            ),
            missingIngredients: IngredientMatchUtils.parseQueryList(
              state.uri.queryParameters['missing'],
            ),
          );
        },
      ),
      GoRoute(
        path: detailStep,
        builder: (BuildContext context, GoRouterState state) {
          final String recipeId = state.pathParameters['recipeId'] ?? '';
          final int initialStep =
              int.tryParse(state.uri.queryParameters['step'] ?? '0') ?? 0;
          return DetailStepScreen(recipeId: recipeId, initialStep: initialStep);
        },
      ),
      GoRoute(
        path: historyRecognize,
        builder: (BuildContext context, GoRouterState state) =>
            const HistoryRecognizeScreen(),
      ),
    ],
    errorBuilder: (BuildContext context, GoRouterState state) {
      return AppScreenBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: const AppHeaderBar(
            title: 'Không tìm thấy trang',
            subtitle: 'Đường dẫn không tồn tại',
            showBackButton: true,
            showSettingsAction: false,
          ),
          body: Center(
            child: ElevatedButton(
              onPressed: () => context.go(home),
              child: const Text('Về Trang chủ'),
            ),
          ),
        ),
      );
    },
  );

  static String _titleForIndex(int index) {
    switch (index) {
      case 0:
        return 'Bếp Quê';
      case 1:
        return 'Kho công thức';
      case 2:
        return 'Quét nguyên liệu';
      case 3:
        return 'Tủ lạnh nguyên liệu';
      case 4:
        return 'Trợ lý Bếp Quê';
      default:
        return 'Bếp Quê';
    }
  }

  static String _subtitleForIndex(int index) {
    switch (index) {
      case 0:
        return 'Hương vị miền Tây • Món ngon mỗi ngày';
      case 1:
        return '96 công thức ẩm thực truyền thống Việt Nam';
      case 2:
        return 'Chụp ảnh nhận diện nguyên liệu & gợi ý món';
      case 3:
        return 'Nguyên liệu có sẵn trong bếp • gợi ý 1 chạm';
      case 4:
        return 'Hỏi đáp nấu ăn & tư vấn thực đơn thông minh';
      default:
        return 'Gợi ý công thức nấu ăn';
    }
  }

  static IconData _iconForIndex(int index) {
    switch (index) {
      case 0:
        return Icons.restaurant_menu_rounded;
      case 1:
        return Icons.menu_book_rounded;
      case 2:
        return Icons.document_scanner_rounded;
      case 3:
        return Icons.kitchen_rounded;
      case 4:
        return Icons.auto_awesome_rounded;
      default:
        return Icons.restaurant_menu_rounded;
    }
  }
}
