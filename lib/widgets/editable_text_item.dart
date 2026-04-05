import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/canvas_text_element.dart';

/// Tamil-capable families served via [google_fonts] (runtime fetch + cache).
const List<({String key, String label})> kTamilGoogleFontChoices = [
  (key: 'notoSansTamil', label: 'Noto Sans Tamil'),
  (key: 'notoSerifTamil', label: 'Noto Serif Tamil'),
  (key: 'muktaMalar', label: 'Mukta Malar'),
];

/// Builds a [TextStyle] using Google Fonts. Fonts are **loaded on first use** by the
/// `google_fonts` package (network on first glyph draw, then cached in app storage).
TextStyle tamilGoogleFontStyle({
  required String fontFamilyKey,
  required double fontSize,
  required Color color,
  List<Shadow>? shadows,
  FontWeight fontWeight = FontWeight.w600,
}) {
  switch (fontFamilyKey) {
    case 'notoSerifTamil':
      return GoogleFonts.notoSerifTamil(
        fontSize: fontSize,
        color: color,
        shadows: shadows,
        fontWeight: fontWeight,
      );
    case 'muktaMalar':
      return GoogleFonts.muktaMalar(
        fontSize: fontSize,
        color: color,
        shadows: shadows,
        fontWeight: fontWeight,
      );
    case 'notoSansTamil':
    default:
      return GoogleFonts.notoSansTamil(
        fontSize: fontSize,
        color: color,
        shadows: shadows,
        fontWeight: fontWeight,
      );
  }
}

/// Draggable canvas text with tap-to-edit (content, size, color, shadow, stroke, Tamil font).
class EditableTextItem extends StatefulWidget {
  const EditableTextItem({
    super.key,
    required this.element,
    required this.canvasSize,
    required this.isSelected,
    required this.onSelected,
    required this.onDelete,
    required this.onPositionChanged,
    required this.onElementUpdated,
    this.onTransformGestureStarted,
    this.onPropertiesEditCommitted,
  });

  final CanvasTextElement element;
  final Size canvasSize;
  final bool isSelected;
  final VoidCallback onSelected;
  final VoidCallback onDelete;
  final ValueChanged<Offset> onPositionChanged;
  final ValueChanged<CanvasTextElement> onElementUpdated;
  /// Called once when the user starts dragging this text (undo records pre-drag state).
  final VoidCallback? onTransformGestureStarted;
  /// Called when the style sheet **Apply** is pressed (before pop / commit).
  final VoidCallback? onPropertiesEditCommitted;

  @override
  State<EditableTextItem> createState() => _EditableTextItemState();
}

class _EditableTextItemState extends State<EditableTextItem> {
  final GlobalKey _measureKey = GlobalKey();

  Offset _clampToCanvas(Offset topLeft) {
    final box = _measureKey.currentContext?.findRenderObject() as RenderBox?;
    final w = (box != null && box.hasSize) ? box.size.width : 88.0;
    final h = (box != null && box.hasSize) ? box.size.height : 40.0;
    final maxX = math.max(0.0, widget.canvasSize.width - w);
    final maxY = math.max(0.0, widget.canvasSize.height - h);
    return Offset(
      topLeft.dx.clamp(0.0, maxX),
      topLeft.dy.clamp(0.0, maxY),
    );
  }

  Future<void> _openStyleEditor() async {
    final updated = await showModalBottomSheet<CanvasTextElement>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _TextStyleEditorSheet(
        initial: widget.element,
        onBeforeApply: widget.onPropertiesEditCommitted,
      ),
    );
    if (!mounted || updated == null) return;
    widget.onElementUpdated(
      updated.copyWith(position: widget.element.position),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = widget.element;

    final shadows = e.shadowEnabled
        ? [
            Shadow(
              color: e.shadowColor,
              offset: e.shadowOffset,
              blurRadius: e.shadowBlur,
            ),
          ]
        : null;

    final fillStyle = tamilGoogleFontStyle(
      fontFamilyKey: e.fontFamilyKey,
      fontSize: e.fontSize,
      color: e.color,
      shadows: shadows,
    );

    final textWidget = e.strokeEnabled
        ? _StrokedText(
            text: e.text,
            fillStyle: fillStyle,
            strokeColor: e.strokeColor,
            strokeWidth: e.strokeWidth,
          )
        : Text(e.text, style: fillStyle);

    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          widget.onSelected();
          _openStyleEditor();
        },
        onPanStart: (_) {
          widget.onTransformGestureStarted?.call();
          widget.onSelected();
        },
        onPanUpdate: (details) {
          final next = widget.element.position + details.delta;
          widget.onPositionChanged(_clampToCanvas(next));
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: DecoratedBox(
                key: _measureKey,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: widget.isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.primary.withValues(alpha: 0.4),
                    width: widget.isSelected ? 2.0 : 1.0,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: textWidget,
                ),
              ),
            ),
            if (widget.isSelected)
              Positioned(
                top: 0,
                right: 0,
                child: Material(
                  color: theme.colorScheme.error,
                  shape: const CircleBorder(),
                  elevation: 2,
                  child: IconButton(
                    onPressed: widget.onDelete,
                    tooltip: 'Delete text',
                    icon: Icon(Icons.close_rounded,
                        size: 16, color: theme.colorScheme.onError),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StrokedText extends StatelessWidget {
  const _StrokedText({
    required this.text,
    required this.fillStyle,
    required this.strokeColor,
    required this.strokeWidth,
  });

  final String text;
  final TextStyle fillStyle;
  final Color strokeColor;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: fillStyle.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..color = strokeColor,
            color: null,
            shadows: const [],
          ),
        ),
        Text(
          text,
          textAlign: TextAlign.center,
          style: fillStyle,
        ),
      ],
    );
  }
}

