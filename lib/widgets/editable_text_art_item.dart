import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/canvas_text_art_element.dart';

/// Opens the Text Art editor: input, style chips, live preview, **Add to canvas**.
Future<CanvasTextArtElement?> showTextArtEditorDialog(BuildContext context) {
  return showDialog<CanvasTextArtElement>(
    context: context,
    builder: (ctx) => const _TextArtEditorDialog(),
  );
}

/// Subtle diagonal guide lines behind the preview (demonstrates [CustomPainter]).
class TextArtPreviewBackdropPainter extends CustomPainter {
  TextArtPreviewBackdropPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    const step = 14.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), p);
    }
  }

  @override
  bool shouldRepaint(covariant TextArtPreviewBackdropPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Renders [CanvasTextArtElement] using [ShaderMask], [Stack], [TextStyle], and [Paint].
class TextArtLayerCore extends StatelessWidget {
  const TextArtLayerCore({
    super.key,
    required this.element,
    this.textAlign = TextAlign.center,
  });

  final CanvasTextArtElement element;
  final TextAlign textAlign;

  TextStyle _baseTextStyle() {
    return TextStyle(
      fontFamily: kTextArtTamilFontFamily,
      fontSize: element.fontSize,
      fontWeight: FontWeight.w800,
      height: 1.2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = element.text.isEmpty ? ' ' : element.text;
    final base = _baseTextStyle();

    switch (element.style) {
      case TextArtVisualStyle.gradient:
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [element.gradientStart, element.gradientEnd],
            ).createShader(bounds);
          },
          child: Text(
            t,
            textAlign: textAlign,
            style: base.copyWith(color: Colors.white),
          ),
        );

      case TextArtVisualStyle.outline:
        return Stack(
          alignment: Alignment.center,
          children: [
            Text(
              t,
              textAlign: textAlign,
              style: base.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = element.strokeWidth + 1.5
                  ..color = element.outlineColor,
                color: Colors.transparent,
              ),
            ),
            Text(
              t,
              textAlign: textAlign,
              style: base.copyWith(color: element.fillColor),
            ),
          ],
        );

      case TextArtVisualStyle.shadow:
        return Text(
          t,
          textAlign: textAlign,
          style: base.copyWith(
            color: element.fillColor,
            shadows: [
              Shadow(
                color: element.shadowColor,
                offset: element.shadowOffset,
                blurRadius: element.shadowBlur,
              ),
            ],
          ),
        );

      case TextArtVisualStyle.glow:
        final layers = <Shadow>[
          for (var i = 1; i <= 8; i++)
            Shadow(
              color: element.glowColor.withValues(alpha: 0.45 / i),
              blurRadius: element.glowBlur * (i / 8),
              offset: Offset.zero,
            ),
        ];
        return Text(
          t,
          textAlign: textAlign,
          style: base.copyWith(
            color: element.fillColor,
            shadows: layers,
          ),
        );

      case TextArtVisualStyle.threeD:
        final steps = element.threeDSteps.clamp(2, 12);
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            for (var s = steps; s >= 1; s--)
              Transform.translate(
                offset: Offset(
                  element.threeDOffset.dx * s / steps,
                  element.threeDOffset.dy * s / steps,
                ),
                child: Text(
                  t,
                  textAlign: textAlign,
                  style: base.copyWith(
                    color: Color.lerp(
                          element.threeDDepthColor,
                          element.threeDDepthColor.withValues(alpha: 0.35),
                          s / steps,
                        ) ??
                        element.threeDDepthColor,
                  ),
                ),
              ),
            Text(
              t,
              textAlign: textAlign,
              style: base.copyWith(color: element.fillColor),
            ),
          ],
        );

      case TextArtVisualStyle.stroke:
        return Text(
          t,
          textAlign: textAlign,
          style: base.copyWith(
            color: Colors.transparent,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = element.strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..color = element.outlineColor,
          ),
        );
    }
  }
}

class _TextArtEditorDialog extends StatefulWidget {
  const _TextArtEditorDialog();

  @override
  State<_TextArtEditorDialog> createState() => _TextArtEditorDialogState();
}

class _TextArtEditorDialogState extends State<_TextArtEditorDialog> {
  late final TextEditingController _textCtrl;
  TextArtVisualStyle _style = TextArtVisualStyle.gradient;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(text: 'வணக்கம்');
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  CanvasTextArtElement _previewElement() {
    return CanvasTextArtElement(
      id: 'preview',
      text: _textCtrl.text,
      position: Offset.zero,
      style: _style,
    );
  }

