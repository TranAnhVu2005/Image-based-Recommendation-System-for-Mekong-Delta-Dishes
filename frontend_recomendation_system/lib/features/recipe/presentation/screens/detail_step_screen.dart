import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/core/utils/cooking_tts_service.dart';
import 'package:fe/shared/widgets/app_gradient_widgets.dart';
import 'package:fe/features/recipe/data/models/recipe_detail.dart';
import 'package:fe/features/recipe/data/services/recipe_service.dart';
import 'package:fe/features/recipe/presentation/widgets/cooking_step_timer_card.dart';
import 'package:fe/shared/widgets/app_screen_background.dart';

/// Màn hình hướng dẫn nấu ăn từng bước cùng linh vật Opop (`step_1..step_5.png`) và hộp thoại chúc mừng khi hoàn tất.
class DetailStepScreen extends StatefulWidget {
  const DetailStepScreen({
    super.key,
    required this.recipeId,
    this.initialStep = 0,
  });

  final String recipeId;
  final int initialStep;

  @override
  State<DetailStepScreen> createState() => _DetailStepScreenState();
}

class _DetailStepScreenState extends State<DetailStepScreen> {
  final RecipeService _service = const RecipeService();

  bool _isLoading = true;
  bool _isSpeaking = false;
  String? _error;
  RecipeDetail? _detail;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    CookingTtsService.stop();
    super.dispose();
  }

  Future<void> _stopSpeaking() async {
    await CookingTtsService.stop();
    if (mounted && _isSpeaking) {
      setState(() => _isSpeaking = false);
    }
  }

  Future<void> _toggleSpeakStep(
    RecipeStep step,
    String stepHeadline,
    int displayNumber,
  ) async {
    if (_isSpeaking) {
      await _stopSpeaking();
      return;
    }
    final StringBuffer buffer = StringBuffer('Bước $displayNumber: $stepHeadline. ${step.description}');
    final String tip = (step.tip ?? '').trim();
    if (tip.isNotEmpty) {
      buffer.write(' Mẹo nấu ngon: $tip');
    }
    setState(() => _isSpeaking = true);
    final bool ok = await CookingTtsService.speak(buffer.toString());
    if (!ok && mounted) {
      setState(() => _isSpeaking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thiết bị hiện tại chưa hỗ trợ đọc giọng nói.'),
        ),
      );
    }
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

      final int maxIndex = detail.steps.isEmpty ? 0 : detail.steps.length - 1;
      final int startIndex = widget.initialStep.clamp(0, maxIndex);

      setState(() {
        _detail = detail;
        _index = startIndex;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được các bước nấu: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _showTimerFinishedDialog(String stepHeadline) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: GradientBorderCard(
            gradient: AppGradients.energy,
            borderWidth: 2,
            borderRadius: 24,
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 148,
                  height: 148,
                  child: Image.asset(
                    AppAssets.opopCelebrate,
                    fit: BoxFit.contain,
                    cacheWidth: 360,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.notifications_active_rounded,
                      size: 64,
                      color: AppColors.accent,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                GradientText(
                  'Hết giờ rồi!',
                  gradient: AppGradients.energyDeep,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.display(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Opop nhắc bạn kiểm tra hoặc tắt bếp cho "$stepHeadline" nhé!',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body(
                    fontSize: 13.5,
                    height: 1.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                GradientButton(
                  gradient: AppGradients.energyDeep,
                  label: 'Đã hiểu, cảm ơn Opop!',
                  height: 46,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showCompletionDialog(String recipeName) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 176,
                  height: 176,
                  child: Image.asset(
                    AppAssets.opopCelebrate,
                    fit: BoxFit.contain,
                    cacheWidth: 440,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.celebration_rounded,
                      size: 64,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Xuất sắc! Hoàn thành món ăn',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.display(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Opop chúc bạn thưởng thức "$recipeName" thật ngon miệng nhé!',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body(
                    fontSize: 13.5,
                    height: 1.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: Text(
                      'Thưởng thức thôi!',
                      style: AppTextStyles.label(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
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
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body(color: AppColors.danger),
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
    if (detail.steps.isEmpty) {
      return AppScreenBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: AppColors.surface,
            elevation: 0,
          ),
          body: Center(
            child: Text(
              'Công thức này chưa có bước nấu.',
              style: AppTextStyles.body(
                fontSize: 14,
                color: AppColors.inkSecondary,
              ),
            ),
          ),
        ),
      );
    }

    final RecipeStep step = detail.steps[_index];
    final int total = detail.steps.length;
    final int displayNumber = step.stepNumber == 0
        ? _index + 1
        : step.stepNumber;
    final String stepHeadline = step.title.trim().isNotEmpty
        ? step.title.trim()
        : 'Bước $displayNumber';

    return AppScreenBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: AppColors.surface.withValues(alpha: 0.96),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.ink),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
                return;
              }
              context.go(
                '${AppRoutes.detailRecipeBase}/${Uri.encodeComponent(widget.recipeId)}',
              );
            },
          ),
          centerTitle: true,
          title: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                detail.recipe.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.dishTitle(
                  color: AppColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Bước $displayNumber/$total',
                style: AppTextStyles.caption(
                  color: AppColors.inkSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GradientProgressBar(
                value: (_index + 1) / total,
                height: 9,
                gradient: _index == total - 1
                    ? AppGradients.energy
                    : AppGradients.brand,
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${_index + 1} / $total',
                  style: AppTextStyles.mono(
                    color: AppColors.inkSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight - 32,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Container(
                              width: 176,
                              height: 176,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: AppColors.border,
                                  width: 1.0,
                                ),
                                boxShadow: AppDecorations.softShadow,
                              ),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                child: Image.asset(
                                  AppAssets.opopForCookingStep(
                                    stepNumber: displayNumber,
                                    totalSteps: total,
                                  ),
                                  key: ValueKey<int>(displayNumber),
                                  fit: BoxFit.contain,
                                  cacheWidth: 440,
                                  filterQuality: FilterQuality.medium,
                                  errorBuilder: (_, _, _) => Center(
                                    child: Text(
                                      '$displayNumber',
                                      style: AppTextStyles.display(
                                        color: AppColors.primary,
                                        fontSize: 42,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Bước $displayNumber',
                                style: AppTextStyles.caption(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              stepHeadline,
                              textAlign: TextAlign.center,
                              style: AppTextStyles.display(
                                color: AppColors.ink,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: AppDecorations.card(radius: 20),
                              child: Column(
                                children: <Widget>[
                                  Text(
                                    step.description,
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.body(
                                      color: AppColors.ink,
                                      fontSize: 16,
                                      height: 1.65,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton.icon(
                                    onPressed: () => _toggleSpeakStep(
                                      step,
                                      stepHeadline,
                                      displayNumber,
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _isSpeaking
                                          ? AppColors.accent
                                          : AppColors.primary,
                                      side: BorderSide(
                                        color: _isSpeaking
                                            ? AppColors.accentBorder
                                            : AppColors.primaryBorder,
                                      ),
                                      backgroundColor: _isSpeaking
                                          ? AppColors.accentSoft
                                          : AppColors.primarySoft,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                    ),
                                    icon: Icon(
                                      _isSpeaking
                                          ? Icons.stop_circle_outlined
                                          : Icons.volume_up_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _isSpeaking
                                          ? 'Dừng đọc'
                                          : 'Đọc hướng dẫn',
                                      style: AppTextStyles.label(
                                        fontSize: 13,
                                        color: _isSpeaking
                                            ? AppColors.accent
                                            : AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            CookingStepTimerCard(
                              key: ValueKey<int>(displayNumber),
                              initialSeconds: detectStepDurationSeconds(
                                durationMinutes: step.durationMinutes,
                                description: step.description,
                              ),
                              onFinished: () =>
                                  _showTimerFinishedDialog(stepHeadline),
                            ),
                            if ((step.tip ?? '').trim().isNotEmpty) ...<Widget>[
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.accentSoft,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.accentBorder,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Icon(
                                      Icons.lightbulb_outline_rounded,
                                      size: 18,
                                      color: AppColors.accent,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Mẹo nấu ngon: ${step.tip!.trim()}',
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
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.98),
            border: const Border(
              top: BorderSide(color: AppColors.border, width: 0.9),
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x143D2B1F),
                blurRadius: 14,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        side: const BorderSide(
                          width: 1.2,
                          color: AppColors.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _index == 0
                          ? null
                          : () {
                              _stopSpeaking();
                              setState(() {
                                _index -= 1;
                              });
                            },
                      child: Text(
                        'Bước trước',
                        style: AppTextStyles.label(
                          color: _index == 0
                              ? AppColors.inkMuted
                              : AppColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GradientButton(
                      height: 50,
                      borderRadius: 16,
                      gradient: _index == total - 1
                          ? AppGradients.energyDeep
                          : AppGradients.brand,
                      label: _index == total - 1 ? 'Hoàn tất' : 'Bước tiếp',
                      onPressed: () async {
                        await _stopSpeaking();
                        if (_index == total - 1) {
                          await _showCompletionDialog(detail.recipe.name);
                          if (!context.mounted) return;

                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(
                              '${AppRoutes.detailRecipeBase}/${Uri.encodeComponent(widget.recipeId)}',
                            );
                          }
                          return;
                        }

                        setState(() {
                          _index += 1;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
