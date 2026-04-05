import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/canvas_sticker_element.dart';

/// Interactive sticker:
/// - **Body**: scale gesture — drag moves ([ScaleUpdateDetails.focalPointDelta]); pinch resizes/rotates.
/// - **Bottom-left handle**: pan only — drag to move instantly.
/// - **Bottom-right handle**: pan only — drag around center to rotate instantly.
///
/// Pan lives on separate [GestureDetector]s from the body so it does not conflict with scale.
///
/// When [isSelected], shows duplicate + tune (top) and move + rotate (bottom corners).
class EditableStickerItem extends StatefulWidget {
  const EditableStickerItem({
    super.key,
    required this.element,
    required this.canvasSize,
    required this.isSelected,
    required this.onSelected,
    required this.onDelete,
    required this.onElementUpdated,
    required this.onDuplicate,
    this.onTransformGestureStarted,
    this.onPropertiesEditCommitted,
  });

  final CanvasStickerElement element;
  final Size canvasSize;
  final bool isSelected;
  final VoidCallback onSelected;
  final VoidCallback onDelete;
  final ValueChanged<CanvasStickerElement> onElementUpdated;
  final ValueChanged<CanvasStickerElement> onDuplicate;
  final VoidCallback? onTransformGestureStarted;
  final VoidCallback? onPropertiesEditCommitted;

  @override
  State<EditableStickerItem> createState() => _EditableStickerItemState();
}

class _EditableStickerItemState extends State<EditableStickerItem> {
  final GlobalKey _layoutKey = GlobalKey();

  double? _scaleStartW;
  double? _scaleStartH;
  double? _scaleStartRotation;

  double? _rotatePanStartPointerAngle;
  double? _rotatePanStartElementRotation;

  Offset _clampToCanvas(Offset topLeft, Size stickerSize) {
    final maxX = math.max(0.0, widget.canvasSize.width - stickerSize.width);
    final maxY = math.max(0.0, widget.canvasSize.height - stickerSize.height);
    return Offset(
      topLeft.dx.clamp(0.0, maxX),
      topLeft.dy.clamp(0.0, maxY),
    );
  }

  void _onScaleStart(ScaleStartDetails details) {
    widget.onTransformGestureStarted?.call();
    widget.onSelected();
    _scaleStartW = widget.element.width;
    _scaleStartH = widget.element.height;
    _scaleStartRotation = widget.element.rotation;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_scaleStartW == null ||
        _scaleStartH == null ||
        _scaleStartRotation == null) {
      return;
    }

    final aspect = _scaleStartH! / _scaleStartW!;
    var nextW = (_scaleStartW! * details.scale)
        .clamp(40.0, widget.canvasSize.width * 0.95);
    var nextH = (nextW * aspect).clamp(40.0, widget.canvasSize.height * 0.95);

    if (nextH > widget.canvasSize.height * 0.95) {
      nextH = widget.canvasSize.height * 0.95;
      nextW = (nextH / aspect).clamp(40.0, widget.canvasSize.width * 0.95);
    }

    final nextRotation = _scaleStartRotation! + details.rotation;
    final moved = widget.element.position + details.focalPointDelta;
    final nextPos = _clampToCanvas(moved, Size(nextW, nextH));

