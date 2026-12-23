import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/core/utils/ingredient_match_utils.dart';
import 'package:fe/features/auth/auth.dart';
import 'package:fe/features/chat/chat.dart';
import 'package:fe/features/home/home.dart';
import 'package:fe/features/pantry/pantry.dart';
import 'package:fe/features/recipe/recipe.dart';
import 'package:fe/features/scan/scan.dart';
import 'package:fe/shared/widgets/app_bottom_nav_bar.dart';
import 'package:fe/shared/widgets/app_header_bar.dart';
import 'package:fe/shared/widgets/app_screen_background.dart';

/// Định nghĩa toàn bộ đường dẫn (routes) và cấu hình `GoRouter` của ứng dụng Bếp Quê.
/// 5 tab chính nằm trong `StatefulShellRoute.indexedStack` để giữ nguyên trạng thái khi chuyển tab;
/// 3 màn hình chuyên sâu (chi tiết món, nấu từng bước, lịch sử quét) mở đè lên trên không kèm bottom nav.
class AppRoutes {
  static const String auth = '/auth';
  static const String home = '/home';
  static const String recipe = '/recipe';
  static const String scan = '/scan';
  static const String pantry = '/pantry';
  static const String chat = '/chat';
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
    refreshListenable: AuthSessionManager.currentUserNotifier,
    redirect: (BuildContext context, GoRouterState state) {
      final bool loggedIn = AuthSessionManager.isLoggedIn;
      final bool onAuthRoute = state.matchedLocation == auth;
      if (!loggedIn && !onAuthRoute) {
        return auth;
      }
      if (loggedIn && onAuthRoute) {
        return home;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: auth,
        builder: (BuildContext context, GoRouterState state) =>
            const AuthScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              final int index = navigationShell.currentIndex;
              final AuthUser? user = AuthSessionManager.currentUser;
              return AppScreenBackground(
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  appBar: AppHeaderBar(
                    title: _titleForIndex(index),
                    showBrandLogo: true,
                    showHistoryAction: index == AppBottomNavBar.scanCenterIndex,
                    accountInitial: user?.initialLetter,
                    onHistoryPressed: () => context.push(historyRecognize),
                    onAccountPressed: () => _showAccountSheet(context),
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
                      initialIngredient:
                          state.uri.queryParameters['ingredient'],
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
          // Tab 3: Tủ bếp của tôi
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
            showBackButton: true,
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

  static Future<void> _showAccountSheet(BuildContext context) async {
    final AuthUser? user = AuthSessionManager.currentUser;
    if (user == null) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Container(
                      width: 52,
                      height: 52,
                      decoration: const BoxDecoration(
                        gradient: AppGradients.brand,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        user.initialLetter,
                        style: AppTextStyles.display(
                          color: Colors.white,
                          fontSize: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            user.displayName,
                            style: AppTextStyles.heading(
                              fontSize: 17,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            <String>[
                              user.email,
                              user.phoneNumber,
                            ].where((String s) => s.trim().isNotEmpty).join(' • '),
                            style: AppTextStyles.caption(
                              fontSize: 12.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.dangerBorder),
                      backgroundColor: AppColors.dangerSoft,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () async {
                      Navigator.of(sheetContext).pop();
                      await AuthApiService.logout();
                      FavoriteRecipesStorageService.clearCache();
                      await AuthSessionManager.clearSession();
                    },
                    icon: const Icon(Icons.logout_rounded, size: 19),
                    label: const Text('Đăng xuất'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static String _titleForIndex(int index) {
    switch (index) {
      case 0:
        return 'Bếp Quê';
      case 1:
        return 'Kho công thức';
      case 2:
        return 'Quét nguyên liệu';
      case 3:
        return 'Tủ bếp của tôi';
      case 4:
        return 'Opop';
      default:
        return 'Bếp Quê';
    }
  }
}
