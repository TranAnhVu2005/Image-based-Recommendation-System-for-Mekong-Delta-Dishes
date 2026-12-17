import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:fe/core/config/app_assets.dart';
import 'package:fe/features/scan/data/models/scan_result.dart';
import 'package:fe/features/scan/presentation/widgets/scan_bounding_box_overlay.dart';

class ScanHeroCard extends StatelessWidget {
  const ScanHeroCard({
    super.key,
    required this.imageBytes,
    required this.isScanning,
    required this.detections,
    required this.showBoundingBoxes,
    required this.onToggleBoundingBoxes,
    required this.onScanNow,
    required this.onPickFromGallery,
    this.imageWidth,
    this.imageHeight,
    this.modelName,
    this.inferenceTimeMs,
  });

  final Uint8List? imageBytes;
  final bool isScanning;
  final List<ScanDetection> detections;
  final int? imageWidth;
  final int? imageHeight;
  final String? modelName;
  final double? inferenceTimeMs;
  final bool showBoundingBoxes;
  final VoidCallback onToggleBoundingBoxes;
  final VoidCallback onScanNow;
  final VoidCallback onPickFromGallery;

  bool get _hasDrawableBoxes =>
      imageWidth != null &&
      imageHeight != null &&
      detections.any((ScanDetection item) => item.hasValidBbox);

  String? get _telemetryLabel {
    final String rawModel = (modelName ?? '').trim();
    if (rawModel.isEmpty && inferenceTimeMs == null) {
      return null;
    }
    String modelLabel;
    switch (rawModel.toLowerCase()) {
      case 'rfdetr':
        modelLabel = 'RF-DETR';
        break;
      case 'yolo26':
        modelLabel = 'YOLO26';
        break;
      case 'rtdetr':
        modelLabel = 'RT-DETR';
        break;
      default:
        modelLabel = rawModel.isNotEmpty ? rawModel.toUpperCase() : 'AI Vision';
    }
    if (inferenceTimeMs != null) {
      return '$modelLabel • ${inferenceTimeMs!.round()} ms';
    }
    return modelLabel;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD1FAE5)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.document_scanner_outlined,
                  color: Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Nhận diện nguyên liệu',
                  style: GoogleFonts.inter(
                    color: const Color(0xFF14532D),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isScanning
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isScanning ? 'Đang quét' : 'Sẵn sàng',
                  style: GoogleFonts.inter(
                    color: isScanning
                        ? const Color(0xFF92400E)
                        : const Color(0xFF166534),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 210,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[Color(0xFFF0FDF4), Color(0xFFDCFCE7)],
                ),
              ),
              child: imageBytes == null
                  ? Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        Image.asset(
                          AppAssets.feastBanner,
                          fit: BoxFit.cover,
                          cacheWidth: 960,
                          errorBuilder: (_, _, _) =>
                              const ColoredBox(color: Color(0xFFF0FDF4)),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: <Color>[
                                Color(0x52092616),
                                Color(0x880B331C),
                              ],
                            ),
                          ),
                        ),
                        Center(
                          child: Container(
                            width: 215,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.93),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFBBF7D0),
                              ),
                              boxShadow: const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x26000000),
                                  blurRadius: 14,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                const Icon(
                                  Icons.photo_camera_outlined,
                                  color: Color(0xFF16A34A),
                                  size: 24,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Chưa có ảnh quét',
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF166534),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Nhấn nút bên dưới để mở camera và nhận diện nguyên liệu.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    color: const Color(0xFF166534),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : Stack(
                      children: <Widget>[
                        Positioned.fill(
                          child: Image.memory(imageBytes!, fit: BoxFit.cover),
                        ),
                        if (_hasDrawableBoxes && showBoundingBoxes)
                          Positioned.fill(
                            child: ScanBoundingBoxOverlay(
                              detections: detections,
                              imageWidth: imageWidth!,
                              imageHeight: imageHeight!,
                            ),
                          ),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: _hasDrawableBoxes
                              ? Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: onToggleBoundingBoxes,
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: showBoundingBoxes
                                            ? const Color(0xCC15803D)
                                            : Colors.black.withValues(
                                                alpha: 0.55,
                                              ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.4,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Icon(
                                            showBoundingBoxes
                                                ? Icons.crop_free_rounded
                                                : Icons.visibility_off_outlined,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            showBoundingBoxes
                                                ? 'Khung AI'
                                                : 'Ẩn khung',
                                            style: GoogleFonts.inter(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Ảnh đã chụp',
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                        ),
                        if (_telemetryLabel != null)
                          Positioned(
                            left: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.bolt_rounded,
                                    size: 13,
                                    color: Color(0xFF4ADE80),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _telemetryLabel!,
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  onPressed: isScanning ? null : onScanNow,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: isScanning
                      ? const SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.camera_alt_rounded, size: 19),
                  label: Text(
                    isScanning ? 'Đang quét...' : 'Chụp ảnh',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: isScanning ? null : onPickFromGallery,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    side: const BorderSide(
                      color: Color(0xFF16A34A),
                      width: 1.4,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(
                    Icons.photo_library_outlined,
                    size: 18,
                    color: Color(0xFF16A34A),
                  ),
                  label: Text(
                    'Thư viện',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF16A34A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ScanActionToolbar extends StatelessWidget {
  const ScanActionToolbar({
    super.key,
    required this.canSuggest,
    required this.onSuggest,
    required this.onSaveToPantry,
    this.isLoading = false,
    this.isSavingPantry = false,
    this.ingredientCount = 0,
  });

  final bool canSuggest;
  final bool isLoading;
  final bool isSavingPantry;
  final VoidCallback onSuggest;
  final VoidCallback onSaveToPantry;
  final int ingredientCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          flex: 3,
          child: FilledButton.icon(
            onPressed: canSuggest ? onSuggest : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 46),
              backgroundColor: const Color(0xFF16A34A),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: isLoading
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.auto_awesome_rounded, size: 18),
            label: Text(
              isLoading ? 'Đang tìm món...' : 'Gợi ý ($ingredientCount NL)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: OutlinedButton.icon(
            onPressed: isSavingPantry ? null : onSaveToPantry,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 46),
              backgroundColor: Colors.white.withValues(alpha: 0.94),
              foregroundColor: const Color(0xFF15803D),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              side: const BorderSide(color: Color(0xFFBBF7D0), width: 1.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: isSavingPantry
                ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.kitchen_outlined, size: 18),
            label: Text(
              'Lưu tủ',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
