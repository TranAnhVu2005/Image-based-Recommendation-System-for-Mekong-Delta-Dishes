import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/features/pantry/pantry.dart';
import 'package:fe/features/recipe/recipe.dart';
import 'package:fe/features/scan/scan.dart';
import 'package:fe/features/settings/presentation/widgets/settings_widgets.dart';
import 'package:fe/shared/widgets/app_header_bar.dart';
import 'package:fe/shared/widgets/app_screen_background.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final RecipeService _recipeService = const RecipeService();

  int _scanHistoryCount = 0;
  int? _pantryCount;
  int? _totalRecipesCount;

  @override
  void initState() {
    super.initState();
    _loadOverviewStats();
  }

  Future<void> _loadOverviewStats() async {
    int historyCount = 0;
    int? pantryCount;
    int? totalRecipes;

    await Future.wait<void>(<Future<void>>[
      () async {
        try {
          historyCount = await ScanLocalStorageService.getHistoryCount();
        } catch (_) {}
      }(),
      () async {
        try {
          final List<PantryItem> items = await PantryApiService.fetchPantry();
          pantryCount = items.length;
        } catch (_) {}
      }(),
      () async {
        try {
          final RecipePage page = await _recipeService.fetchRecipes(
            page: 1,
            perPage: 1,
          );
          totalRecipes = page.total;
        } catch (_) {}
      }(),
    ]);

    if (!mounted) return;
    setState(() {
      _scanHistoryCount = historyCount;
      _pantryCount = pantryCount;
      _totalRecipesCount = totalRecipes;
    });
  }

  Future<void> _confirmClearHistory() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Xóa lịch sử quét?',
            style: AppTextStyles.heading(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          content: Text(
            'Thao tác này sẽ xóa toàn bộ $_scanHistoryCount phiên quét nguyên liệu được lưu cục bộ trên máy này.',
            style: AppTextStyles.body(fontSize: 14, height: 1.45),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Xóa lịch sử'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;
    await ScanLocalStorageService.clearHistory();
    if (!mounted) return;
    setState(() {
      _scanHistoryCount = 0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã xóa toàn bộ lịch sử quét trên thiết bị.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScreenBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const AppHeaderBar(
          title: 'Cài đặt',
          showBackButton: true,
          showSettingsAction: false,
        ),
        body: RefreshIndicator(
          onRefresh: _loadOverviewStats,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: SettingsStatPill(
                      icon: Icons.countertops_rounded,
                      label: 'Tủ bếp',
                      value: _pantryCount?.toString() ?? '—',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SettingsStatPill(
                      icon: Icons.history_rounded,
                      label: 'Lần quét',
                      value: '$_scanHistoryCount',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SettingsStatPill(
                      icon: Icons.menu_book_rounded,
                      label: 'Công thức',
                      value: _totalRecipesCount?.toString() ?? '96',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SettingsQuickActionTile(
                icon: Icons.history_rounded,
                title: 'Lịch sử nhận diện nguyên liệu',
                subtitle: '$_scanHistoryCount phiên quét đã lưu cục bộ',
                onTap: () async {
                  await context.push(AppRoutes.historyRecognize);
                  if (mounted) {
                    _loadOverviewStats();
                  }
                },
              ),
              const SizedBox(height: 14),
              SettingsSectionCard(
                icon: Icons.storage_outlined,
                title: 'Dữ liệu lưu trên thiết bị',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SettingsInfoRow(
                      label: 'Bộ nhớ lịch sử quét cục bộ',
                      value: '$_scanHistoryCount phiên đã lưu',
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.dangerBorder),
                        ),
                        onPressed: _scanHistoryCount == 0
                            ? null
                            : _confirmClearHistory,
                        icon: const Icon(Icons.delete_outline_rounded),
                        label: const Text('Xóa lịch sử quét trên thiết bị'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SettingsSectionCard(
                icon: Icons.info_outline_rounded,
                title: 'Về ứng dụng',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1.2,
                            ),
                            boxShadow: AppDecorations.softShadow,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Transform.scale(
                              scale: 1.32,
                              child: Image.asset(
                                AppAssets.appLogo,
                                fit: BoxFit.cover,
                                cacheWidth: 160,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Bếp Quê',
                                style: AppTextStyles.dishTitle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Phiên bản 1.0.0',
                                style: AppTextStyles.caption(
                                  fontSize: 12,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Ứng dụng gợi ý món ăn truyền thống miền Tây từ nguyên liệu có sẵn trong gian bếp của bạn.',
                      style: AppTextStyles.body(
                        fontSize: 13.5,
                        color: AppColors.inkSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const SettingsInfoRow(
                      label: 'Đơn vị thực hiện',
                      value: 'Đại học Cần Thơ (CTU)',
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
