import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/canvas_image_element.dart';
import '../models/canvas_layer_ref.dart';
import '../models/canvas_sticker_element.dart';
import '../models/canvas_text_art_element.dart';
import '../models/canvas_text_element.dart';

/// Lists layers from **back** (index 0) to **front** (last index) and offers reorder.
class LayerManagerSheet extends StatelessWidget {
  const LayerManagerSheet({
    super.key,
    required this.layerOrder,
    required this.textElements,
    required this.stickerElements,
    required this.imageElements,
    required this.textArtElements,
    required this.onBringForward,
    required this.onSendBackward,
    required this.onDeleteLayer,
  });

  final List<CanvasLayerRef> layerOrder;
  final List<CanvasTextElement> textElements;
  final List<CanvasStickerElement> stickerElements;
  final List<CanvasImageElement> imageElements;
  final List<CanvasTextArtElement> textArtElements;
  final ValueChanged<CanvasLayerRef> onBringForward;
  final ValueChanged<CanvasLayerRef> onSendBackward;
  final ValueChanged<CanvasLayerRef> onDeleteLayer;

  String _titleFor(CanvasLayerRef ref) {
    switch (ref.kind) {
      case CanvasLayerKind.text:
        final t = _findText(ref.id);
        final preview = t?.text ?? ref.id;
        final short =
            preview.length > 28 ? '${preview.substring(0, 28)}…' : preview;
        return 'Text: $short';
      case CanvasLayerKind.sticker:
        final s = _findSticker(ref.id);
        return 'Sticker: ${s?.label ?? ref.id}';
      case CanvasLayerKind.image:
        final i = _findImage(ref.id);
        return 'Picture: ${i?.label ?? ref.id}';
      case CanvasLayerKind.textArt:
        final a = _findTextArt(ref.id);
        final preview = a?.text ?? ref.id;
        final short =
            preview.length > 28 ? '${preview.substring(0, 28)}…' : preview;
        return 'Text Art: $short';
    }
  }

  CanvasTextElement? _findText(String id) {
    for (final e in textElements) {
      if (e.id == id) return e;
    }
    return null;
  }

  CanvasStickerElement? _findSticker(String id) {
    for (final e in stickerElements) {
      if (e.id == id) return e;
    }
    return null;
  }

  CanvasImageElement? _findImage(String id) {
    for (final e in imageElements) {
      if (e.id == id) return e;
    }
    return null;
  }

  CanvasTextArtElement? _findTextArt(String id) {
    for (final e in textArtElements) {
      if (e.id == id) return e;
    }
    return null;
  }

  IconData _iconFor(CanvasLayerRef ref) {
    switch (ref.kind) {
      case CanvasLayerKind.text:
        return Icons.text_fields_rounded;
      case CanvasLayerKind.sticker:
        return Icons.emoji_emotions_outlined;
      case CanvasLayerKind.image:
        return Icons.image_outlined;
      case CanvasLayerKind.textArt:
        return Icons.auto_awesome_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Layers',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Top = back of canvas · Bottom = front (covers layers above).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            if (layerOrder.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Add text, stickers, or pictures to create layers.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              SizedBox(
                height: math.min(
                  MediaQuery.sizeOf(context).height * 0.45,
                  layerOrder.length * 88.0 + 16,
                ).clamp(120.0, 420.0),
                child: ListView.separated(
                  itemCount: layerOrder.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final ref = layerOrder[index];
                    final isBack = index == 0;
                    final isFront = index == layerOrder.length - 1;

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      leading: CircleAvatar(
                        backgroundColor:
                            colorScheme.primaryContainer.withValues(alpha: 0.6),
                        child: Icon(
                          _iconFor(ref),
                          size: 20,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                      title: Text(
                        _titleFor(ref),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                      subtitle: Text(
                        isBack && isFront
                            ? 'Only layer'
                            : isBack
                                ? 'Back (drawn first)'
                                : isFront
                                    ? 'Front (on top)'
                                    : 'Middle',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Delete layer',
                            onPressed: () => onDeleteLayer(ref),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: colorScheme.error,
                            ),
                          ),
                          IconButton.filledTonal(
                            tooltip: 'Send backward (behind)',
                            onPressed: isBack
                                ? null
                                : () => onSendBackward(ref),
                            icon: const Icon(Icons.arrow_upward_rounded),
                          ),
                          const SizedBox(width: 4),
                          IconButton.filledTonal(
                            tooltip: 'Bring forward (in front)',
                            onPressed: isFront
                                ? null
                                : () => onBringForward(ref),
                            icon: const Icon(Icons.arrow_downward_rounded),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