class _TextStyleEditorSheet extends StatefulWidget {
  const _TextStyleEditorSheet({
    required this.initial,
    this.onBeforeApply,
  });

  final CanvasTextElement initial;
  final VoidCallback? onBeforeApply;

  @override
  State<_TextStyleEditorSheet> createState() => _TextStyleEditorSheetState();
}

class _TextStyleEditorSheetState extends State<_TextStyleEditorSheet> {
  late final TextEditingController _textCtrl;
  late double _fontSize;
  late Color _color;
  late bool _shadowEnabled;
  late Color _shadowColor;
  late double _shadowBlur;
  late Offset _shadowOffset;
  late bool _strokeEnabled;
  late Color _strokeColor;
  late double _strokeWidth;
  late String _fontKey;

  @override
  void initState() {
    super.initState();
    final e = widget.initial;
    _textCtrl = TextEditingController(text: e.text);
    _fontSize = e.fontSize;
    _color = e.color;
    _shadowEnabled = e.shadowEnabled;
    _shadowColor = e.shadowColor;
    _shadowBlur = e.shadowBlur;
    _shadowOffset = e.shadowOffset;
    _strokeEnabled = e.strokeEnabled;
    _strokeColor = e.strokeColor;
    _strokeWidth = e.strokeWidth;
    _fontKey = e.fontFamilyKey;
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  CanvasTextElement _buildResult() {
    return widget.initial.copyWith(
      text: _textCtrl.text,
      fontSize: _fontSize,
      color: _color,
      shadowEnabled: _shadowEnabled,
      shadowColor: _shadowColor,
      shadowBlur: _shadowBlur,
      shadowOffset: _shadowOffset,
      strokeEnabled: _strokeEnabled,
      strokeColor: _strokeColor,
      strokeWidth: _strokeWidth,
      fontFamilyKey: _fontKey,
    );
  }

  Future<void> _pickColor({
    required String title,
    required Color current,
    required void Function(Color) onChanged,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        Color picker = current;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text(title),
              content: SingleChildScrollView(
                child: ColorPicker(
                  pickerColor: picker,
                  onColorChanged: (c) {
                    setDialogState(() => picker = c);
                    onChanged(c);
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Edit text',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _textCtrl,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Content',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                style: tamilGoogleFontStyle(
                  fontFamilyKey: _fontKey,
                  fontSize: 18,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              Text('Font', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              InputDecorator(
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _fontKey,
                    items: [
                      for (final f in kTamilGoogleFontChoices)
                        DropdownMenuItem(
                          value: f.key,
                          child: Text(f.label),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _fontKey = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('Size', style: theme.textTheme.titleSmall),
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
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Text color'),
                trailing: CircleAvatar(backgroundColor: _color, radius: 16),
                onTap: () => _pickColor(
                  title: 'Text color',
                  current: _color,
                  onChanged: (c) => setState(() => _color = c),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Shadow'),
                value: _shadowEnabled,
                onChanged: (v) => setState(() => _shadowEnabled = v),
              ),
              if (_shadowEnabled) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Shadow color'),
                  trailing: CircleAvatar(
                    backgroundColor: _shadowColor,
                    radius: 16,
                  ),
                  onTap: () => _pickColor(
                    title: 'Shadow color',
                    current: _shadowColor,
                    onChanged: (c) => setState(() => _shadowColor = c),
                  ),
                ),
                Row(
                  children: [
                    const Text('Blur'),
                    Expanded(
                      child: Slider(
                        value: _shadowBlur.clamp(0, 32),
                        max: 32,
                        label: _shadowBlur.toStringAsFixed(0),
                        onChanged: (v) => setState(() => _shadowBlur = v),
                      ),
                    ),
                  ],
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Stroke (outline)'),
                value: _strokeEnabled,
                onChanged: (v) => setState(() => _strokeEnabled = v),
              ),
              if (_strokeEnabled) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Stroke color'),
                  trailing: CircleAvatar(
                    backgroundColor: _strokeColor,
                    radius: 16,
                  ),
                  onTap: () => _pickColor(
                    title: 'Stroke color',
                    current: _strokeColor,
                    onChanged: (c) => setState(() => _strokeColor = c),
                  ),
                ),
                Row(
                  children: [
                    const Text('Width'),
                    Expanded(
                      child: Slider(
                        value: _strokeWidth.clamp(0.5, 12),
                        min: 0.5,
                        max: 12,
                        divisions: 23,
                        label: _strokeWidth.toStringAsFixed(1),
                        onChanged: (v) => setState(() => _strokeWidth = v),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  widget.onBeforeApply?.call();
                  Navigator.of(context).pop(_buildResult());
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
