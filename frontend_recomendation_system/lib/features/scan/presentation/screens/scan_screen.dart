import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/utils/ingredient_icon_utils.dart';
import 'package:fe/features/ingredient/ingredient.dart';
import 'package:fe/features/pantry/pantry.dart';
import 'package:fe/features/recipe/recipe.dart';
import 'package:fe/features/scan/data/models/scan_result.dart';
import 'package:fe/features/scan/data/services/scan_api_service.dart';
import 'package:fe/features/scan/data/services/scan_local_storage_service.dart';
import 'package:fe/features/scan/presentation/widgets/scan_hero_card.dart';
import 'package:fe/features/scan/presentation/widgets/scan_ingredient_widgets.dart';
import 'package:fe/features/scan/presentation/widgets/scan_recipe_suggestion_section.dart';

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
  String? _lastScanModel;
  double? _lastInferenceMs;
  int? _lastImageWidth;
  int? _lastImageHeight;
  bool _showBoundingBoxes = true;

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
      _lastScanModel = null;
      _lastInferenceMs = null;
      _lastImageWidth = null;
      _lastImageHeight = null;
    });

    try {
      final ScanResult result = await ScanApiService.scanImageBytes(
        userId: _demoUserId,
        imageBytes: imageBytes,
        fileName: fileName,
      );

      debugPrint('[ScanScreen] Scan result received:');
      debugPrint('[ScanScreen] - scanId: ${result.scanId}');
      debugPrint('[ScanScreen] - items count: ${result.items.length}');
      debugPrint(
        '[ScanScreen] - model: ${result.modelName}, inferenceMs: ${result.inferenceTimeMs}',
      );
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
        _lastScanModel = result.modelName;
        _lastInferenceMs = result.inferenceTimeMs;
        _lastImageWidth = result.imageWidth;
        _lastImageHeight = result.imageHeight;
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
      final RecipeSuggestion suggestion =
          await RecipeSuggestionApiService.suggestRecipes(ingredients: names);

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
          await IngredientApiService.searchIngredients(
            keyword: clean,
            limit: 10,
          );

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
        _detected = <ScanDetection>[..._detected, manualDetection];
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

    const List<String> quickSuggestions = <String>[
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
              } else if (Navigator.canPop(bottomSheetContext)) {
                Navigator.pop(bottomSheetContext);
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
          return ScanAddIngredientTile(onTap: _showAddIngredientModal);
        }

        final ScanDetection item = _detected[index];
        return ScanIngredientCard(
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
        ScanHeroCard(
          imageBytes: _capturedImageBytes,
          isScanning: _isScanning,
          detections: _detected,
          imageWidth: _lastImageWidth,
          imageHeight: _lastImageHeight,
          modelName: _lastScanModel,
          inferenceTimeMs: _lastInferenceMs,
          showBoundingBoxes: _showBoundingBoxes,
          onToggleBoundingBoxes: () {
            setState(() {
              _showBoundingBoxes = !_showBoundingBoxes;
            });
          },
          onScanNow: _scanWithSystemCamera,
          onPickFromGallery: _scanFromGallery,
        ),
        if (_detected.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          ScanActionToolbar(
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
          ScanInlineErrorCard(message: _scanError!),
          const SizedBox(height: 14),
        ],
        ScanResultHeader(
          count: _detected.length,
          isScanning: _isScanning,
          onAddTap: _showAddIngredientModal,
        ),
        const SizedBox(height: 10),
        if (_isScanning)
          const ScanResultSkeleton()
        else if (_detected.isEmpty)
          ScanEmptyResultCard(onAddTap: _showAddIngredientModal)
        else
          _buildIngredient2ColumnGrid(),
        if (_suggestError != null) ...<Widget>[
          const SizedBox(height: 14),
          ScanInlineErrorCard(message: _suggestError!),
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
        if (_recipeSuggestion != null && !_isSuggesting) ...<Widget>[
          const SizedBox(height: 20),
          ScanRecipeSuggestionSection(
            suggestion: _recipeSuggestion!,
            onOpenDetail: _openRecipeDetail,
          ),
        ] else if (_detected.isNotEmpty &&
            !_isScanning &&
            !_isSuggesting &&
            _suggestError == null) ...<Widget>[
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
