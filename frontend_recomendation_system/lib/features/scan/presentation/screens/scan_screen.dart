import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/config/app_assets.dart';
import 'package:fe/core/utils/ingredient_icon_utils.dart';
import 'package:fe/core/utils/recipe_format_utils.dart';
import 'package:fe/core/utils/recipe_image_utils.dart';
import 'package:fe/features/ingredient/ingredient.dart';
import 'package:fe/features/pantry/pantry.dart';
import 'package:fe/features/recipe/recipe.dart';
import 'package:fe/features/scan/data/models/scan_result.dart';
import 'package:fe/features/scan/data/services/scan_api_service.dart';
import 'package:fe/features/scan/data/services/scan_local_storage_service.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  static String get _demoUserId => ApiConfig.defaultUserId;

  final ImagePicker _imagePicker = ImagePicker();

  bool _isScanning = false;
  bool _isSuggesting = false;
  bool _isSavingToPantry = false;
  String? _scanError;
  String? _suggestError;
  Uint8List? _capturedImageBytes;
  List<ScanDetection> _detected = <ScanDetection>[];
  RecipeSuggestion? _recipeSuggestion;

  Future<void> _scanWithSystemCamera() async {
    if (_isScanning) return;

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 88,
        maxWidth: 1920,
      );

      if (image == null) return;

      final Uint8List imageBytes = await image.readAsBytes();
      await _submitScan(imageBytes: imageBytes, fileName: image.name);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanError = 'Không thể mở camera hệ thống: $e';
      });
    }
  }

  Future<void> _scanFromGallery() async {
    if (_isScanning) return;

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1920,
      );

      if (image == null) return;

      final Uint8List imageBytes = await image.readAsBytes();
      await _submitScan(imageBytes: imageBytes, fileName: image.name);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanError = 'Không thể mở thư viện ảnh: $e';
      });
    }
  }

  Future<void> _submitScan({
    required Uint8List imageBytes,
    required String fileName,
  }) async {
    if (!mounted) return;

    setState(() {
      _isScanning = true;
      _scanError = null;
      _capturedImageBytes = imageBytes;
      _recipeSuggestion = null;
    });

    try {
      final ScanResult result = await ScanApiService.scanImageBytes(
        userId: _demoUserId,
        imageBytes: imageBytes,
        fileName: fileName,
      );

      // Debug log
      debugPrint('[ScanScreen] Scan result received:');
      debugPrint('[ScanScreen] - scanId: ${result.scanId}');
      debugPrint('[ScanScreen] - items count: ${result.items.length}');
      debugPrint(
        '[ScanScreen] - recipeSuggestion: ${result.recipeSuggestion != null}',
      );
      if (result.recipeSuggestion != null) {
        debugPrint(
          '[ScanScreen] - bestRecipe: ${result.recipeSuggestion!.bestRecipe}',
        );
        debugPrint(
          '[ScanScreen] - alternatives: ${result.recipeSuggestion!.alternativeRecipes.length}',
        );
      }

      await ScanLocalStorageService.saveScanResult(result);

      if (!mounted) return;
      setState(() {
        _detected = result.items;
        _recipeSuggestion = result.recipeSuggestion;
        _isScanning = false;
      });
    } catch (e) {
      debugPrint('[ScanScreen] Error: $e');
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _scanError = e.toString();
      });
    }
  }

  void _removeIngredient(int index) {
    setState(() {
      _detected = List<ScanDetection>.from(_detected)..removeAt(index);
    });
    _refreshRecipeSuggestion();
  }

  List<String> _collectIngredientNames() {
    return _detected
        .map(
          (ScanDetection item) =>
              (item.ingredientName ?? item.detectedName).trim(),
        )
        .where((String name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> _refreshRecipeSuggestion() async {
    final List<String> names = _collectIngredientNames();
    if (names.isEmpty) {
      if (!mounted) return;
      setState(() {
        _recipeSuggestion = null;
        _suggestError = null;
        _isSuggesting = false;
      });
      return;
    }

    setState(() {
      _isSuggesting = true;
      _suggestError = null;
    });

    try {
      final RecipeSuggestion suggestion = await RecipeSuggestionApiService.suggestRecipes(
        ingredients: names,
      );

      if (!mounted) return;
      setState(() {
        _recipeSuggestion = suggestion;
        _isSuggesting = false;
      });
    } catch (e) {
      debugPrint('[ScanScreen] Suggest error: $e');
      if (!mounted) return;
      setState(() {
        _isSuggesting = false;
        _suggestError = e.toString();
      });
    }
  }

  Future<String?> _addManualIngredientByText(String raw) async {
    final String clean = raw.trim();
    if (clean.isEmpty) return 'Vui lòng nhập tên nguyên liệu.';

    try {
      final List<IngredientItem> candidates =
          await IngredientApiService.searchIngredients(keyword: clean, limit: 10);

      final IngredientItem? matchedIngredient = _findBestIngredientMatch(
        query: clean,
        candidates: candidates,
      );

      final String finalName = matchedIngredient?.name ?? clean;
      final String finalIcon = IngredientIconUtils.resolveIcon(
        name: finalName,
        rawIcon: matchedIngredient?.icon,
      );

      final bool alreadyExists = _detected.any((ScanDetection item) {
        if (matchedIngredient != null &&
            matchedIngredient.id.isNotEmpty &&
            item.ingredientId == matchedIngredient.id) {
          return true;
        }
        final String existing = (item.ingredientName ?? item.detectedName)
            .trim()
            .toLowerCase();
        return existing == finalName.trim().toLowerCase();
      });

      if (alreadyExists) {
        return 'Nguyên liệu này đã có trong danh sách.';
      }

      final ScanDetection manualDetection = ScanDetection(
        detectedName: clean,
        confidence: 1.0,
        matched: matchedIngredient != null,
        ingredientId: matchedIngredient?.id,
        ingredientName: finalName,
        ingredientIcon: finalIcon,
        ingredientImageUrl: matchedIngredient?.imageUrl,
        ingredientCategoryName: matchedIngredient?.categoryName,
        isManual: true,
      );

      if (!mounted) return null;
      setState(() {
        _detected = <ScanDetection>[
          ..._detected,
          manualDetection,
        ];
      });

      await _refreshRecipeSuggestion();
      return null;
    } catch (e) {
      return 'Không thể tìm nguyên liệu: $e';
    }
  }

  void _showAddIngredientModal() {
    final TextEditingController modalController = TextEditingController();
    String? localError;
    bool localLoading = false;

    final List<String> quickSuggestions = <String>[
      'Trứng',
      'Cà chua',
      'Thịt bò',
      'Hành tây',
      'Tỏi',
      'Hành lá',
      'Đậu phụ',
      'Thịt lợn',
      'Cà rốt',
      'Ớt',
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext bottomSheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            Future<void> submit() async {
              final String text = modalController.text.trim();
              if (text.isEmpty) return;

              setModalState(() {
                localLoading = true;
                localError = null;
              });

              final String? err = await _addManualIngredientByText(text);
              if (!mounted || !bottomSheetContext.mounted) return;

              if (err != null) {
                setModalState(() {
                  localLoading = false;
                  localError = err;
                });
              } else {
                if (Navigator.canPop(bottomSheetContext)) {
                  Navigator.pop(bottomSheetContext);
                }
              }
            }

            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.add_circle_outline,
                          color: Color(0xFF16A34A),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Thêm nguyên liệu',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              'Nhập tên nguyên liệu có sẵn trong bếp của bạn',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(bottomSheetContext),
                        icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: modalController,
                          autofocus: true,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => submit(),
                          decoration: InputDecoration(
                            hintText: 'Ví dụ: Tôm, Cà rốt, Hành tây...',
                            hintStyle: GoogleFonts.inter(
                              color: const Color(0xFF94A3B8),
                              fontSize: 14,
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFF16A34A),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 48,
                        child: FilledButton(
                          onPressed: localLoading ? null : submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                          ),
                          child: localLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  'Thêm',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  if (localError != null) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      localError!,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFFDC2626),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    'Gợi ý nhanh:',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: quickSuggestions.map((String sug) {
                      return InkWell(
                        onTap: () {
                          modalController.text = sug;
                          modalController.selection =
                              TextSelection.fromPosition(
                            TextPosition(offset: sug.length),
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Text(
                            sug,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF334155),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildIngredient2ColumnGrid() {
    final int totalItems = _detected.length + 1;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.35,
      ),
      itemCount: totalItems,
      itemBuilder: (BuildContext context, int index) {
        if (index == _detected.length) {
          return _AddIngredientGridTile(
            onTap: _showAddIngredientModal,
          );
        }

        final ScanDetection item = _detected[index];
        return _IngredientGridCard(
          item: item,
          onDelete: () => _removeIngredient(index),
        );
      },
    );
  }

  IngredientItem? _findBestIngredientMatch({
    required String query,
    required List<IngredientItem> candidates,
  }) {
    if (candidates.isEmpty) {
      return null;
    }

    final String normalizedQuery = _normalizeText(query);

    IngredientItem? exactMatch;
    IngredientItem? startsWithMatch;
    IngredientItem? containsMatch;

    for (final IngredientItem candidate in candidates) {
      final String normalizedName = _normalizeText(candidate.name);

      if (normalizedName == normalizedQuery) {
        exactMatch = candidate;
        break;
      }

      if (startsWithMatch == null &&
          normalizedName.startsWith(normalizedQuery)) {
        startsWithMatch = candidate;
      }

      if (containsMatch == null && normalizedName.contains(normalizedQuery)) {
        containsMatch = candidate;
      }
    }

    return exactMatch ?? startsWithMatch ?? containsMatch;
  }

  String _normalizeText(String input) {
    return input.trim().toLowerCase();
  }

  Future<void> _saveDetectedToPantry() async {
    if (_isSavingToPantry || _detected.isEmpty) return;

    final List<String> ingredientIds = _detected
        .map((ScanDetection item) => (item.ingredientId ?? '').trim())
        .where((String id) => id.isNotEmpty)
        .toSet()
        .toList();

    if (ingredientIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chưa có nguyên liệu khớp CSDL để lưu vào tủ lạnh.'),
        ),
      );
      return;
    }

    setState(() {
      _isSavingToPantry = true;
    });

    int savedCount = 0;
    for (final String id in ingredientIds) {
      try {
        await PantryApiService.upsertItem(
          ingredientId: id,
          quantity: 'Vừa đủ',
        );
        savedCount++;
      } catch (_) {
        // Continue saving remaining detected items.
      }
    }

    if (!mounted) return;
    setState(() {
      _isSavingToPantry = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          savedCount > 0
              ? 'Đã lưu $savedCount nguyên liệu vào Tủ lạnh!'
              : 'Không lưu được nguyên liệu vào Tủ lạnh.',
        ),
      ),
    );
  }

  void _openRecipeDetail(
    BuildContext context, {
    required String recipeId,
    List<String> matched = const <String>[],
    List<String> missing = const <String>[],
  }) {
    if (recipeId.trim().isEmpty) {
      return;
    }

    context.push(
      AppRoutes.detailRecipeLocation(
        recipeId: recipeId,
        matched: matched,
        missing: missing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: <Widget>[
          _ScanHero(
            imageBytes: _capturedImageBytes,
            isScanning: _isScanning,
            onScanNow: _scanWithSystemCamera,
            onPickFromGallery: _scanFromGallery,
          ),
          if (_detected.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            _ActionToolbar(
              canSuggest: !_isScanning && !_isSuggesting,
              isLoading: _isSuggesting,
              isSavingPantry: _isSavingToPantry,
              onSuggest: _refreshRecipeSuggestion,
              onSaveToPantry: _saveDetectedToPantry,
              ingredientCount: _detected.length,
            ),
          ],
          const SizedBox(height: 14),
          if (_scanError != null) ...<Widget>[
            _InlineErrorCard(message: _scanError!),
            const SizedBox(height: 14),
          ],
          _ResultHeader(
            count: _detected.length,
            isScanning: _isScanning,
            onAddTap: _showAddIngredientModal,
          ),
          const SizedBox(height: 10),
          if (_isScanning)
            const _ScanResultSkeleton()
          else if (_detected.isEmpty)
            _EmptyResultCard(onAddTap: _showAddIngredientModal)
          else
            _buildIngredient2ColumnGrid(),
          if (_suggestError != null) ...<Widget>[
            const SizedBox(height: 14),
            _InlineErrorCard(message: _suggestError!),
          ],
          if (_isSuggesting) ...<Widget>[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: <Widget>[
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Đang gợi ý món phù hợp...',
                      style: GoogleFonts.inter(
                        color: const Color(0xFF475569),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          // Hiển thị gợi ý công thức nếu có
          if (_recipeSuggestion != null && !_isSuggesting) ...<Widget>[
            const SizedBox(height: 20),
            _RecipeSuggestionCard(
              suggestion: _recipeSuggestion!,
              onOpenDetail: _openRecipeDetail,
            ),
          ] else if (_detected.isNotEmpty &&
              !_isScanning &&
              !_isSuggesting &&
              _suggestError == null) ...<Widget>[
            // Hiển thị thông báo đang tìm công thức hoặc không có gợi ý
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFCD34D)),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.info_outline,
                    color: Color(0xFFD97706),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Chưa có gợi ý. Nhấn "Gợi ý món" để tìm công thức phù hợp.',
                      style: GoogleFonts.inter(
                        color: const Color(0xFF92400E),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
    );
  }
}

class _ScanHero extends StatelessWidget {
  const _ScanHero({
    required this.imageBytes,
    required this.isScanning,
    required this.onScanNow,
    required this.onPickFromGallery,
  });

  final Uint8List? imageBytes;
  final bool isScanning;
  final VoidCallback onScanNow;
  final VoidCallback onPickFromGallery;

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
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: Color(0xFFF0FDF4),
                            ),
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
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Container(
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

class _ActionToolbar extends StatelessWidget {
  const _ActionToolbar({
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

class _InlineErrorCard extends StatelessWidget {
  const _InlineErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.error_outline, color: Color(0xFFB91C1C)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                color: const Color(0xFFB91C1C),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultHeader extends StatelessWidget {
  const _ResultHeader({
    required this.count,
    required this.isScanning,
    this.onAddTap,
  });

  final int count;
  final bool isScanning;
  final VoidCallback? onAddTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Row(
            children: <Widget>[
              Text(
                'Kết quả nhận diện ($count)',
                style: GoogleFonts.inter(
                  color: const Color(0xFF0F172A),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (count > 0) ...<Widget>[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$count NL',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF166534),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (count > 0 && onAddTap != null)
          TextButton.icon(
            onPressed: onAddTap,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              visualDensity: VisualDensity.compact,
            ),
            icon: const Icon(Icons.add, size: 16, color: Color(0xFF16A34A)),
            label: Text(
              'Thêm',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF16A34A),
              ),
            ),
          ),
        if (isScanning)
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF16A34A),
            ),
          ),
      ],
    );
  }
}

class _EmptyResultCard extends StatelessWidget {
  const _EmptyResultCard({required this.onAddTap});

  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.soup_kitchen_outlined,
                  color: Color(0xFF64748B),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Chưa có nguyên liệu nào',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Chụp ảnh hoặc thêm tay để tìm công thức nấu.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onAddTap,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 42),
                side: const BorderSide(color: Color(0xFF22C55E), width: 1.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                backgroundColor: const Color(0xFFF0FDF4),
              ),
              icon: const Icon(Icons.add, color: Color(0xFF16A34A), size: 18),
              label: Text(
                'Thêm nguyên liệu thủ công',
                style: GoogleFonts.inter(
                  color: const Color(0xFF16A34A),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IngredientGridCard extends StatelessWidget {
  const _IngredientGridCard({
    required this.item,
    required this.onDelete,
  });

  final ScanDetection item;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final bool isManual = item.isManual;

    final Color bgColor = isManual
        ? const Color(0xFFFFFBEB)
        : const Color(0xFFF0FDF4);
    final Color borderColor = isManual
        ? const Color(0xFFFCD34D)
        : const Color(0xFF86EFAC);
    final Color badgeBg = isManual
        ? const Color(0xFFFEF3C7)
        : const Color(0xFFDCFCE7);
    final Color badgeTextColor = isManual
        ? const Color(0xFFB45309)
        : const Color(0xFF166534);
    final String badgeText = isManual
        ? '✍️ Thủ công'
        : '🤖 ${(item.confidence * 100).toInt()}%';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: borderColor.withValues(alpha: 0.5),
              ),
            ),
            child: Center(
              child: Text(
                IngredientIconUtils.resolveIcon(
                  name: item.ingredientName ?? item.detectedName,
                  rawIcon: item.ingredientIcon,
                ),
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  item.ingredientName ?? item.detectedName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: const Color(0xFF0F172A),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    badgeText,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: badgeTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: onDelete,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: isManual
                    ? const Color(0xFFB45309).withValues(alpha: 0.7)
                    : const Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddIngredientGridTile extends StatelessWidget {
  const _AddIngredientGridTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF22C55E),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.add,
                  color: Color(0xFF16A34A),
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Thêm NL',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: const Color(0xFF16A34A),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanResultSkeleton extends StatefulWidget {
  const _ScanResultSkeleton();

  @override
  State<_ScanResultSkeleton> createState() => _ScanResultSkeletonState();
}

class _ScanResultSkeletonState extends State<_ScanResultSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
      lowerBound: 0.45,
      upperBound: 1,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        return Opacity(
          opacity: _controller.value,
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.35,
            ),
            itemCount: 4,
            itemBuilder: (BuildContext context, int index) => Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Widget hiển thị gợi ý công thức từ AI - Dạng Recipe Cards
class _RecipeSuggestionCard extends StatelessWidget {
  const _RecipeSuggestionCard({
    required this.suggestion,
    required this.onOpenDetail,
  });

  final RecipeSuggestion suggestion;
  final void Function(
    BuildContext context, {
    required String recipeId,
    List<String> matched,
    List<String> missing,
  }) onOpenDetail;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Header
        Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.restaurant_menu,
                color: Color(0xFF16A34A),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Gợi ý công thức',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF14532D),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Dựa trên ${suggestion.matchedIngredients.length} nguyên liệu bạn có',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF64748B),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Best Recipe Card (Featured)
        if (suggestion.bestRecipe != null && suggestion.bestRecipe!.isNotEmpty)
          _BestRecipeCard(
            suggestion: suggestion,
            onOpenDetail: onOpenDetail,
          )
        else if (!suggestion.hasRecipe &&
            ((suggestion.reason != null && suggestion.reason!.isNotEmpty) ||
             (suggestion.errorMessage != null && suggestion.errorMessage!.isNotEmpty)))
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.info_outline,
                  color: Color(0xFFD97706),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    suggestion.reason ??
                        suggestion.errorMessage ??
                        'Không tìm thấy công thức phù hợp với nguyên liệu hiện có.',
                    style: GoogleFonts.inter(
                      color: const Color(0xFF92400E),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Alternative Recipe Cards
        if (suggestion.alternativeRecipes.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          Text(
            'Các món khác có thể làm',
            style: GoogleFonts.inter(
              color: const Color(0xFF475569),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          ...suggestion.alternativeRecipes.map(
            (AlternativeRecipe alt) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AlternativeRecipeCard(
                recipe: alt,
                onOpenDetail: onOpenDetail,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Card hiển thị món phù hợp nhất (featured)
class _BestRecipeCard extends StatelessWidget {
  const _BestRecipeCard({
    required this.suggestion,
    required this.onOpenDetail,
  });

  final RecipeSuggestion suggestion;
  final void Function(
    BuildContext context, {
    required String recipeId,
    List<String> matched,
    List<String> missing,
  }) onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final String recipeImageUrl = RecipeImageUtils.resolveRecipeImageUrl(
      rawUrl: suggestion.imageUrl ?? '',
      recipeName: suggestion.bestRecipe ?? 'Mon an',
    );

    return GestureDetector(
      onTap: () {
        final String? recipeId = suggestion.recipeId;
        if (recipeId != null && recipeId.isNotEmpty) {
          onOpenDetail(
            context,
            recipeId: recipeId,
            matched: suggestion.matchedIngredients,
            missing: suggestion.missingIngredients,
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF22C55E), width: 2),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x1422C55E),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Image section
            Stack(
              children: <Widget>[
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(14),
                  ),
                  child: Image.network(
                      recipeImageUrl,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Image.asset(
                        AppAssets.feastBanner,
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        cacheWidth: 720,
                      ),
                    ),
                ),
                // Best match badge
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[Color(0xFF22C55E), Color(0xFF16A34A)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Phù hợp nhất',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Ingredient match indicator
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${suggestion.matchedIngredients.length}/${suggestion.matchedIngredients.length + suggestion.missingIngredients.length} nguyên liệu',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // Content section
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    suggestion.bestRecipe!,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF0F172A),
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  // Recipe info row
                  Row(
                    children: <Widget>[
                      if (suggestion.cookTimeMinutes != null) ...<Widget>[
                        const Icon(
                          Icons.schedule,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${suggestion.cookTimeMinutes} phút',
                          style: GoogleFonts.inter(
                            color: const Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (suggestion.difficulty != null) ...<Widget>[
                        const Icon(
                          Icons.signal_cellular_alt,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          RecipeFormatUtils.formatDifficulty(
                            suggestion.difficulty!,
                          ),
                          style: GoogleFonts.inter(
                            color: const Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (suggestion.servings != null) ...<Widget>[
                        const Icon(
                          Icons.people_outline,
                          size: 16,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${suggestion.servings} người',
                          style: GoogleFonts.inter(
                            color: const Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (suggestion.reason != null &&
                      suggestion.reason!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Icon(
                            Icons.lightbulb_outline,
                            size: 16,
                            color: Color(0xFF16A34A),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              suggestion.reason!,
                              style: GoogleFonts.inter(
                                color: const Color(0xFF166534),
                                fontSize: 12,
                                height: 1.4,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (suggestion.missingIngredients.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.shopping_cart_outlined,
                          size: 14,
                          color: Color(0xFFEA580C),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Cần mua: ${suggestion.missingIngredients.take(3).join(", ")}${suggestion.missingIngredients.length > 3 ? "..." : ""}',
                            style: GoogleFonts.inter(
                              color: const Color(0xFFEA580C),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  // View detail button
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        final String primaryRecipeId =
                            (suggestion.recipeId ?? '').trim();
                        if (primaryRecipeId.isNotEmpty) {
                          onOpenDetail(
                            context,
                            recipeId: primaryRecipeId,
                            matched: suggestion.matchedIngredients,
                            missing: suggestion.missingIngredients,
                          );
                          return;
                        }

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Chưa có id công thức chi tiết. Vui lòng thử gợi ý lại.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: Text(
                        'Xem công thức',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF22C55E),
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card hiển thị công thức thay thế
class _AlternativeRecipeCard extends StatelessWidget {
  const _AlternativeRecipeCard({
    required this.recipe,
    required this.onOpenDetail,
  });

  final AlternativeRecipe recipe;
  final void Function(
    BuildContext context, {
    required String recipeId,
    List<String> matched,
    List<String> missing,
  }) onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final int total = recipe.matchedCount + recipe.missingCount;
    final double matchPercent = total > 0 ? recipe.matchedCount / total : 0;
    final String recipeImageUrl = RecipeImageUtils.resolveRecipeImageUrl(
      rawUrl: recipe.imageUrl ?? '',
      recipeName: recipe.name,
    );

    return GestureDetector(
      onTap: () {
        if (recipe.id.isNotEmpty) {
          onOpenDetail(
            context,
            recipeId: recipe.id,
            matched: recipe.matchedIngredients,
            missing: recipe.missingIngredients,
          );
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            // Image
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(13),
              ),
              child: Image.network(
                      recipeImageUrl,
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Image.asset(
                        AppAssets.feastBanner,
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        cacheWidth: 260,
                      ),
                    ),
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      recipe.name,
                      style: GoogleFonts.inter(
                        color: const Color(0xFF0F172A),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    // Info row
                    Row(
                      children: <Widget>[
                        if (recipe.cookTimeMinutes != null) ...<Widget>[
                          const Icon(
                            Icons.schedule,
                            size: 14,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${recipe.cookTimeMinutes}\'',
                            style: GoogleFonts.inter(
                              color: const Color(0xFF64748B),
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (recipe.difficulty != null) ...<Widget>[
                          const Icon(
                            Icons.signal_cellular_alt,
                            size: 14,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            RecipeFormatUtils.formatDifficulty(
                              recipe.difficulty!,
                            ),
                            style: GoogleFonts.inter(
                              color: const Color(0xFF64748B),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Match progress bar
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: matchPercent,
                              backgroundColor: const Color(0xFFE2E8F0),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                matchPercent >= 0.7
                                    ? const Color(0xFF22C55E)
                                    : matchPercent >= 0.5
                                    ? const Color(0xFFFBBF24)
                                    : const Color(0xFFFB923C),
                              ),
                              minHeight: 6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${recipe.matchedCount}/$total',
                          style: GoogleFonts.inter(
                            color: const Color(0xFF22C55E),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Arrow
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      ),
    );
  }
}
