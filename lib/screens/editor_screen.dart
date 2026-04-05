import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:screenshot/screenshot.dart';

import '../models/canvas_image_element.dart';
import '../models/canvas_layer_ref.dart';
import '../models/canvas_sticker_element.dart';
import '../models/canvas_text_art_element.dart';
import '../models/canvas_text_element.dart';
import '../models/poster_canvas_background.dart';
import '../services/export_service.dart';
import '../services/template_loader.dart';
import '../services/undo_redo_service.dart';
import '../widgets/background_selector.dart';
import '../widgets/canvas_editor.dart';
import '../widgets/editable_text_art_item.dart';
import '../widgets/layer_manager_sheet.dart';

/// Main poster editor: canvas area, top actions, and bottom tool strip.
class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  static const String _assetStickerPrefix = 'assets/stickers/';
  static const Set<String> _imageExtensions = {
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
    '.gif',
  };

  static const List<_ToolbarItem> _toolbarItems = [
    _ToolbarItem(icon: Icons.text_fields_rounded, label: 'Text'),
    _ToolbarItem(icon: Icons.emoji_emotions_outlined, label: 'Sticker'),
    _ToolbarItem(icon: Icons.auto_awesome_rounded, label: 'Text Art'),
    _ToolbarItem(icon: Icons.image_outlined, label: 'Picture'),
    _ToolbarItem(icon: Icons.wallpaper_rounded, label: 'Background'),
  ];

  final UndoRedoService _history = UndoRedoService();
  final ScreenshotController _screenshotController = ScreenshotController();

  /// While `true`, selection chrome is hidden and export is in progress.
  bool _isExportingPoster = false;

  /// Text layers on the poster canvas (positions in canvas coordinates).
  List<CanvasTextElement> _canvasElements = [];
  List<CanvasStickerElement> _stickerElements = [];
  List<CanvasImageElement> _imageElements = [];
  List<CanvasTextArtElement> _textArtElements = [];
  String? _selectedStickerId;
  String? _selectedImageId;
  String? _selectedTextArtId;
  String? _selectedTextId;
  List<CanvasLayerRef> _layerOrder = [];
  Future<List<_StickerLibraryItem>>? _assetStickerLibraryFuture;
  late final Future<List<PosterTemplateManifest>> _bundledTemplatesFuture;

  PosterCanvasBackground _posterBackground = const PosterCanvasBackground(
    mode: PosterCanvasBackgroundMode.template,
    templateId: 'studio',
  );

  @override
  void initState() {
    super.initState();
    _assetStickerLibraryFuture = _loadAssetStickerLibrary();
    _bundledTemplatesFuture = TemplateLoader.discoverTemplates(rootBundle);
  }

  PosterCanvasBackground _copyPosterBackground(PosterCanvasBackground bg) {
    final ib = bg.imageBytes;
    return PosterCanvasBackground(
      mode: bg.mode,
      solidColor: bg.solidColor,
      imageBytes: ib != null ? Uint8List.fromList(ib) : null,
      templateId: bg.templateId,
      bundledTemplateLabel: bg.bundledTemplateLabel,
    );
  }

  void _onBack() {
    Navigator.of(context).maybePop();
  }

  EditorDocumentState _captureDocumentState() {
    return EditorDocumentState(
      texts: List<CanvasTextElement>.from(_canvasElements),
      stickers: List<CanvasStickerElement>.from(_stickerElements),
      images: List<CanvasImageElement>.from(_imageElements),
      textArts: List<CanvasTextArtElement>.from(_textArtElements),
      layerOrder: List<CanvasLayerRef>.from(_layerOrder),
      posterBackground: _copyPosterBackground(_posterBackground),
    );
  }

  void _applyDocumentState(EditorDocumentState s) {
    setState(() {
      _canvasElements = List<CanvasTextElement>.from(s.texts);
      _stickerElements = List<CanvasStickerElement>.from(s.stickers);
      _imageElements = List<CanvasImageElement>.from(s.images);
      _textArtElements = List<CanvasTextArtElement>.from(s.textArts);
      _layerOrder = List<CanvasLayerRef>.from(s.layerOrder);
      _posterBackground = _copyPosterBackground(s.posterBackground);
      if (_selectedStickerId != null &&
          !_stickerElements.any((e) => e.id == _selectedStickerId)) {
        _selectedStickerId = null;
      }
      if (_selectedImageId != null &&
          !_imageElements.any((e) => e.id == _selectedImageId)) {
        _selectedImageId = null;
      }
      if (_selectedTextArtId != null &&
          !_textArtElements.any((e) => e.id == _selectedTextArtId)) {
        _selectedTextArtId = null;
      }
      if (_selectedTextId != null &&
          !_canvasElements.any((e) => e.id == _selectedTextId)) {
        _selectedTextId = null;
      }
    });
  }

  void _recordUndoPoint() {
    _history.recordBeforeChange(_captureDocumentState());
  }

  void _onUndo() {
    final restored = _history.undo(_captureDocumentState());
    if (restored == null) return;
    _applyDocumentState(restored);
  }

  void _onRedo() {
    final restored = _history.redo(_captureDocumentState());
    if (restored == null) return;
    _applyDocumentState(restored);
  }

  Future<void> _onSave() async {
    if (!PosterExportService.supportsGalleryExport) {
      _toast(
        kIsWeb
            ? 'Save to gallery works on the Android or iOS app.'
            : 'Save to gallery is available on Android and iOS.',
      );
      return;
    }
    if (_isExportingPoster) return;

    setState(() => _isExportingPoster = true);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    if (!mounted) return;
    try {
      await PosterExportService.exportPosterToGallery(
        context: context,
        controller: _screenshotController,
      );
      if (mounted) _toast('Poster saved to gallery');
    } catch (e) {
      if (mounted) _toast('Could not save: $e');
    } finally {
      if (mounted) setState(() => _isExportingPoster = false);
    }
  }

  void _onToolbarTap(_ToolbarItem item) {
    if (item.label == 'Text') {
      _addTextElement();
      return;
    }
    if (item.label == 'Sticker') {
      _openStickerPicker();
      return;
    }
    if (item.label == 'Picture') {
      _pickPictureFromGallery();
      return;
    }
    if (item.label == 'Background') {
      _openBackgroundSelector();
      return;
    }
    if (item.label == 'Text Art') {
      _openTextArtEditor();
      return;
    }
    _toast('${item.label} — coming soon');
  }

  Future<void> _openTextArtEditor() async {
    final el = await showTextArtEditorDialog(context);
    if (!mounted || el == null) return;
    _recordUndoPoint();
    setState(() {
      _textArtElements = [..._textArtElements, el];
      _selectedTextArtId = el.id;
      _selectedStickerId = null;
      _selectedImageId = null;
      _selectedTextId = null;
      _syncLayerOrder();
    });
  }

  bool _layerRefExists(CanvasLayerRef r) {
    switch (r.kind) {
      case CanvasLayerKind.text:
        return _canvasElements.any((e) => e.id == r.id);
      case CanvasLayerKind.sticker:
        return _stickerElements.any((e) => e.id == r.id);
      case CanvasLayerKind.image:
        return _imageElements.any((e) => e.id == r.id);
      case CanvasLayerKind.textArt:
        return _textArtElements.any((e) => e.id == r.id);
    }
  }

  /// Keeps [_layerOrder] aligned with element lists: preserves order, appends new ids.
  void _syncLayerOrder() {
    final next = <CanvasLayerRef>[];
    final seenKeys = <String>{};
    for (final r in _layerOrder) {
      if (_layerRefExists(r)) {
        next.add(r);
        seenKeys.add('${r.kind.name}:${r.id}');
      }
    }
    for (final t in _canvasElements) {
      final k = 'text:${t.id}';
      if (!seenKeys.contains(k)) {
        next.add(CanvasLayerRef.text(t.id));
        seenKeys.add(k);
      }
    }
    for (final s in _stickerElements) {
      final k = 'sticker:${s.id}';
      if (!seenKeys.contains(k)) {
        next.add(CanvasLayerRef.sticker(s.id));
        seenKeys.add(k);
      }
    }
    for (final i in _imageElements) {
      final k = 'image:${i.id}';
      if (!seenKeys.contains(k)) {
        next.add(CanvasLayerRef.image(i.id));
        seenKeys.add(k);
      }
    }
    for (final a in _textArtElements) {
      final k = 'textArt:${a.id}';
      if (!seenKeys.contains(k)) {
        next.add(CanvasLayerRef.textArt(a.id));
        seenKeys.add(k);
      }
    }
    _layerOrder = next;
  }

  void _bringLayerForward(CanvasLayerRef r) {
    final i = _layerOrder.indexWhere((x) => x == r);
    if (i < 0 || i >= _layerOrder.length - 1) return;
    _recordUndoPoint();
    setState(() {
      final list = List<CanvasLayerRef>.from(_layerOrder);
      final tmp = list[i];
      list[i] = list[i + 1];
      list[i + 1] = tmp;
      _layerOrder = list;
    });
  }

  void _sendLayerBackward(CanvasLayerRef r) {
    final i = _layerOrder.indexWhere((x) => x == r);
    if (i <= 0) return;
    _recordUndoPoint();
    setState(() {
      final list = List<CanvasLayerRef>.from(_layerOrder);
      final tmp = list[i];
      list[i] = list[i - 1];
      list[i - 1] = tmp;
      _layerOrder = list;
    });
  }

  void _deleteLayer(CanvasLayerRef r) {
    _recordUndoPoint();
    setState(() {
      switch (r.kind) {
        case CanvasLayerKind.text:
          _canvasElements =
              _canvasElements.where((e) => e.id != r.id).toList();
          if (_selectedTextId == r.id) _selectedTextId = null;
          break;
        case CanvasLayerKind.sticker:
          _stickerElements =
              _stickerElements.where((e) => e.id != r.id).toList();
          if (_selectedStickerId == r.id) _selectedStickerId = null;
          break;
        case CanvasLayerKind.image:
          _imageElements =
              _imageElements.where((e) => e.id != r.id).toList();
          if (_selectedImageId == r.id) _selectedImageId = null;
          break;
        case CanvasLayerKind.textArt:
          _textArtElements =
              _textArtElements.where((e) => e.id != r.id).toList();
          if (_selectedTextArtId == r.id) _selectedTextArtId = null;
          break;
      }
      _layerOrder = _layerOrder.where((x) => x != r).toList();
    });
  }

  void _openLayerManager() {
    setState(_syncLayerOrder);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return LayerManagerSheet(
          layerOrder: _layerOrder,
          textElements: _canvasElements,
          stickerElements: _stickerElements,
          imageElements: _imageElements,
          textArtElements: _textArtElements,
          onBringForward: _bringLayerForward,
          onSendBackward: _sendLayerBackward,
          onDeleteLayer: _deleteLayer,
        );
      },
    );
  }

  void _applyBundledTemplate(TemplateApplyResult result) {
    _recordUndoPoint();
    setState(() {
      _posterBackground = result.toPosterBackground();
      _canvasElements = List<CanvasTextElement>.from(result.textElements);
      _stickerElements =
          List<CanvasStickerElement>.from(result.stickerElements);
      _imageElements = [];
      _textArtElements = [];
      _layerOrder = List<CanvasLayerRef>.from(result.layerOrder);
      _selectedStickerId = null;
      _selectedImageId = null;
      _selectedTextArtId = null;
      _selectedTextId = null;
    });
  }

  void _openBackgroundSelector() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return BackgroundSelector(
          background: _posterBackground,
          onChanged: (next) {
            setState(() => _posterBackground = next);
          },
          bundledTemplatesFuture: _bundledTemplatesFuture,
          onBundledTemplateApplied: _applyBundledTemplate,
        );
      },
    );
  }

  Future<void> _pickPictureFromGallery() async {
    try {
      final x = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
      );
      if (x == null || !mounted) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;

      final n = _imageElements.length;
      final id = 'image_${DateTime.now().microsecondsSinceEpoch}';
      final label =
          (x.name.isNotEmpty ? x.name : x.path.split(RegExp(r'[/\\]')).last)
              .trim();
      final displayLabel = label.isEmpty ? 'Picture' : label;

      _recordUndoPoint();
      setState(() {
        _imageElements = [
          ..._imageElements,
          CanvasImageElement(
            id: id,
            bytes: Uint8List.fromList(bytes),
            position: Offset(24 + (n % 4) * 20.0, 32 + (n % 5) * 24.0),
            label: displayLabel,
          ),
        ];
        _selectedImageId = id;
        _selectedStickerId = null;
        _selectedTextArtId = null;
        _selectedTextId = null;
        _syncLayerOrder();
      });
    } catch (e) {
      if (!mounted) return;
      _toast('Could not open gallery: $e');
    }
  }

  void _addTextElement({Offset? at, bool clearLayerSelections = false}) {
    _recordUndoPoint();
    setState(() {
      if (clearLayerSelections) {
        _selectedStickerId = null;
        _selectedImageId = null;
        _selectedTextArtId = null;
        _selectedTextId = null;
      }
      final n = _canvasElements.length;
      final position = at ??
          Offset(20 + (n % 6) * 14.0, 24 + (n % 4) * 22.0);
      final id = 'text_${DateTime.now().microsecondsSinceEpoch}';
      _canvasElements = [
        ..._canvasElements,
        CanvasTextElement(
          id: id,
          text: 'Text',
          position: position,
        ),
      ];
      if (!clearLayerSelections) {
        _selectedTextId = id;
        _selectedStickerId = null;
        _selectedImageId = null;
        _selectedTextArtId = null;
      }
      _syncLayerOrder();
    });
  }

  void _onCanvasBackgroundTap(Offset local) {
    _addTextElement(at: local, clearLayerSelections: true);
  }

  void _onCanvasElementMoved(String id, Offset position) {
    setState(() {
      _canvasElements = _canvasElements
          .map((e) => e.id == id ? e.copyWith(position: position) : e)
          .toList();
    });
  }

  void _onCanvasElementUpdated(CanvasTextElement updated) {
    setState(() {
      _canvasElements = _canvasElements
          .map((e) => e.id == updated.id ? updated : e)
          .toList();
      _selectedTextId = updated.id;
      _selectedStickerId = null;
      _selectedImageId = null;
      _selectedTextArtId = null;
    });
  }

  void _onTextSelected(String id) {
    setState(() {
      _selectedTextId = id.isEmpty ? null : id;
      if (id.isNotEmpty) {
        _selectedStickerId = null;
        _selectedImageId = null;
        _selectedTextArtId = null;
      }
    });
  }

  void _onStickerUpdated(CanvasStickerElement updated) {
    setState(() {
      _stickerElements = _stickerElements
          .map((e) => e.id == updated.id ? updated : e)
          .toList();
      _selectedStickerId = updated.id;
      _selectedImageId = null;
      _selectedTextArtId = null;
      _selectedTextId = null;
    });
  }

  void _onStickerSelected(String id) {
    setState(() {
      _selectedStickerId = id.isEmpty ? null : id;
      if (id.isNotEmpty) {
        _selectedImageId = null;
        _selectedTextArtId = null;
        _selectedTextId = null;
      }
    });
  }

  void _onImageUpdated(CanvasImageElement updated) {
    setState(() {
      _imageElements = _imageElements
          .map((e) => e.id == updated.id ? updated : e)
          .toList();
      _selectedImageId = updated.id;
      _selectedTextArtId = null;
      _selectedTextId = null;
    });
  }

  void _onImageSelected(String id) {
    setState(() {
      _selectedImageId = id.isEmpty ? null : id;
      if (id.isNotEmpty) {
        _selectedStickerId = null;
        _selectedTextArtId = null;
        _selectedTextId = null;
      }
    });
  }

  void _onTextArtUpdated(CanvasTextArtElement updated) {
    setState(() {
      _textArtElements = _textArtElements
          .map((e) => e.id == updated.id ? updated : e)
          .toList();
      _selectedTextArtId = updated.id;
      _selectedStickerId = null;
      _selectedImageId = null;
      _selectedTextId = null;
    });
  }

  void _onTextArtSelected(String id) {
    setState(() {
      _selectedTextArtId = id.isEmpty ? null : id;
      if (id.isNotEmpty) {
        _selectedStickerId = null;
        _selectedImageId = null;
        _selectedTextId = null;
      }
    });
  }

  void _duplicateTextArt(CanvasTextArtElement source) {
    _recordUndoPoint();
    final duplicate = source.copyWith(
      id: 'textart_${DateTime.now().microsecondsSinceEpoch}',
      position: source.position + const Offset(24, 24),
    );
    setState(() {
      _textArtElements = [..._textArtElements, duplicate];
      _selectedTextArtId = duplicate.id;
      _selectedStickerId = null;
      _selectedImageId = null;
      _selectedTextId = null;
      _syncLayerOrder();
    });
  }

  void _duplicateImage(CanvasImageElement source) {
    _recordUndoPoint();
    final duplicate = source.copyWith(
      id: 'image_${DateTime.now().microsecondsSinceEpoch}',
      position: source.position + const Offset(24, 24),
      bytes: Uint8List.fromList(source.bytes),
    );

    setState(() {
      _imageElements = [..._imageElements, duplicate];
      _selectedImageId = duplicate.id;
      _selectedStickerId = null;
      _selectedTextArtId = null;
      _selectedTextId = null;
      _syncLayerOrder();
    });
  }

  void _duplicateSticker(CanvasStickerElement source) {
    _recordUndoPoint();
    final duplicate = source.copyWith(
      id: 'sticker_${DateTime.now().microsecondsSinceEpoch}',
      position: source.position + const Offset(24, 24),
    );

    setState(() {
      _stickerElements = [..._stickerElements, duplicate];
      _selectedStickerId = duplicate.id;
      _selectedImageId = null;
      _selectedTextArtId = null;
      _selectedTextId = null;
      _syncLayerOrder();
    });
  }

  Future<List<_StickerLibraryItem>> _loadAssetStickerLibrary() async {
    try {
      final manifestRaw = await rootBundle.loadString('AssetManifest.json');
      final manifest = Map<String, dynamic>.from(
        jsonDecode(manifestRaw) as Map<String, dynamic>,
      );

      final stickerPaths = manifest.keys
          .where((path) => path.startsWith(_assetStickerPrefix))
          .where(_isSupportedStickerPath)
          .toList()
        ..sort();

      return [
        for (final path in stickerPaths)
          _StickerLibraryItem.asset(
            assetPath: path,
            label: path.split('/').last,
          ),
      ];
    } on FlutterError {
      return const [];
    } on FormatException {
      return const [];
    }
  }

  bool _isSupportedStickerPath(String path) {
    final lower = path.toLowerCase();
    return _imageExtensions.any(lower.endsWith);
  }

  void _addStickerFromLibrary(_StickerLibraryItem item) {
    final n = _stickerElements.length;
    final position = Offset(28 + (n % 4) * 18.0, 36 + (n % 5) * 20.0);
    final id = 'sticker_${DateTime.now().microsecondsSinceEpoch}';

    final element = switch (item.type) {
      StickerSourceType.asset => CanvasStickerElement(
          id: id,
          position: position,
          sourceType: StickerSourceType.asset,
          assetPath: item.assetPath,
          label: item.label,
        ),
      StickerSourceType.memory => CanvasStickerElement(
          id: id,
          position: position,
          sourceType: StickerSourceType.memory,
          memoryBytes: item.bytes,
          label: item.label,
        ),
    };

    _recordUndoPoint();
    setState(() {
      _stickerElements = [..._stickerElements, element];
      _selectedStickerId = element.id;
      _selectedImageId = null;
      _selectedTextArtId = null;
      _selectedTextId = null;
      _syncLayerOrder();
    });
  }

  Future<void> _pickStickerFromFiles(BuildContext sheetContext) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowMultiple: false,
      withData: true,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp', 'gif'],
    );

    final files = result?.files;
    final file = (files == null || files.isEmpty) ? null : files.first;
    final bytes = file?.bytes;
    if (!mounted || file == null || bytes == null) return;

    final item = _StickerLibraryItem.memory(
      label: file.name,
      bytes: Uint8List.fromList(bytes),
    );
    _addStickerFromLibrary(item);
    if (sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }
  }

  Future<void> _openStickerPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: FutureBuilder<List<_StickerLibraryItem>>(
              future: _assetStickerLibraryFuture,
              builder: (context, snapshot) {
                final assetStickers = snapshot.data ?? const <_StickerLibraryItem>[];

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Add sticker',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Choose from bundled assets or import an image from your device.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => _pickStickerFromFiles(sheetContext),
                      icon: const Icon(Icons.folder_open_rounded),
                      label: const Text('Pick From Files'),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Asset stickers',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (assetStickers.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No asset stickers found yet. Add images to assets/stickers/ and run flutter pub get.',
                        ),
                      )
                    else
                      SizedBox(
                        height: 220,
                        child: GridView.builder(
                          shrinkWrap: true,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1,
                          ),
                          itemCount: assetStickers.length,
                          itemBuilder: (context, index) {
                            final item = assetStickers[index];
                            return _StickerLibraryTile(
                              item: item,
                              onTap: () {
                                _addStickerFromLibrary(item);
                                Navigator.of(sheetContext).pop();
                              },
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        width: 280,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: _onBack,
        ),
        title: const Text(
          'Poster Maker',
          style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: -0.2),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.layers_rounded),
            tooltip: 'Layers — order & overlap',
            onPressed: _openLayerManager,
          ),
          IconButton(
            icon: const Icon(Icons.undo_rounded),
            tooltip: 'Undo',
            onPressed: _history.canUndo ? _onUndo : null,
          ),
          IconButton(
            icon: const Icon(Icons.redo_rounded),
            tooltip: 'Redo',
            onPressed: _history.canRedo ? _onRedo : null,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilledButton.tonalIcon(
              onPressed: _isExportingPoster ? null : _onSave,
              icon: _isExportingPoster
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_rounded, size: 20),
              label: Text(_isExportingPoster ? 'Saving…' : 'Save'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.shadow.withValues(alpha: 0.06),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Screenshot(
                    controller: _screenshotController,
                    child: CanvasEditor(
                      textElements: _canvasElements,
                      stickerElements: _stickerElements,
                      imageElements: _imageElements,
                      textArtElements: _textArtElements,
                      layerOrder: _layerOrder,
                      selectedTextId:
                          _isExportingPoster ? null : _selectedTextId,
                      selectedStickerId:
                          _isExportingPoster ? null : _selectedStickerId,
                      selectedImageId:
                          _isExportingPoster ? null : _selectedImageId,
                      selectedTextArtId:
                          _isExportingPoster ? null : _selectedTextArtId,
                      canvasBackground: _posterBackground.toDecoration(),
                      onTextElementPositionChanged: _onCanvasElementMoved,
                      onTextElementUpdated: _onCanvasElementUpdated,
                      onTextSelected: _onTextSelected,
                      onTextDeleted: (id) => _deleteLayer(CanvasLayerRef.text(id)),
                      onStickerElementUpdated: _onStickerUpdated,
                      onStickerSelected: _onStickerSelected,
                      onStickerDuplicated: _duplicateSticker,
                      onStickerDeleted: (id) => _deleteLayer(CanvasLayerRef.sticker(id)),
                      onImageElementUpdated: _onImageUpdated,
                      onImageSelected: _onImageSelected,
                      onImageDuplicated: _duplicateImage,
                      onImageDeleted: (id) => _deleteLayer(CanvasLayerRef.image(id)),
                      onTextArtElementUpdated: _onTextArtUpdated,
                      onTextArtSelected: _onTextArtSelected,
                      onTextArtDuplicated: _duplicateTextArt,
                      onTextArtDeleted: (id) => _deleteLayer(CanvasLayerRef.textArt(id)),
                      onTransformGestureStarted: _recordUndoPoint,
                      onPropertiesEditCommitted: _recordUndoPoint,
                      onCanvasBackgroundTap: _onCanvasBackgroundTap,
                      emptyHint: IgnorePointer(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.touch_app_rounded,
                              size: 48,
                              color: colorScheme.primary.withValues(alpha: 0.45),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Canvas',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Text · Text Art · Sticker · Picture · Background',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _EditorBottomBar(
            items: _toolbarItems,
            onItemTap: _onToolbarTap,
          ),
        ],
      ),
    );
  }
}

