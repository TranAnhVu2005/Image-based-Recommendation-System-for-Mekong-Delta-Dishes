import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/shared/widgets/app_gradient_widgets.dart';

/// Tự động xác định số giây gợi ý cho một bước nấu:
/// - Ưu tiên `durationMinutes` từ Backend nếu > 0.
/// - Nếu mô tả bước ghi theo giây (ví dụ `"5 giây"`, `"5s"`), trả về đúng số giây.
/// - Nếu mô tả bước ghi theo phút (ví dụ `"kho 15 phút"`, `"luộc 5-7 phút"`), quy đổi sang giây.
int? detectStepDurationSeconds({
  int? durationMinutes,
  required String description,
}) {
  if (durationMinutes != null && durationMinutes > 0) {
    return durationMinutes * 60;
  }

  final RegExp secondsPattern = RegExp(
    r'(\d{1,4})\s*(?:[-–]\s*\d{1,4}\s*)?(?:giây|s)\b',
    caseSensitive: false,
  );
  final RegExpMatch? secMatch = secondsPattern.firstMatch(description);
  if (secMatch != null) {
    final int? parsedSec = int.tryParse(secMatch.group(1) ?? '');
    if (parsedSec != null && parsedSec > 0 && parsedSec <= 3600) {
      return parsedSec;
    }
  }

  final RegExp minutesPattern = RegExp(
    r'(\d{1,3})\s*(?:[-–]\s*\d{1,3}\s*)?phút\b',
    caseSensitive: false,
  );
  final RegExpMatch? minMatch = minutesPattern.firstMatch(description);
  if (minMatch == null) return null;

  final int? parsedMin = int.tryParse(minMatch.group(1) ?? '');
  if (parsedMin == null || parsedMin <= 0 || parsedMin > 240) return null;
  return parsedMin * 60;
}

/// Định dạng số giây còn lại thành chuỗi `MM:SS` (ví dụ `300` -> `"05:00"`).
String formatCountdown(int remainingSeconds) {
  final int safe = remainingSeconds < 0 ? 0 : remainingSeconds;
  final int minutes = safe ~/ 60;
  final int seconds = safe % 60;
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}

/// Thẻ đồng hồ hẹn giờ đếm ngược ngay trên màn hình từng bước nấu (`DetailStepScreen`).
class CookingStepTimerCard extends StatefulWidget {
  const CookingStepTimerCard({
    super.key,
    required this.initialSeconds,
    required this.onFinished,
  });

  /// Nếu `null`, hiển thị nút gọn `"+ Hẹn giờ cho bước này"` để người dùng tự mở khi cần.
  final int? initialSeconds;
  final VoidCallback onFinished;

  @override
  State<CookingStepTimerCard> createState() => _CookingStepTimerCardState();
}

class _CookingStepTimerCardState extends State<CookingStepTimerCard> {
  Timer? _timer;
  late bool _expanded;
  late int _totalSeconds;
  late int _remainingSeconds;
  bool _isRunning = false;
  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initialSeconds != null && widget.initialSeconds! > 0;
    _totalSeconds = _expanded ? widget.initialSeconds! : 300;
    _remainingSeconds = _totalSeconds;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static const MethodChannel _alarmChannel = MethodChannel('bep_que/timer_alert');

  Future<void> _triggerTimerAlarm() async {
    try {
      await _alarmChannel.invokeMethod<void>('triggerAlarm');
    } catch (_) {
      // Dự phòng cho Web / iOS / môi trường test không có MethodChannel Android.
      await HapticFeedback.vibrate();
      await SystemSound.play(SystemSoundType.alert);
    }
  }

  void _toggleStartPause() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }

    if (_remainingSeconds <= 0) {
      setState(() {
        _remainingSeconds = _totalSeconds;
        _isFinished = false;
      });
    }

    setState(() {
      _isRunning = true;
      _isFinished = false;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
          _isFinished = true;
        });
        _triggerTimerAlarm();
        widget.onFinished();
        return;
      }

      setState(() => _remainingSeconds -= 1);
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _remainingSeconds = _totalSeconds;
      _isRunning = false;
      _isFinished = false;
    });
  }

  void _adjustMinutes(int delta) {
    if (_isRunning) return;
    final int currentMinutes = (_totalSeconds / 60).round();
    final int nextMinutes = (currentMinutes + delta).clamp(1, 180);
    setState(() {
      _totalSeconds = nextMinutes * 60;
      _remainingSeconds = _totalSeconds;
      _isFinished = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_expanded) {
      return OutlinedButton.icon(
        onPressed: () => setState(() => _expanded = true),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primaryBorder),
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
        icon: const Icon(Icons.timer_outlined, size: 17),
        label: const Text('+ Hẹn giờ cho bước này'),
      );
    }

    final double elapsed = _totalSeconds > 0
        ? (_totalSeconds - _remainingSeconds) / _totalSeconds
        : 0.0;

    return GradientBorderCard(
      gradient: _isFinished ? AppGradients.energy : AppGradients.brand,
      borderWidth: 1.5,
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                _isFinished
                    ? Icons.notifications_active_rounded
                    : Icons.timer_outlined,
                size: 18,
                color: _isFinished ? AppColors.accent : AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                _isFinished ? 'Hết giờ rồi!' : 'Hẹn giờ nấu ăn',
                style: AppTextStyles.label(
                  fontSize: 13,
                  color: _isFinished ? AppColors.accent : AppColors.primary,
                ),
              ),
              const Spacer(),
              if (!_isRunning) ...<Widget>[
                _AdjustPill(
                  label: '-1p',
                  onTap: () => _adjustMinutes(-1),
                ),
                const SizedBox(width: 6),
                _AdjustPill(
                  label: '+1p',
                  onTap: () => _adjustMinutes(1),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            formatCountdown(_remainingSeconds),
            style: AppTextStyles.mono(
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: _isFinished ? AppColors.accent : AppColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          GradientProgressBar(
            value: elapsed,
            height: 7,
            gradient: _isFinished ? AppGradients.energy : AppGradients.brand,
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                flex: 3,
                child: GradientButton(
                  height: 44,
                  borderRadius: 14,
                  gradient: _isFinished
                      ? AppGradients.energyDeep
                      : AppGradients.brand,
                  icon: _isRunning
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  label: _isRunning
                      ? 'Tạm dừng'
                      : (_isFinished ? 'Đếm lại' : 'Bắt đầu'),
                  onPressed: _toggleStartPause,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: _reset,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.replay_rounded, size: 17),
                  label: const Text('Đặt lại'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdjustPill extends StatelessWidget {
  const _AdjustPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          label,
          style: AppTextStyles.mono(
            fontSize: 11,
            color: AppColors.inkSecondary,
          ),
        ),
      ),
    );
  }
}
