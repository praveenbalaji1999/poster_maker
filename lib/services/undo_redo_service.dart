import 'package:flutter/foundation.dart';

import '../models/canvas_image_element.dart';
import '../models/canvas_layer_ref.dart';
import '../models/canvas_sticker_element.dart';
import '../models/canvas_text_art_element.dart';
import '../models/canvas_text_element.dart';
import '../models/poster_canvas_background.dart';

/// Immutable snapshot of poster layers, z-order, and canvas background.
///
/// Used by [UndoRedoService] to restore after undo/redo. Lists are shallow-copied;
/// element objects are treated as immutable value-like structs. Background image
/// bytes are copied so snapshots stay independent.
@immutable
class EditorDocumentState {
  const EditorDocumentState({
    required this.texts,
    required this.stickers,
    required this.images,
    required this.textArts,
    required this.layerOrder,
    required this.posterBackground,
  });

  final List<CanvasTextElement> texts;
  final List<CanvasStickerElement> stickers;
  final List<CanvasImageElement> images;
  final List<CanvasTextArtElement> textArts;
  final List<CanvasLayerRef> layerOrder;
  final PosterCanvasBackground posterBackground;

  /// Deep-enough copy for stacking on undo stacks (new lists, same element refs).
  EditorDocumentState clone() {
    final bg = posterBackground;
    final ib = bg.imageBytes;
    return EditorDocumentState(
      texts: List<CanvasTextElement>.from(texts),
      stickers: List<CanvasStickerElement>.from(stickers),
      images: List<CanvasImageElement>.from(images),
      textArts: List<CanvasTextArtElement>.from(textArts),
      layerOrder: List<CanvasLayerRef>.from(layerOrder),
      posterBackground: PosterCanvasBackground(
        mode: bg.mode,
        solidColor: bg.solidColor,
        imageBytes: ib != null ? Uint8List.fromList(ib) : null,
        templateId: bg.templateId,
        bundledTemplateLabel: bg.bundledTemplateLabel,
      ),
    );
  }
}

/// **Snapshot-based** undo/redo: before each logical change, the caller pushes the
/// current [EditorDocumentState]. Undo pops the last snapshot and restores it;
/// the state *before* undo is pushed onto the redo stack.
///
/// This covers move, resize, rotate (one gesture = one snapshot at gesture start),
/// add, delete, property edits (snapshot on Apply), and layer reorder.
class UndoRedoService {
  UndoRedoService({this.maxDepth = 50});

  final int maxDepth;

  final List<EditorDocumentState> _past = [];
  final List<EditorDocumentState> _future = [];

  bool get canUndo => _past.isNotEmpty;
  bool get canRedo => _future.isNotEmpty;

  /// Call **immediately before** applying a new change. Stores [before] on the
  /// undo stack and clears redo.
  void recordBeforeChange(EditorDocumentState before) {
    _past.add(before.clone());
    while (_past.length > maxDepth) {
      _past.removeAt(0);
    }
    _future.clear();
  }

  /// Returns the state to restore, or `null` if nothing to undo.
  /// Pass [present] (current document) so it can be offered to redo.
  EditorDocumentState? undo(EditorDocumentState present) {
    if (_past.isEmpty) return null;
    _future.add(present.clone());
    return _past.removeLast();
  }

  /// Returns the state to restore, or `null` if nothing to redo.
  EditorDocumentState? redo(EditorDocumentState present) {
    if (_future.isEmpty) return null;
    _past.add(present.clone());
    return _future.removeLast();
  }

  void clear() {
    _past.clear();
    _future.clear();
  }
}
