import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:fe/app/router/app_router.dart';
import 'package:fe/core/config/api_config.dart';
import 'package:fe/core/theme/app_theme.dart';
import 'package:fe/core/utils/ingredient_icon_utils.dart';
import 'package:fe/core/utils/ingredient_synonym_utils.dart';
import 'package:fe/features/ingredient/ingredient.dart';
import 'package:fe/features/pantry/pantry.dart';
import 'package:fe/features/recipe/recipe.dart';
import 'package:fe/features/scan/data/models/scan_result.dart';
import 'package:fe/features/scan/data/services/scan_api_service.dart';
import 'package:fe/features/scan/data/services/scan_local_storage_service.dart';
import 'package:fe/features/scan/presentation/screens/in_app_camera_screen.dart';
import 'package:fe/features/scan/presentation/widgets/scan_hero_card.dart';
import 'package:fe/features/scan/presentation/widgets/scan_ingredient_widgets.dart';
import 'package:fe/features/scan/presentation/widgets/scan_recipe_suggestion_section.dart';

/// Màn hình Quét nguyên liệu: mở `InAppCameraScreen` hoặc thư viện, gửi ảnh lên Backend/AI Service,
/// hiển thị khung nhận diện, cho phép chỉnh tay, lưu vào Tủ bếp và xem gợi ý món ăn.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanFrame {
  const _ScanFrame({
    required this.imageBytes,
    required this.detections,
    this.modelName,
    this.inferenceTimeMs,
    this.imageWidth,
    this.imageHeight,
  });

  final Uint8List imageBytes;
  final List<ScanDetection> detections;
  final String? modelName;
  final double? inferenceTimeMs;
  final int? imageWidth;
  final int? imageHeight;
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
  List<_ScanFrame> _frames = <_ScanFrame>[];
  int _activeFrameIndex = 0;
  RecipeSuggestion? _recipeSuggestion;
  String? _lastScanModel;
  double? _lastInferenceMs;
  int? _lastImageWidth;
  int? _lastImageHeight;
  bool _showBoundingBoxes = true;

  @override
  void initState() {
    super.initState();
    _recoverLostCameraData();
  }

  /// Khôi phục ảnh nếu Android tạm thu hồi Activity khi mở ứng dụng Camera ngoài.
  Future<void> _recoverLostCameraData() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final LostDataResponse response = await _imagePicker.retrieveLostData();
      if (response.isEmpty || !mounted) return;
      final XFile? file = response.file;
      if (file != null) {
        final Uint8List imageBytes = await file.readAsBytes();
        await _submitScan(imageBytes: imageBytes, fileName: file.name);
      } else if (response.exception != null) {
        setState(() {
          _scanError =
              'Không thể khôi phục ảnh từ camera: ${response.exception!.message ?? response.exception!.code}';
        });
      }
    } catch (e) {
      debugPrint('[ScanScreen] retrieveLostData failed: $e');
    }
  }

  Future<void> _scanWithSystemCamera({bool append = false}) async {
    if (_isScanning) return;

    try {
      XFile? image;
      final bool useInAppCamera =
          !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      if (useInAppCamera) {
        image = await Navigator.of(context, rootNavigator: true).push<XFile>(
          MaterialPageRoute<XFile>(
            builder: (_) => const InAppCameraScreen(),
          ),
        );
      } else {
        image = await _imagePicker.pickImage(
          source: ImageSource.camera,
          preferredCameraDevice: CameraDevice.rear,
          imageQuality: 85,
          maxWidth: 1280,
          maxHeight: 1280,
        );
      }

      if (image == null) return;

      final Uint8List imageBytes = await image.readAsBytes();
      await _submitScan(
        imageBytes: imageBytes,
        fileName: image.name,
        append: append,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanError = 'Không thể mở camera: $e';
      });
    }
  }

  Future<void> _scanFromGallery({bool append = false}) async {
    if (_isScanning) return;

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1920,
      );

      if (image == null) return;

      final Uint8List imageBytes = await image.readAsBytes();
      await _submitScan(
        imageBytes: imageBytes,
        fileName: image.name,
        append: append,
      );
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
    bool append = false,
  }) async {
    if (!mounted) return;

    setState(() {
      _isScanning = true;
      _scanError = null;
      _capturedImageBytes = imageBytes;
      if (!append) {
        _frames = <_ScanFrame>[];
        _activeFrameIndex = 0;
        _recipeSuggestion = null;
        _lastScanModel = null;
        _lastInferenceMs = null;
        _lastImageWidth = null;
        _lastImageHeight = null;
      }
    });

    try {
      final ScanResult result = await ScanApiService.scanImageBytes(
        userId: _demoUserId,
        imageBytes: imageBytes,
        fileName: fileName,
      );

      await ScanLocalStorageService.saveScanResult(result);

      if (!mounted) return;
      final _ScanFrame newFrame = _ScanFrame(
        imageBytes: imageBytes,
        detections: result.items,
        modelName: result.modelName,
        inferenceTimeMs: result.inferenceTimeMs,
        imageWidth: result.imageWidth,
        imageHeight: result.imageHeight,
      );
      final List<_ScanFrame> updatedFrames = append
          ? <_ScanFrame>[..._frames, newFrame]
          : <_ScanFrame>[newFrame];
      final List<ScanDetection> merged = append
          ? mergeScanDetections(_detected, result.items)
          : result.items;

      setState(() {
        _frames = updatedFrames;
        _activeFrameIndex = updatedFrames.length - 1;
        _detected = merged;
        if (!append) {
          _recipeSuggestion = result.recipeSuggestion;
        }
        _lastScanModel = result.modelName;
        _lastInferenceMs = result.inferenceTimeMs;
        _lastImageWidth = result.imageWidth;
        _lastImageHeight = result.imageHeight;
        _isScanning = false;
      });

      if (append && merged.isNotEmpty) {
        await _refreshRecipeSuggestion();
      }
    } catch (e) {
      debugPrint('[ScanScreen] Error: $e');
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _scanError = e.toString();
      });
    }
  }

  void _selectFrame(int index) {
    if (index < 0 || index >= _frames.length) return;
    final _ScanFrame frame = _frames[index];
    setState(() {
      _activeFrameIndex = index;
      _capturedImageBytes = frame.imageBytes;
      _lastScanModel = frame.modelName;
      _lastInferenceMs = frame.inferenceTimeMs;
      _lastImageWidth = frame.imageWidth;
      _lastImageHeight = frame.imageHeight;
    });
  }

  void _resetScanSession() {
    setState(() {
      _frames = <_ScanFrame>[];
      _activeFrameIndex = 0;
      _capturedImageBytes = null;
      _detected = <ScanDetection>[];
      _recipeSuggestion = null;
      _scanError = null;
      _suggestError = null;
      _lastScanModel = null;
      _lastInferenceMs = null;
      _lastImageWidth = null;
      _lastImageHeight = null;
    });
  }

  Future<void> _addMissingToShoppingList(
    List<String> missingIngredients,
    String recipeName,
  ) async {
    if (missingIngredients.isEmpty) return;
    final int now = DateTime.now().microsecondsSinceEpoch;
    final int added = await ShoppingListStorageService.addItems(
      missingIngredients.asMap().entries.map((entry) {
        return ShoppingListItem(
          id: '${entry.value.toLowerCase()}_${now + entry.key}',
          name: entry.value,
          recipeName: recipeName,
          createdAt: DateTime.now(),
        );
      }).toList(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added > 0
              ? 'Đã thêm $added nguyên liệu thiếu vào danh sách đi chợ.'
              : 'Các nguyên liệu thiếu đã có trong danh sách đi chợ.',
        ),
      ),
    );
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

  bool _isIngredientAlreadyAdded(IngredientItem ingredient) {
    final String lowerName = ingredient.name.trim().toLowerCase();
    return _detected.any((ScanDetection item) {
      if (ingredient.id.isNotEmpty && item.ingredientId == ingredient.id) {
        return true;
      }
      final String existing = (item.ingredientName ?? item.detectedName)
          .trim()
          .toLowerCase();
      return existing == lowerName;
    });
  }

  void _addCatalogIngredient(IngredientItem ingredient) {
    if (_isIngredientAlreadyAdded(ingredient)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Nguyên liệu "${ingredient.name}" đã có trong danh sách.'),
        ),
      );
      return;
    }

    final String finalIcon = IngredientIconUtils.resolveIcon(
      name: ingredient.name,
      rawIcon: ingredient.icon,
    );

    final ScanDetection manualDetection = ScanDetection(
      detectedName: ingredient.name,
      confidence: 1.0,
      matched: true,
      ingredientId: ingredient.id,
      ingredientName: ingredient.name,
      ingredientIcon: finalIcon,
      ingredientImageUrl: ingredient.imageUrl,
      ingredientCategoryName: ingredient.categoryName,
      isManual: true,
    );

    if (!mounted) return;
    setState(() {
      _detected = <ScanDetection>[..._detected, manualDetection];
    });

    _refreshRecipeSuggestion();
  }

  Future<void> _showAddIngredientModal() async {
    final IngredientItem? picked = await showModalBottomSheet<IngredientItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddIngredientModalSheet(
        isAlreadyAdded: _isIngredientAlreadyAdded,
      ),
    );
    if (picked != null && mounted) {
      _addCatalogIngredient(picked);
    }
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
          content: Text('Chưa có nguyên liệu phù hợp để lưu vào tủ bếp.'),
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
          notify: false,
        );
        savedCount++;
      } catch (_) {
        // Continue saving remaining detected items.
      }
    }

    if (savedCount > 0) {
      PantryApiService.notifyChanged();
    }

    if (!mounted) return;
    setState(() {
      _isSavingToPantry = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          savedCount > 0
              ? 'Đã lưu $savedCount nguyên liệu vào Tủ bếp!'
              : 'Không lưu được nguyên liệu vào Tủ bếp.',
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
          detections: _frames.isNotEmpty
              ? _frames[_activeFrameIndex].detections
              : _detected,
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
          onScanNow: () => _scanWithSystemCamera(append: false),
          onPickFromGallery: () => _scanFromGallery(append: false),
        ),
        if (_frames.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          SizedBox(
            height: 62,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                ...List<Widget>.generate(_frames.length, (int idx) {
                  final bool selected = idx == _activeFrameIndex;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _selectFrame(idx),
                      child: Container(
                        width: 62,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.brandStart
                                : AppColors.border,
                            width: selected ? 2.2 : 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Stack(
                            fit: StackFit.expand,
                            children: <Widget>[
                              Image.memory(
                                _frames[idx].imageBytes,
                                fit: BoxFit.cover,
                              ),
                              Positioned(
                                bottom: 2,
                                right: 2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${idx + 1}',
                                    style: AppTextStyles.mono(
                                      color: Colors.white,
                                      fontSize: 9.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: OutlinedButton.icon(
                    onPressed: _isScanning
                        ? null
                        : () => _scanWithSystemCamera(append: true),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.add_a_photo_outlined, size: 17),
                    label: const Text('Chụp thêm'),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: OutlinedButton.icon(
                    onPressed: _isScanning
                        ? null
                        : () => _scanFromGallery(append: true),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.add_photo_alternate_outlined, size: 17),
                    label: const Text('Thêm ảnh'),
                  ),
                ),
                TextButton(
                  onPressed: _isScanning ? null : _resetScanSession,
                  child: const Text('Quét mới'),
                ),
              ],
            ),
          ),
        ],
        if (_detected.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          ScanActionToolbar(
            canSuggest: !_isScanning && !_isSuggesting,
            isLoading: _isSuggesting,
            isSavingPantry: _isSavingToPantry,
            onSuggest: _refreshRecipeSuggestion,
            onSaveToPantry: _saveDetectedToPantry,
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
            decoration: AppDecorations.card(radius: 16),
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
                    style: AppTextStyles.body(
                      color: AppColors.inkSecondary,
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
            onAddMissingToShoppingList: _addMissingToShoppingList,
          ),
        ] else if (_detected.isNotEmpty &&
            !_isScanning &&
            !_isSuggesting &&
            _suggestError == null) ...<Widget>[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.warningSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.warningBorder),
            ),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.info_outline,
                  color: AppColors.warning,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Chưa có gợi ý. Nhấn "Tìm món" để tìm công thức phù hợp.',
                    style: AppTextStyles.body(
                      color: AppColors.ink,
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

/// Bottom sheet chọn nguyên liệu từ danh mục chuẩn (tách riêng StatefulWidget để
/// `TextEditingController` chỉ bị `dispose()` sau khi animation đóng sheet kết thúc).
class _AddIngredientModalSheet extends StatefulWidget {
  const _AddIngredientModalSheet({required this.isAlreadyAdded});

  final bool Function(IngredientItem item) isAlreadyAdded;

  @override
  State<_AddIngredientModalSheet> createState() =>
      _AddIngredientModalSheetState();
}

class _AddIngredientModalSheetState extends State<_AddIngredientModalSheet> {
  final TextEditingController _controller = TextEditingController();

  List<IngredientItem> _catalog = <IngredientItem>[];
  bool _isLoadingCatalog = true;
  String? _loadError;
  String? _localError;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadCatalog() async {
    try {
      final List<IngredientItem> items =
          await IngredientApiService.getAllIngredients();
      if (!mounted) return;
      setState(() {
        _catalog = items;
        _isLoadingCatalog = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingCatalog = false;
        _loadError = 'Không tải được danh mục nguyên liệu: $e';
      });
    }
  }

  void _selectIngredient(IngredientItem item) {
    if (widget.isAlreadyAdded(item)) {
      setState(() {
        _localError = 'Nguyên liệu "${item.name}" đã có trong danh sách.';
      });
      return;
    }
    Navigator.of(context).pop<IngredientItem>(item);
  }

  void _handleSubmit(List<IngredientItem> filtered, String query) {
    if (query.isEmpty) return;
    if (filtered.isEmpty) {
      setState(() {
        _localError = 'Chưa có trong kho nguyên liệu Bếp Quê';
      });
      return;
    }
    final String qNorm = IngredientSynonymUtils.removeDiacritics(query);
    IngredientItem? exact;
    for (final IngredientItem item in filtered) {
      final Set<String> terms = <String>{
        IngredientSynonymUtils.removeDiacritics(item.name),
        ...IngredientSynonymUtils.regionalDisplayAliases(item.name)
            .map(IngredientSynonymUtils.removeDiacritics),
        ...item.aliases.map(IngredientSynonymUtils.removeDiacritics),
      };
      if (terms.contains(qNorm)) {
        exact = item;
        break;
      }
    }
    if (exact != null) {
      _selectIngredient(exact);
    } else if (filtered.length == 1) {
      _selectIngredient(filtered.first);
    } else {
      setState(() {
        _localError = 'Vui lòng chạm chọn một nguyên liệu trong danh sách.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String query = _controller.text.trim();
    final List<IngredientItem> filtered = query.isEmpty
        ? const <IngredientItem>[]
        : IngredientSynonymUtils.filterIngredients(_catalog, query);
    final List<IngredientItem> quickItems = _catalog.take(10).toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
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
                color: AppColors.border,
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
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.add_circle_outline,
                  color: AppColors.primary,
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
                      style: AppTextStyles.heading(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'Tìm và chọn từ danh mục chuẩn (hỗ trợ tên 3 miền)',
                      style: AppTextStyles.caption(
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: AppColors.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() => _localError = null),
            onSubmitted: (_) => _handleSubmit(filtered, query),
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _controller.clear();
                        setState(() => _localError = null);
                      },
                      icon: const Icon(
                        Icons.clear_rounded,
                        color: AppColors.inkMuted,
                        size: 18,
                      ),
                    ),
              hintText: 'Tìm nguyên liệu (vd: khổ qua, thịt heo, đậu hũ...)',
              hintStyle: AppTextStyles.body(
                color: AppColors.inkMuted,
                fontSize: 13.5,
              ),
              filled: true,
              fillColor: AppColors.canvas,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          if (_localError != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _localError!,
              style: AppTextStyles.caption(
                fontSize: 12,
                color: AppColors.danger,
              ),
            ),
          ],
          const SizedBox(height: 14),
          if (_isLoadingCatalog)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ),
            )
          else if (_loadError != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.dangerBorder),
              ),
              child: Text(
                _loadError!,
                style: AppTextStyles.caption(
                  fontSize: 12.5,
                  color: AppColors.danger,
                ),
              ),
            )
          else if (query.isEmpty) ...<Widget>[
            Text(
              'Gợi ý nhanh:',
              style: AppTextStyles.caption(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: quickItems.map((IngredientItem item) {
                    final bool added = widget.isAlreadyAdded(item);
                    final List<String> regional =
                        IngredientSynonymUtils.regionalDisplayAliases(item.name);
                    final String chipLabel = regional.isNotEmpty
                        ? '${item.name} (${regional.first})'
                        : item.name;
                    return InkWell(
                      onTap: added ? null : () => _selectIngredient(item),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: added
                              ? AppColors.primarySoft
                              : AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: added
                                ? AppColors.primaryBorder
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          added
                              ? '${item.icon} $chipLabel • Đã có'
                              : '${item.icon} $chipLabel',
                          style: AppTextStyles.caption(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: added ? AppColors.primary : AppColors.ink,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ] else if (filtered.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: <Widget>[
                  const Icon(
                    Icons.search_off_rounded,
                    color: AppColors.inkMuted,
                    size: 28,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Chưa có trong kho nguyên liệu Bếp Quê',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.label(
                      fontSize: 13.5,
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hãy thử nhập tên gọi khác (vd: khổ qua, thịt heo, đậu hũ...).',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption(
                      fontSize: 12,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, int index) {
                    final IngredientItem item = filtered[index];
                    final bool added = widget.isAlreadyAdded(item);
                    final List<String> regional =
                        IngredientSynonymUtils.regionalDisplayAliases(item.name);
                    final String emoji = IngredientIconUtils.resolveIcon(
                      name: item.name,
                      rawIcon: item.icon,
                    );

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: added ? null : () => _selectIngredient(item),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: added
                              ? AppColors.primarySoft
                              : AppColors.canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: added
                                ? AppColors.primaryBorder
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          children: <Widget>[
                            Text(emoji, style: const TextStyle(fontSize: 20)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  children: <InlineSpan>[
                                    TextSpan(
                                      text: item.name,
                                      style: AppTextStyles.label(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                    if (regional.isNotEmpty)
                                      TextSpan(
                                        text: ' (${regional.join(' · ')})',
                                        style: AppTextStyles.caption(
                                          fontSize: 12,
                                          color: AppColors.inkSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              added ? 'Đã có' : '+ Chọn',
                              style: AppTextStyles.caption(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: added
                                    ? AppColors.primary
                                    : AppColors.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
