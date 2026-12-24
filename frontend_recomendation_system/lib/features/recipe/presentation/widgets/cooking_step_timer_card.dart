import 'dart:async';

import 'package:flutter/cupertino.dart';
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

  Future<void> _openDurationPicker() async {
    if (_isRunning) return;
    final int? picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DurationPickerSheet(initialSeconds: _totalSeconds),
    );
    if (picked == null || picked <= 0 || !mounted) return;
    setState(() {
      _totalSeconds = picked;
      _remainingSeconds = picked;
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
              if (!_isRunning)
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _openDurationPicker,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.tune_rounded,
                          size: 13,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Sửa giờ',
                          style: AppTextStyles.label(
                            fontSize: 11.5,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _isRunning ? null : _openDurationPicker,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    formatCountdown(_remainingSeconds),
                    style: AppTextStyles.mono(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: _isFinished ? AppColors.accent : AppColors.ink,
                    ),
                  ),
                  if (!_isRunning) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      'Chạm để chỉnh giờ',
                      style: AppTextStyles.caption(
                        fontSize: 11,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ],
              ),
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

/// Bottom sheet chọn thời gian hẹn giờ bằng bánh xe cuộn Phút : Giây (00–180 : 00–59)
/// kèm hàng chip chọn nhanh (`30s`, `3p`, `5p`, `10p`, `15p`, `30p`).
class _DurationPickerSheet extends StatefulWidget {
  const _DurationPickerSheet({required this.initialSeconds});

  final int initialSeconds;

  @override
  State<_DurationPickerSheet> createState() => _DurationPickerSheetState();
}

class _DurationPickerSheetState extends State<_DurationPickerSheet> {
  static const int _maxMinutes = 180;
  static const List<({String label, int seconds})> _presets =
      <({String label, int seconds})>[
        (label: '30s', seconds: 30),
        (label: '3p', seconds: 180),
        (label: '5p', seconds: 300),
        (label: '10p', seconds: 600),
        (label: '15p', seconds: 900),
        (label: '30p', seconds: 1800),
      ];

  late int _minutes;
  late int _seconds;
  late final FixedExtentScrollController _minuteController;
  late final FixedExtentScrollController _secondController;

  @override
  void initState() {
    super.initState();
    final int safeTotal = widget.initialSeconds.clamp(0, _maxMinutes * 60 + 59);
    _minutes = (safeTotal ~/ 60).clamp(0, _maxMinutes);
    _seconds = safeTotal % 60;
    _minuteController = FixedExtentScrollController(initialItem: _minutes);
    _secondController = FixedExtentScrollController(initialItem: _seconds);
  }

  @override
  void dispose() {
    _minuteController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  void _applyPreset(int totalSeconds) {
    final int m = (totalSeconds ~/ 60).clamp(0, _maxMinutes);
    final int s = totalSeconds % 60;
    setState(() {
      _minutes = m;
      _seconds = s;
    });
    _minuteController.jumpToItem(m);
    _secondController.jumpToItem(s);
  }

  @override
  Widget build(BuildContext context) {
    final int totalSeconds = _minutes * 60 + _seconds;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.timer_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Chỉnh thời gian hẹn giờ',
                      style: AppTextStyles.heading(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  Text(
                    formatCountdown(totalSeconds),
                    style: AppTextStyles.mono(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _presets.map((preset) {
                  final bool selected = totalSeconds == preset.seconds;
                  return InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => _applyPreset(preset.seconds),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        preset.label,
                        style: AppTextStyles.mono(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Phút',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Giây',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                height: 168,
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: _minuteController,
                        itemExtent: 40,
                        useMagnifier: true,
                        magnification: 1.12,
                        onSelectedItemChanged: (int value) {
                          setState(() => _minutes = value);
                        },
                        children: List<Widget>.generate(
                          _maxMinutes + 1,
                          (int i) => Center(
                            child: Text(
                              i.toString().padLeft(2, '0'),
                              style: AppTextStyles.mono(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Text(
                      ':',
                      style: AppTextStyles.mono(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    Expanded(
                      child: CupertinoPicker(
                        scrollController: _secondController,
                        itemExtent: 40,
                        useMagnifier: true,
                        magnification: 1.12,
                        onSelectedItemChanged: (int value) {
                          setState(() => _seconds = value);
                        },
                        children: List<Widget>.generate(
                          60,
                          (int i) => Center(
                            child: Text(
                              i.toString().padLeft(2, '0'),
                              style: AppTextStyles.mono(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: GradientButton(
                      height: 46,
                      borderRadius: 14,
                      label: 'Áp dụng',
                      onPressed: totalSeconds > 0
                          ? () => Navigator.of(context).pop<int>(totalSeconds)
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