    widget.onElementUpdated(
      widget.element.copyWith(
        position: nextPos,
        width: nextW,
        height: nextH,
        rotation: nextRotation,
      ),
    );
  }

  void _onScaleEnd(ScaleEndDetails details) {
    _scaleStartW = null;
    _scaleStartH = null;
    _scaleStartRotation = null;
  }

  Future<void> _openSettingsSheet() async {
    final updated = await showModalBottomSheet<CanvasStickerElement>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _StickerSettingsSheet(
        initial: widget.element,
        canvasSize: widget.canvasSize,
        onDuplicate: widget.onDuplicate,
        onBeforeApply: widget.onPropertiesEditCommitted,
      ),
    );
    if (!mounted || updated == null) return;
    widget.onElementUpdated(updated);
  }

  void _onResizeHandlePanStart(DragStartDetails details) {
    widget.onTransformGestureStarted?.call();
    widget.onSelected();
    _scaleStartW = widget.element.width;
    _scaleStartH = widget.element.height;
  }

  void _onResizeHandlePanUpdate(DragUpdateDetails details) {
    if (_scaleStartW == null || _scaleStartH == null) return;
    final aspect = _scaleStartH! / _scaleStartW!;
    final dx = details.delta.dx;
    var nextW = (widget.element.width + dx).clamp(40.0, widget.canvasSize.width * 0.95);
    var nextH = (nextW * aspect).clamp(40.0, widget.canvasSize.height * 0.95);
    if (nextH > widget.canvasSize.height * 0.95) {
      nextH = widget.canvasSize.height * 0.95;
      nextW = (nextH / aspect).clamp(40.0, widget.canvasSize.width * 0.95);
    }
    widget.onElementUpdated(widget.element.copyWith(width: nextW, height: nextH));
  }

  void _onResizeHandlePanEnd(DragEndDetails details) {
    _scaleStartW = null;
    _scaleStartH = null;
  }

  void _onRotateHandlePanStart(DragStartDetails details) {
    widget.onTransformGestureStarted?.call();
    widget.onSelected();
    final box = _layoutKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final center = box.size.center(Offset.zero);
    final local = box.globalToLocal(details.globalPosition);
    _rotatePanStartPointerAngle =
        math.atan2(local.dy - center.dy, local.dx - center.dx);
    _rotatePanStartElementRotation = widget.element.rotation;
  }

  void _onRotateHandlePanUpdate(DragUpdateDetails details) {
    final box = _layoutKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null ||
        !box.hasSize ||
        _rotatePanStartPointerAngle == null ||
        _rotatePanStartElementRotation == null) {
      return;
    }
    final center = box.size.center(Offset.zero);
    final local = box.globalToLocal(details.globalPosition);
    final currentAngle =
        math.atan2(local.dy - center.dy, local.dx - center.dx);
    var delta = currentAngle - _rotatePanStartPointerAngle!;
    while (delta > math.pi) {
      delta -= 2 * math.pi;
    }
    while (delta < -math.pi) {
      delta += 2 * math.pi;
    }
    widget.onElementUpdated(
      widget.element.copyWith(
        rotation: _rotatePanStartElementRotation! + delta,
      ),
    );
  }

  void _onRotateHandlePanEnd(DragEndDetails details) {
    _rotatePanStartPointerAngle = null;
    _rotatePanStartElementRotation = null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = widget.element;
    final borderColor = widget.isSelected
        ? theme.colorScheme.primary
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.45);
    final borderWidth = widget.isSelected ? 2.0 : 1.0;

    final stickerBody = Transform.rotate(
      angle: e.rotation,
      alignment: Alignment.center,
      child: Container(
        width: e.width,
        height: e.height,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: borderWidth),
          color: Colors.white.withValues(alpha: widget.isSelected ? 0.2 : 0.06),
        ),
        child: Opacity(
          opacity: e.opacity.clamp(0.0, 1.0),
          child: Image(
            image: e.imageProvider(),
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    return SizedBox(
      key: _layoutKey,
      width: e.width,
      height: e.height,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onSelected,
            onScaleStart: _onScaleStart,
            onScaleUpdate: _onScaleUpdate,
            onScaleEnd: _onScaleEnd,
            child: stickerBody,
          ),
          if (widget.isSelected) ...[
            Positioned(
              top: -20,
              left: 0,
              child: _StickerActionButton(
                icon: Icons.tune_rounded,
                tooltip: 'Settings',
                onPressed: _openSettingsSheet,
              ),
            ),
            Positioned(
              top: -20,
              right: 0,
              child: _StickerActionButton(
                icon: Icons.close_rounded,
                tooltip: 'Delete',
                onPressed: widget.onDelete,
              ),
            ),
            Positioned(
              left: -10,
              bottom: -10,
              child: _StickerCornerDragHandle(
                icon: Icons.rotate_right_rounded,
                tooltip: 'Drag to rotate',
                colorScheme: theme.colorScheme,
                onPanStart: _onRotateHandlePanStart,
                onPanUpdate: _onRotateHandlePanUpdate,
                onPanEnd: _onRotateHandlePanEnd,
              ),
            ),
            Positioned(
              right: -10,
              bottom: -10,
              child: _StickerCornerDragHandle(
                icon: Icons.aspect_ratio_rounded,
                tooltip: 'Drag to resize',
                colorScheme: theme.colorScheme,
                onPanStart: _onResizeHandlePanStart,
                onPanUpdate: _onResizeHandlePanUpdate,
                onPanEnd: _onResizeHandlePanEnd,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Circular corner control: **pan only** (never combined with scale on the same detector).
class _StickerCornerDragHandle extends StatelessWidget {
  const _StickerCornerDragHandle({
    required this.icon,
    required this.tooltip,
    required this.colorScheme,
    required this.onPanStart,
    required this.onPanUpdate,
    this.onPanEnd,
  });

  final IconData icon;
  final String tooltip;
  final ColorScheme colorScheme;
  final GestureDragStartCallback onPanStart;
  final GestureDragUpdateCallback onPanUpdate;
  final GestureDragEndCallback? onPanEnd;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colorScheme.primary,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: colorScheme.shadow.withValues(alpha: 0.35),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: onPanStart,
          onPanUpdate: onPanUpdate,
          onPanEnd: onPanEnd,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              icon,
              size: 20,
              color: colorScheme.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _StickerActionButton extends StatelessWidget {
  const _StickerActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.primary,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon, size: 18, color: theme.colorScheme.onPrimary),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _StickerSettingsSheet extends StatefulWidget {
  const _StickerSettingsSheet({
    required this.initial,
    required this.canvasSize,
    required this.onDuplicate,
    this.onBeforeApply,
  });

  final CanvasStickerElement initial;
  final Size canvasSize;
  final ValueChanged<CanvasStickerElement> onDuplicate;
  final VoidCallback? onBeforeApply;

  @override
  State<_StickerSettingsSheet> createState() => _StickerSettingsSheetState();
}

class _StickerSettingsSheetState extends State<_StickerSettingsSheet> {
  late double _width;
  late double _height;
  late double _rotationDeg;
  late double _opacity;

  @override
  void initState() {
    super.initState();
    final e = widget.initial;
    _width = e.width;
    _height = e.height;
    _rotationDeg = e.rotation * 180 / math.pi;
    _opacity = e.opacity;
  }

  CanvasStickerElement _result() {
    return widget.initial.copyWith(
      width: _width,
      height: _height,
      rotation: _rotationDeg * math.pi / 180,
      opacity: _opacity.clamp(0.0, 1.0),
    );
  }

  void _onDuplicatePressed() {
    widget.onDuplicate(_result());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxW = widget.canvasSize.width * 0.95;
    final maxH = widget.canvasSize.height * 0.95;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Sticker',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.initial.label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Text('Width', style: theme.textTheme.titleSmall),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _width.clamp(40, maxW),
                      min: 40,
                      max: maxW,
                      label: _width.round().toString(),
                      onChanged: (v) => setState(() => _width = v),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text('${_width.round()}', textAlign: TextAlign.end),
                  ),
                ],
              ),
              Text('Height', style: theme.textTheme.titleSmall),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _height.clamp(40, maxH),
                      min: 40,
                      max: maxH,
                      label: _height.round().toString(),
                      onChanged: (v) => setState(() => _height = v),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text('${_height.round()}', textAlign: TextAlign.end),
                  ),
                ],
              ),
              Text('Rotation', style: theme.textTheme.titleSmall),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _rotationDeg.clamp(-180, 180),
                      min: -180,
                      max: 180,
                      divisions: 72,
                      label: '${_rotationDeg.round()}°',
                      onChanged: (v) => setState(() => _rotationDeg = v),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${_rotationDeg.round()}°',
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              Text('Opacity', style: theme.textTheme.titleSmall),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _opacity.clamp(0.0, 1.0),
                      min: 0,
                      max: 1,
                      divisions: 20,
                      label: '${(_opacity * 100).round()}%',
                      onChanged: (v) => setState(() => _opacity = v),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      '${(_opacity * 100).round()}%',
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _onDuplicatePressed,
                icon: const Icon(Icons.content_copy_rounded),
                label: const Text('Duplicate sticker'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  widget.onBeforeApply?.call();
                  Navigator.of(context).pop(_result());
                },
                child: const Text('Apply'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