  void _addToCanvas() {
    final text = _textCtrl.text.trim().isEmpty ? 'உரை' : _textCtrl.text.trim();
    final id = 'textart_${DateTime.now().microsecondsSinceEpoch}';
    Navigator.of(context).pop(
      CanvasTextArtElement(
        id: id,
        text: text,
        position: Offset(24, 40),
        style: _style,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return AlertDialog(
      title: const Text('Text Art'),
      content: SizedBox(
        width: math.min(MediaQuery.sizeOf(context).width - 48, 400),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _textCtrl,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Text (Tamil supported)',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                style: const TextStyle(fontFamily: kTextArtTamilFontFamily),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              Text('Style', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in TextArtVisualStyle.values)
                    ChoiceChip(
                      label: Text(s.shortLabel),
                      selected: _style == s,
                      onSelected: (_) => setState(() => _style = s),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Preview', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, c) {
                  final h = 140.0;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: double.infinity,
                      height: h,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CustomPaint(
                            painter: TextArtPreviewBackdropPainter(
                              color: cs.outlineVariant.withValues(alpha: 0.25),
                            ),
                          ),
                          ColoredBox(
                            color: cs.surfaceContainerLow.withValues(alpha: 0.85),
                          ),
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: FittedBox(
                                fit: BoxFit.contain,
                                child: TextArtLayerCore(
                                  element: _previewElement(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _addToCanvas,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Add to canvas'),
        ),
      ],
    );
  }
}

/// Canvas item: pinch move/resize/rotate, corner move/rotate, duplicate, opacity sheet.
class EditableTextArtItem extends StatefulWidget {
  const EditableTextArtItem({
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

  final CanvasTextArtElement element;
  final Size canvasSize;
  final bool isSelected;
  final VoidCallback onSelected;
  final VoidCallback onDelete;
  final ValueChanged<CanvasTextArtElement> onElementUpdated;
  final ValueChanged<CanvasTextArtElement> onDuplicate;
  final VoidCallback? onTransformGestureStarted;
  final VoidCallback? onPropertiesEditCommitted;

  @override
  State<EditableTextArtItem> createState() => _EditableTextArtItemState();
}

class _EditableTextArtItemState extends State<EditableTextArtItem> {
  final GlobalKey _layoutKey = GlobalKey();

  double? _scaleStartW;
  double? _scaleStartH;
  double? _scaleStartRotation;
  double? _scaleStartFont;

  double? _rotatePanStartPointerAngle;
  double? _rotatePanStartElementRotation;

  Offset _clampToCanvas(Offset topLeft, Size boxSize) {
    final maxX = math.max(0.0, widget.canvasSize.width - boxSize.width);
    final maxY = math.max(0.0, widget.canvasSize.height - boxSize.height);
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
    _scaleStartFont = widget.element.fontSize;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (_scaleStartW == null ||
        _scaleStartH == null ||
        _scaleStartRotation == null ||
        _scaleStartFont == null) {
      return;
    }

    final aspect = _scaleStartH! / _scaleStartW!;
    var nextW = (_scaleStartW! * details.scale)
        .clamp(80.0, widget.canvasSize.width * 0.95);
    var nextH = (nextW * aspect).clamp(48.0, widget.canvasSize.height * 0.95);

    if (nextH > widget.canvasSize.height * 0.95) {
      nextH = widget.canvasSize.height * 0.95;
      nextW = (nextH / aspect).clamp(80.0, widget.canvasSize.width * 0.95);
    }

    final scaleF = nextW / _scaleStartW!;
    final nextFont = (_scaleStartFont! * scaleF).clamp(10.0, 140.0);

    final nextRotation = _scaleStartRotation! + details.rotation;
    final moved = widget.element.position + details.focalPointDelta;
    final nextPos = _clampToCanvas(moved, Size(nextW, nextH));

    widget.onElementUpdated(
      widget.element.copyWith(
        position: nextPos,
        width: nextW,
        height: nextH,
        rotation: nextRotation,
        fontSize: nextFont,
      ),
    );
  }

  void _onScaleEnd(ScaleEndDetails details) {
    _scaleStartW = null;
    _scaleStartH = null;
    _scaleStartRotation = null;
    _scaleStartFont = null;
  }

  Future<void> _openSettingsSheet() async {
    final updated = await showModalBottomSheet<CanvasTextArtElement>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _TextArtSettingsSheet(
        initial: widget.element,
        onBeforeApply: widget.onPropertiesEditCommitted,
        onDuplicate: widget.onDuplicate,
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
    _scaleStartFont = widget.element.fontSize;
  }

  void _onResizeHandlePanUpdate(DragUpdateDetails details) {
    if (_scaleStartW == null || _scaleStartH == null || _scaleStartFont == null) return;
    final aspect = _scaleStartH! / _scaleStartW!;
    final dx = details.delta.dx;
    var nextW = (widget.element.width + dx).clamp(80.0, widget.canvasSize.width * 0.95);
    var nextH = (nextW * aspect).clamp(48.0, widget.canvasSize.height * 0.95);
    if (nextH > widget.canvasSize.height * 0.95) {
      nextH = widget.canvasSize.height * 0.95;
      nextW = (nextH / aspect).clamp(80.0, widget.canvasSize.width * 0.95);
    }
    final scaleF = nextW / _scaleStartW!;
    final nextFont = (_scaleStartFont! * scaleF).clamp(10.0, 140.0);
    
    widget.onElementUpdated(widget.element.copyWith(
      width: nextW,
      height: nextH,
      fontSize: nextFont,
    ));
  }

  void _onResizeHandlePanEnd(DragEndDetails details) {
    _scaleStartW = null;
    _scaleStartH = null;
    _scaleStartFont = null;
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
        ? theme.colorScheme.secondary
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.45);
    final borderWidth = widget.isSelected ? 2.0 : 1.0;

    final body = Transform.rotate(
      angle: e.rotation,
      alignment: Alignment.center,
      child: Container(
        width: e.width,
        height: e.height,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: borderWidth),
          color: Colors.white.withValues(alpha: widget.isSelected ? 0.12 : 0.04),
        ),
        child: Opacity(
          opacity: e.opacity.clamp(0.0, 1.0),
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.center,
            child: TextArtLayerCore(element: e),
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
            child: body,
          ),
          if (widget.isSelected) ...[
            Positioned(
              top: -20,
              left: 0,
              child: _TextArtActionButton(
                icon: Icons.tune_rounded,
                tooltip: 'Settings',
                colorScheme: theme.colorScheme,
                onPressed: _openSettingsSheet,
              ),
            ),
            Positioned(
              top: -20,
              right: 0,
              child: _TextArtActionButton(
                icon: Icons.close_rounded,
                tooltip: 'Delete',
                colorScheme: theme.colorScheme,
                onPressed: widget.onDelete,
              ),
            ),
            Positioned(
              left: -10,
              bottom: -10,
              child: _TextArtCornerDragHandle(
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
              child: _TextArtCornerDragHandle(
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

class _TextArtActionButton extends StatelessWidget {
  const _TextArtActionButton({
    required this.icon,
    required this.tooltip,
    required this.colorScheme,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final ColorScheme colorScheme;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colorScheme.secondary,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon, size: 18, color: colorScheme.onSecondary),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _TextArtCornerDragHandle extends StatelessWidget {
  const _TextArtCornerDragHandle({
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
        color: colorScheme.secondary,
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
            child: Icon(icon, size: 20, color: colorScheme.onSecondary),
          ),
        ),
      ),
    );
  }
}

class _TextArtSettingsSheet extends StatefulWidget {
  const _TextArtSettingsSheet({
    required this.initial,
    required this.onDuplicate,
    this.onBeforeApply,
  });

  final CanvasTextArtElement initial;
  final ValueChanged<CanvasTextArtElement> onDuplicate;
  final VoidCallback? onBeforeApply;

  @override
  State<_TextArtSettingsSheet> createState() => _TextArtSettingsSheetState();
}

class _TextArtSettingsSheetState extends State<_TextArtSettingsSheet> {
  late double _opacity;
  late double _fontSize;
  late double _width;
  late double _height;

  @override
  void initState() {
    super.initState();
    final e = widget.initial;
    _opacity = e.opacity;
    _fontSize = e.fontSize;
    _width = e.width;
    _height = e.height;
  }

  CanvasTextArtElement _result() {
    return widget.initial.copyWith(
      opacity: _opacity.clamp(0.0, 1.0),
      fontSize: _fontSize,
      width: _width.clamp(60, 2000),
      height: _height.clamp(40, 2000),
    );
  }

  void _onDuplicatePressed() {
    widget.onDuplicate(_result());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxDim = MediaQuery.sizeOf(context).width * 0.95;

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
                'Text Art',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.initial.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: kTextArtTamilFontFamily,
                ),
              ),
              const SizedBox(height: 16),
              Text('Opacity', style: theme.textTheme.titleSmall),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _opacity.clamp(0.0, 1.0),
                      min: 0.05,
                      max: 1,
                      divisions: 19,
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
              Text('Font size', style: theme.textTheme.titleSmall),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _fontSize.clamp(10, 120),
                      min: 10,
                      max: 120,
                      divisions: 22,
                      label: _fontSize.round().toString(),
                      onChanged: (v) => setState(() => _fontSize = v),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      _fontSize.round().toString(),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              Text('Box width', style: theme.textTheme.titleSmall),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _width.clamp(80, maxDim),
                      min: 80,
                      max: maxDim,
                      label: _width.round().toString(),
                      onChanged: (v) => setState(() => _width = v),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      _width.round().toString(),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              Text('Box height', style: theme.textTheme.titleSmall),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      value: _height.clamp(48, maxDim),
                      min: 48,
                      max: maxDim,
                      label: _height.round().toString(),
                      onChanged: (v) => setState(() => _height = v),
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    child: Text(
                      _height.round().toString(),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _onDuplicatePressed,
                icon: const Icon(Icons.content_copy_rounded),
                label: const Text('Duplicate Text Art'),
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
