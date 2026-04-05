import 'package:flutter/material.dart';

import '../models/canvas_image_element.dart';
import '../models/canvas_layer_ref.dart';
import '../models/canvas_sticker_element.dart';
import '../models/canvas_text_art_element.dart';
import '../models/canvas_text_element.dart';
import 'editable_image_item.dart';
import 'editable_sticker_item.dart';
import 'editable_text_art_item.dart';
import 'editable_text_item.dart';

/// Stack-based editor surface: paints ordered [elements] and reports drag / style updates.
///
/// Child order follows [layerOrder]: **first entry = back**, **last entry = front**
/// (same as Flutter [Stack] paint order).
class CanvasEditor extends StatelessWidget {
  const CanvasEditor({
    super.key,
    required this.textElements,
    required this.stickerElements,
    required this.imageElements,
    required this.textArtElements,
    required this.layerOrder,
    required this.selectedTextId,
    required this.selectedStickerId,
    required this.selectedImageId,
    required this.selectedTextArtId,
    required this.onTextElementPositionChanged,
    required this.onTextElementUpdated,
    required this.onTextSelected,
    required this.onTextDeleted,
    required this.onStickerElementUpdated,
    required this.onStickerSelected,
    required this.onStickerDuplicated,
    required this.onStickerDeleted,
    required this.onImageElementUpdated,
    required this.onImageSelected,
    required this.onImageDuplicated,
    required this.onImageDeleted,
    required this.onTextArtElementUpdated,
    required this.onTextArtSelected,
    required this.onTextArtDuplicated,
    required this.onTextArtDeleted,
    required this.canvasBackground,
    this.onCanvasBackgroundTap,
    this.emptyHint,
    this.onTransformGestureStarted,
    this.onPropertiesEditCommitted,
  });

  final List<CanvasTextElement> textElements;
  final List<CanvasStickerElement> stickerElements;
  final List<CanvasImageElement> imageElements;
  final List<CanvasTextArtElement> textArtElements;
  final List<CanvasLayerRef> layerOrder;
  final String? selectedTextId;
  final String? selectedStickerId;
  final String? selectedImageId;
  final String? selectedTextArtId;
  final void Function(String id, Offset newPosition) onTextElementPositionChanged;
  final void Function(CanvasTextElement updated) onTextElementUpdated;
  final ValueChanged<String> onTextSelected;
  final ValueChanged<String> onTextDeleted;
  final ValueChanged<CanvasStickerElement> onStickerElementUpdated;
  final ValueChanged<String> onStickerSelected;
  final ValueChanged<CanvasStickerElement> onStickerDuplicated;
  final ValueChanged<String> onStickerDeleted;
  final ValueChanged<CanvasImageElement> onImageElementUpdated;
  final ValueChanged<String> onImageSelected;
  final ValueChanged<CanvasImageElement> onImageDuplicated;
  final ValueChanged<String> onImageDeleted;
  final ValueChanged<CanvasTextArtElement> onTextArtElementUpdated;
  final ValueChanged<String> onTextArtSelected;
  final ValueChanged<CanvasTextArtElement> onTextArtDuplicated;
  final ValueChanged<String> onTextArtDeleted;
  final BoxDecoration canvasBackground;
  final ValueChanged<Offset>? onCanvasBackgroundTap;
  final Widget? emptyHint;
  /// Single undo step per drag / pinch / rotate gesture (all layer types).
  final VoidCallback? onTransformGestureStarted;
  /// One undo step when a style sheet commits (**Apply**).
  final VoidCallback? onPropertiesEditCommitted;

  CanvasTextElement? _textById(String id) {
    for (final e in textElements) {
      if (e.id == id) return e;
    }
    return null;
  }

  CanvasStickerElement? _stickerById(String id) {
    for (final e in stickerElements) {
      if (e.id == id) return e;
    }
    return null;
  }

  CanvasImageElement? _imageById(String id) {
    for (final e in imageElements) {
      if (e.id == id) return e;
    }
    return null;
  }

