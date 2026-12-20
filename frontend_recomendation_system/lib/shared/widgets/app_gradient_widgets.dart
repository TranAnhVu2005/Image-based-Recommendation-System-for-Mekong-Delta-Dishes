import 'package:flutter/material.dart';

import 'package:fe/core/theme/app_theme.dart';

/// Nút hành động chính dùng nền chuyển sắc theo Bếp Quê Gradient UI Skill.
/// Hỗ trợ hiệu ứng scale nhẹ khi nhấn (`0.97`), trạng thái loading và disabled (`opacity 0.45`).
class GradientButton extends StatefulWidget {
  const GradientButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.gradient = AppGradients.brand,
    this.height = 48,
    this.borderRadius = 16,
    this.isLoading = false,
    this.expanded = true,
    this.textStyle,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final Gradient gradient;
  final double height;
  final double borderRadius;
  final bool isLoading;
  final bool expanded;
  final TextStyle? textStyle;
  final EdgeInsetsGeometry padding;

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = widget.onPressed != null && !widget.isLoading;
    final bool disableAnim = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final Widget content = Row(
      mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (widget.isLoading) ...<Widget>[
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (widget.icon != null) ...<Widget>[
          Icon(widget.icon, size: 19, color: Colors.white),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                widget.textStyle ??
                AppTextStyles.label(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );

    final Widget button = AnimatedOpacity(
      duration: Duration(milliseconds: disableAnim ? 0 : 150),
      opacity: isEnabled ? 1.0 : 0.45,
      child: AnimatedScale(
        scale: (_pressed && isEnabled && !disableAnim) ? 0.97 : 1.0,
        duration: Duration(milliseconds: disableAnim ? 0 : 120),
        curve: Curves.easeOutCubic,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: isEnabled
                ? <BoxShadow>[
                    BoxShadow(
                      color: AppColors.brandStart.withValues(alpha: 0.24),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: InkWell(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              onTap: isEnabled ? widget.onPressed : null,
              onHighlightChanged: (bool value) {
                if (mounted && _pressed != value) {
                  setState(() => _pressed = value);
                }
              },
              child: Container(
                height: widget.height,
                padding: widget.padding,
                alignment: Alignment.center,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );

    return widget.expanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}

/// Chữ tiêu đề ngắn (1–2 dòng) phủ chuyển sắc bằng `ShaderMask`.
/// Không nên dùng cho đoạn văn dài để đảm bảo dễ đọc.
class GradientText extends StatelessWidget {
  const GradientText(
    this.text, {
    super.key,
    required this.style,
    this.gradient = AppGradients.brand,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  final String text;
  final TextStyle style;
  final Gradient gradient;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (Rect bounds) => gradient.createShader(
        Rect.fromLTWH(0, 0, bounds.width, bounds.height),
      ),
      child: Text(
        text,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
        style: style.copyWith(color: Colors.white),
      ),
    );
  }
}

/// Thẻ nổi bật có viền chuyển sắc mảnh (`1.5dp`) bao quanh nền trắng sạch.
/// Dùng cho thẻ "Món phù hợp nhất", thẻ chào Opop và khối tổng quan Tủ bếp.
class GradientBorderCard extends StatelessWidget {
  const GradientBorderCard({
    super.key,
    required this.child,
    this.gradient = AppGradients.brand,
    this.borderWidth = 1.5,
    this.borderRadius = 20,
    this.backgroundColor = AppColors.surface,
    this.padding = const EdgeInsets.all(16),
    this.boxShadow = AppDecorations.softShadow,
  });

  final Widget child;
  final Gradient gradient;
  final double borderWidth;
  final double borderRadius;
  final Color backgroundColor;
  final EdgeInsetsGeometry padding;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final double innerRadius = (borderRadius - borderWidth).clamp(0, 999);
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: boxShadow,
      ),
      padding: EdgeInsets.all(borderWidth),
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(innerRadius),
        ),
        padding: padding,
        child: child,
      ),
    );
  }
}

/// Thanh tiến độ chuyển sắc mượt (`AnimatedFractionallySizedBox`) cho bước nấu và tỷ lệ khớp nguyên liệu.
class GradientProgressBar extends StatelessWidget {
  const GradientProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.borderRadius = 999,
    this.gradient = AppGradients.brand,
    this.trackColor = AppColors.surfaceMuted,
  });

  /// Giá trị tiến độ trong khoảng `[0.0, 1.0]`.
  final double value;
  final double height;
  final double borderRadius;
  final Gradient gradient;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final double clamped = value.clamp(0.0, 1.0);
    final bool disableAnim = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        height: height,
        width: double.infinity,
        color: trackColor,
        alignment: Alignment.centerLeft,
        child: AnimatedFractionallySizedBox(
          duration: Duration(milliseconds: disableAnim ? 0 : 280),
          curve: Curves.easeOutCubic,
          widthFactor: clamped,
          heightFactor: 1.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(borderRadius),
            ),
          ),
        ),
      ),
    );
  }
}