class _StickerLibraryItem {
  const _StickerLibraryItem.asset({
    required this.assetPath,
    required this.label,
  })  : type = StickerSourceType.asset,
        bytes = null;

  const _StickerLibraryItem.memory({
    required this.label,
    required this.bytes,
  })  : type = StickerSourceType.memory,
        assetPath = null;

  final StickerSourceType type;
  final String? assetPath;
  final Uint8List? bytes;
  final String label;

  ImageProvider<Object> imageProvider() {
    switch (type) {
      case StickerSourceType.asset:
        return AssetImage(assetPath!);
      case StickerSourceType.memory:
        return MemoryImage(bytes!);
    }
  }
}

class _StickerLibraryTile extends StatelessWidget {
  const _StickerLibraryTile({
    required this.item,
    required this.onTap,
  });

  final _StickerLibraryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Expanded(
                child: Image(
                  image: item.imageProvider(),
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.broken_image_outlined,
                      color: theme.colorScheme.error,
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolbarItem {
  const _ToolbarItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _EditorBottomBar extends StatelessWidget {
  const _EditorBottomBar({
    required this.items,
    required this.onItemTap,
  });

  final List<_ToolbarItem> items;
  final void Function(_ToolbarItem item) onItemTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      elevation: 3,
      shadowColor: colorScheme.shadow.withValues(alpha: 0.12),
      color: colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final item in items)
                Expanded(
                  child: _ToolbarChip(
                    item: item,
                    onTap: () => onItemTap(item),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolbarChip extends StatelessWidget {
  const _ToolbarChip({
    required this.item,
    required this.onTap,
  });

  final _ToolbarItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  item.icon,
                  size: 26,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 6),
                Text(
                  item.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 10,
                    height: 1.15,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