  CanvasTextArtElement? _textArtById(String id) {
    for (final e in textArtElements) {
      if (e.id == id) return e;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final canvasSize = Size(constraints.maxWidth, constraints.maxHeight);

        final layerWidgets = <Widget>[];
        for (final ref in layerOrder) {
          switch (ref.kind) {
            case CanvasLayerKind.text:
              final element = _textById(ref.id);
              if (element == null) continue;
              layerWidgets.add(
                Positioned(
                  left: element.position.dx,
                  top: element.position.dy,
                  child: EditableTextItem(
                    element: element,
                    canvasSize: canvasSize,
                    isSelected: selectedTextId == element.id,
                    onSelected: () => onTextSelected(element.id),
                    onDelete: () => onTextDeleted(element.id),
                    onPositionChanged: (offset) =>
                        onTextElementPositionChanged(element.id, offset),
                    onElementUpdated: onTextElementUpdated,
                    onTransformGestureStarted: onTransformGestureStarted,
                    onPropertiesEditCommitted: onPropertiesEditCommitted,
                  ),
                ),
              );
            case CanvasLayerKind.sticker:
              final sticker = _stickerById(ref.id);
              if (sticker == null) continue;
              layerWidgets.add(
                Positioned(
                  left: sticker.position.dx,
                  top: sticker.position.dy,
                  child: EditableStickerItem(
                    element: sticker,
                    canvasSize: canvasSize,
                    isSelected: selectedStickerId == sticker.id,
                    onSelected: () => onStickerSelected(sticker.id),
                    onDelete: () => onStickerDeleted(sticker.id),
                    onElementUpdated: onStickerElementUpdated,
                    onDuplicate: onStickerDuplicated,
                    onTransformGestureStarted: onTransformGestureStarted,
                    onPropertiesEditCommitted: onPropertiesEditCommitted,
                  ),
                ),
              );
            case CanvasLayerKind.image:
              final image = _imageById(ref.id);
              if (image == null) continue;
              layerWidgets.add(
                Positioned(
                  left: image.position.dx,
                  top: image.position.dy,
                  child: EditableImageItem(
                    element: image,
                    canvasSize: canvasSize,
                    isSelected: selectedImageId == image.id,
                    onSelected: () => onImageSelected(image.id),
                    onDelete: () => onImageDeleted(image.id),
                    onElementUpdated: onImageElementUpdated,
                    onDuplicate: onImageDuplicated,
                    onTransformGestureStarted: onTransformGestureStarted,
                    onPropertiesEditCommitted: onPropertiesEditCommitted,
                  ),
                ),
              );
            case CanvasLayerKind.textArt:
              final art = _textArtById(ref.id);
              if (art == null) continue;
              layerWidgets.add(
                Positioned(
                  left: art.position.dx,
                  top: art.position.dy,
                  child: EditableTextArtItem(
                    element: art,
                    canvasSize: canvasSize,
                    isSelected: selectedTextArtId == art.id,
                    onSelected: () => onTextArtSelected(art.id),
                    onDelete: () => onTextArtDeleted(art.id),
                    onElementUpdated: onTextArtElementUpdated,
                    onDuplicate: onTextArtDuplicated,
                    onTransformGestureStarted: onTransformGestureStarted,
                    onPropertiesEditCommitted: onPropertiesEditCommitted,
                  ),
                ),
              );
          }
        }

        return Stack(
          clipBehavior: Clip.hardEdge,
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: DecoratedBox(decoration: canvasBackground),
            ),
            if (onCanvasBackgroundTap != null)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapUp: (details) {
                    onTextSelected('');
                    onStickerSelected('');
                    onImageSelected('');
                    onTextArtSelected('');
                    onCanvasBackgroundTap!(details.localPosition);
                  },
                ),
              ),
            if (textElements.isEmpty &&
                stickerElements.isEmpty &&
                imageElements.isEmpty &&
                textArtElements.isEmpty &&
                emptyHint != null)
              Positioned.fill(child: emptyHint!),
            ...layerWidgets,
          ],
        );
      },
    );
  }
}
