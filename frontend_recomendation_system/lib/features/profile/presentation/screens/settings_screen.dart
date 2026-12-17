import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/network/api_client.dart';
import 'package:fe/features/pantry/pantry.dart';
import 'package:fe/features/recipe/recipe.dart';
import 'package:fe/features/scan/scan.dart';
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
      setState(() {
        _isCheckingHealth = false;
        _isServerOnline = true;
        _latencyMs = stopwatch.elapsedMilliseconds;
        _healthStatusMessage =
            'Kết nối máy chủ thành công (status: $status • ${_latencyMs}ms)';
      });
    } catch (e) {
      stopwatch.stop();
      if (!mounted) return;
      setState(() {
        _isCheckingHealth = false;
        _isServerOnline = false;
        _latencyMs = null;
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
            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 17),
          ),
          content: Text(
            'Thao tác này sẽ xóa toàn bộ $_scanHistoryCount phiên quét nguyên liệu được lưu cục bộ trên máy này.',
            style: GoogleFonts.inter(fontSize: 14, height: 1.45),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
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
      const SnackBar(content: Text('Đã xóa toàn bộ lịch sử quét trên thiết bị.')),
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
          onRefresh: _loadOverviewStats,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: _StatPill(
                      icon: Icons.kitchen_rounded,
                      label: 'Tủ lạnh',
                      value: _pantryCount?.toString() ?? '—',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatPill(
                      icon: Icons.history_rounded,
                      label: 'Lần quét',
                      value: '$_scanHistoryCount',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatPill(
                      icon: Icons.menu_book_rounded,
                      label: 'Công thức',
                      value: _totalRecipesCount?.toString() ?? '96',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _QuickActionTile(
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
              _SectionCard(
                icon: Icons.cloud_outlined,
                title: 'Kết nối máy chủ Backend',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _InfoRow(label: 'API Base URL', value: ApiConfig.baseUrl),
                    const SizedBox(height: 8),
                    _InfoRow(
                      label: 'Phiên thiết bị (X-User-Id)',
                      value: ApiConfig.defaultUserId,
                    ),
                    const SizedBox(height: 8),
                    _InfoRow(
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
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _isServerOnline == true
                                ? const Color(0xFFA7F3D0)
                                : const Color(0xFFFECACA),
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
                                  ? const Color(0xFF15803D)
                                  : const Color(0xFFB91C1C),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _healthStatusMessage!,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  color: _isServerOnline == true
                                      ? const Color(0xFF166534)
                                      : const Color(0xFF991B1B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
                              ? 'Đang kiểm tra kết nối...'
                              : 'Kiểm tra kết nối (/health)',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                icon: Icons.storage_outlined,
                title: 'Dữ liệu lưu trên thiết bị',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _InfoRow(
                      label: 'Bộ nhớ lịch sử quét cục bộ',
                      value: '$_scanHistoryCount phiên đã lưu',
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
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
              _SectionCard(
                icon: Icons.school_outlined,
                title: 'Thông tin đề tài NCKH',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            AppAssets.appLogo,
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                            cacheWidth: 160,
                            errorBuilder: (_, _, _) => const SizedBox(
                              width: 52,
                              height: 52,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Bếp Quê AI',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF14532D),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Phiên bản 1.0.0 • ĐH Cần Thơ (CTU)',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const _InfoRow(
                      label: 'Mã đề tài',
                      value:
                          'TSV2026-122 — Hệ thống gợi ý công thức nấu ăn truyền thống ĐBSCL qua nhận diện hình ảnh',
                    ),
                    const SizedBox(height: 8),
                    const _InfoRow(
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

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2ECE6)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 20, color: const Color(0xFF16A34A)),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: const Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFBBF7D0)),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x10000000),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFF15803D), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF4B5563),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF15803D),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2ECE6)),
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
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: const Color(0xFF15803D)),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF111827),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: const Color(0xFF6B7280),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF1F2937),
          ),
        ),
      ],
    );
  }
}
