import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:fe/features/scan/data/models/scan_result.dart';

/// Vẽ khung nhận diện (bounding box) cùng nhãn tiếng Việt và độ tin cậy AI
/// đè chính xác lên ảnh hiển thị với [BoxFit.cover].
class ScanBoundingBoxOverlay extends StatelessWidget {
  const ScanBoundingBoxOverlay({
    super.key,
    required this.detections,
    required this.imageWidth,
    required this.imageHeight,
  });

  final List<ScanDetection> detections;
  final int imageWidth;
  final int imageHeight;

  @override
  Widget build(BuildContext context) {
    final List<ScanDetection> drawable = detections
        .where((ScanDetection d) => d.hasValidBbox)
        .toList();
    if (drawable.isEmpty || imageWidth <= 0 || imageHeight <= 0) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: CustomPaint(
        painter: _BoundingBoxPainter(
          detections: drawable,
          imageWidth: imageWidth.toDouble(),
          imageHeight: imageHeight.toDouble(),
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _BoundingBoxPainter extends CustomPainter {
  const _BoundingBoxPainter({
    required this.detections,
    required this.imageWidth,
    required this.imageHeight,
  });

  final List<ScanDetection> detections;
  final double imageWidth;
  final double imageHeight;

  static const List<Color> _palette = <Color>[
    Color(0xFF22C55E),
    Color(0xFFF59E0B),
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
    Color(0xFF84CC16),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 ||
        size.height <= 0 ||
        imageWidth <= 0 ||
        imageHeight <= 0) {
      return;
    }

    // Khớp chính xác phép biến đổi BoxFit.cover của Image.memory
    final double scale = math.max(
      size.width / imageWidth,
      size.height / imageHeight,
    );
    final double renderedW = imageWidth * scale;
    final double renderedH = imageHeight * scale;
    final double offsetX = (size.width - renderedW) / 2.0;
    final double offsetY = (size.height - renderedH) / 2.0;

    for (int i = 0; i < detections.length; i++) {
      final ScanDetection item = detections[i];
      final List<double>? bbox = item.bbox;
      if (bbox == null || bbox.length != 4) continue;

      final double left = (bbox[0] * scale + offsetX).clamp(0.0, size.width);
      final double top = (bbox[1] * scale + offsetY).clamp(0.0, size.height);
      final double right = (bbox[2] * scale + offsetX).clamp(0.0, size.width);
      final double bottom = (bbox[3] * scale + offsetY).clamp(0.0, size.height);

      if (right - left < 6 || bottom - top < 6) continue;

      final Color color = _palette[i % _palette.length];
      final RRect boxRRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(left, top, right, bottom),
        const Radius.circular(8),
      );

      final Paint fillPaint = Paint()
        ..color = color.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(boxRRect, fillPaint);

      final Paint strokePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawRRect(boxRRect, strokePaint);

      final String displayName =
          (item.ingredientName ?? item.detectedName).trim();
      final int pct = (item.confidence * 100).round().clamp(0, 100);
      final String labelText =
          displayName.isNotEmpty ? '$displayName $pct%' : '$pct%';

      final TextPainter textPainter = TextPainter(
        text: TextSpan(
          text: labelText,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: math.max(40.0, size.width - 12));

      const double padH = 6.0;
      const double padV = 3.0;
      final double pillW = textPainter.width + padH * 2;
      final double pillH = textPainter.height + padV * 2;

      double pillLeft = left;
      if (pillLeft + pillW > size.width - 4) {
        pillLeft = math.max(4.0, size.width - pillW - 4);
      }
      double pillTop = top - pillH - 2;
      if (pillTop < 4) {
        pillTop = math.min(top + 4, math.max(4.0, size.height - pillH - 4));
      }

      final RRect labelPill = RRect.fromRectAndRadius(
        Rect.fromLTWH(pillLeft, pillTop, pillW, pillH),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        labelPill,
        Paint()..color = color.withValues(alpha: 0.92),
      );
      textPainter.paint(canvas, Offset(pillLeft + padH, pillTop + padV));
    }
  }

  @override
  bool shouldRepaint(covariant _BoundingBoxPainter oldDelegate) {
    return oldDelegate.detections != detections ||
        oldDelegate.imageWidth != imageWidth ||
        oldDelegate.imageHeight != imageHeight;
  }
}
