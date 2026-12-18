import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/network/api_client.dart';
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

  bool _isCheckingHealth = false;
  bool? _isServerOnline;
  int? _latencyMs;
  String? _healthStatusMessage;
  Map<String, dynamic>? _aiServiceHealth;

  int _scanHistoryCount = 0;
  int? _pantryCount;
  int? _totalRecipesCount;

  @override
  void initState() {
    super.initState();
    _loadOverviewStats();
    _checkServerHealth();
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

  Future<void> _checkServerHealth() async {
    if (_isCheckingHealth) return;

    setState(() {
      _isCheckingHealth = true;
      _healthStatusMessage = null;
    });

    final Stopwatch stopwatch = Stopwatch()..start();
    try {
      final Map<String, dynamic> response = await ApiClient.getJson(
        ApiConfig.healthPath,
        timeout: const Duration(seconds: 8),
      );
      stopwatch.stop();
      if (!mounted) return;
      final String status = (response['status'] ?? 'ok').toString();
      final Map<String, dynamic>? aiHealth =
          response['ai_service'] is Map<String, dynamic>
          ? response['ai_service'] as Map<String, dynamic>
          : null;
      setState(() {
        _isCheckingHealth = false;
        _isServerOnline = true;
        _latencyMs = stopwatch.elapsedMilliseconds;
        _aiServiceHealth = aiHealth;
        _healthStatusMessage =
            'Backend Spring Boot hoạt động bình thường ($status • ${_latencyMs}ms)';
      });
    } catch (e) {
      stopwatch.stop();
      if (!mounted) return;
      setState(() {
        _isCheckingHealth = false;
        _isServerOnline = false;
        _latencyMs = null;
        _aiServiceHealth = null;
        _healthStatusMessage =
            'Không thể kết nối máy chủ. Kiểm tra API_BASE_URL trong file .env hoặc trạng thái Backend.\nChi tiết: $e';
      });
    }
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
          title: 'Hệ thống & Tiện ích',
          subtitle: 'Thống kê bếp, kết nối máy chủ & đề tài NCKH',
          showBackButton: true,
          showSettingsAction: false,
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            await Future.wait<void>(<Future<void>>[
              _loadOverviewStats(),
              _checkServerHealth(),
            ]);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: SettingsStatPill(
                      icon: Icons.kitchen_rounded,
                      label: 'Tủ lạnh',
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
                icon: Icons.cloud_outlined,
                title: 'Kiến trúc 3 tầng (Backend & AI)',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SettingsInfoRow(
                      label: 'API Base URL',
                      value: ApiConfig.baseUrl,
                    ),
                    const SizedBox(height: 8),
                    SettingsInfoRow(
                      label: 'Phiên thiết bị (X-User-Id)',
                      value: ApiConfig.defaultUserId,
                    ),
                    const SizedBox(height: 8),
                    SettingsInfoRow(
                      label: 'Thời gian chờ (Timeout)',
                      value:
                          'API ${ApiConfig.defaultTimeout.inSeconds}s • AI ${ApiConfig.aiTimeout.inSeconds}s • Quét ${ApiConfig.scanTimeout.inSeconds}s',
                    ),
                    if (_healthStatusMessage != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _isServerOnline == true
                              ? AppColors.primarySoft
                              : AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _isServerOnline == true
                                ? AppColors.primaryBorder
                                : AppColors.dangerBorder,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              _isServerOnline == true
                                  ? Icons.check_circle_rounded
                                  : Icons.error_outline_rounded,
                              size: 18,
                              color: _isServerOnline == true
                                  ? AppColors.primary
                                  : AppColors.danger,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _healthStatusMessage!,
                                style: AppTextStyles.body(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  color: _isServerOnline == true
                                      ? AppColors.primaryDark
                                      : AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_aiServiceHealth != null) ...<Widget>[
                      const SizedBox(height: 10),
                      AiServiceTelemetryCard(aiHealth: _aiServiceHealth!),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed:
                            _isCheckingHealth ? null : _checkServerHealth,
                        icon: _isCheckingHealth
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.network_check_rounded),
                        label: Text(
                          _isCheckingHealth
                              ? 'Đang kiểm tra 3 tầng...'
                              : 'Kiểm tra kết nối hệ thống (/health)',
                        ),
                      ),
                    ),
                  ],
                ),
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
                icon: Icons.school_outlined,
                title: 'Thông tin đề tài NCKH',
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
                                'Phiên bản 1.0.0 • ĐH Cần Thơ (CTU)',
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
                    const SettingsInfoRow(
                      label: 'Mã đề tài',
                      value:
                          'TSV2026-122 — Hệ thống gợi ý công thức nấu ăn truyền thống ĐBSCL qua nhận diện hình ảnh',
                    ),
                    const SizedBox(height: 8),
                    const SettingsInfoRow(
                      label: 'Mô hình thị giác AI',
                      value: 'RF-DETR-Medium v5 (32 lớp nguyên liệu)',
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
