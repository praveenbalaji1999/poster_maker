import 'dart:typed_data';

import 'package:flutter/material.dart';

/// How the poster canvas area is filled behind layers.
enum PosterCanvasBackgroundMode { solid, image, template }

/// Built-in gradient / solid poster templates (no asset files required).
final Map<String, BoxDecoration> kPosterTemplateDecorations = {
  'studio': const BoxDecoration(
    color: Color(0xFFE8EAED),
  ),
  'paper': const BoxDecoration(
    color: Color(0xFFFFFBF7),
  ),
  'midnight': BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        const Color(0xFF1A1A2E),
        const Color(0xFF16213E),
        const Color(0xFF0F3460),
      ],
    ),
  ),
  'sunrise': BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        const Color(0xFFFFB199),
        const Color(0xFFFF6B6B),
        const Color(0xFFFF0844),
      ],
    ),
  ),
  'mint': BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFF89F7FE),
        const Color(0xFF66A6FF),
      ],
    ),
  ),
  'lavender': BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        const Color(0xFFE0C3FC),
        const Color(0xFF8EC5FC),
      ],
    ),
  ),
  'tamilGold': BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFFFFF8E7),
        const Color(0xFFFFE082),
        const Color(0xFFFFB300),
      ],
    ),
  ),
};

/// Accent used for the **selected** template tile border (matches each look).
const Map<String, Color> kPosterTemplateAccentColors = {
  'studio': Color(0xFF5F6368),
  'paper': Color(0xFFC4956A),
  'midnight': Color(0xFF90CAF9),
  'sunrise': Color(0xFFFF1744),
  'mint': Color(0xFF00ACC1),
  'lavender': Color(0xFF7C4DFF),
  'tamilGold': Color(0xFFE65100),
};

/// Metadata for template picker UI (id → user-facing label).
const List<({String id, String label})> kPosterTemplateList = [
  (id: 'studio', label: 'Studio'),
  (id: 'paper', label: 'Paper'),
  (id: 'midnight', label: 'Midnight'),
  (id: 'sunrise', label: 'Sunrise'),
  (id: 'mint', label: 'Mint'),
  (id: 'lavender', label: 'Lavender'),
  (id: 'tamilGold', label: 'Gold'),
];

/// Border color for template [id] when that template is selected; falls back to [fallback].
Color posterTemplateSelectionBorderColor(String id, Color fallback) {
  return kPosterTemplateAccentColors[id] ?? fallback;
}

String posterTemplateLabel(String id) {
  for (final t in kPosterTemplateList) {
    if (t.id == id) return t.label;
  }
  return 'Template';
}

class PosterCanvasBackground {
  const PosterCanvasBackground({
    required this.mode,
    this.solidColor = const Color(0xFFF5F5F7),
    this.imageBytes,
    this.templateId = 'studio',
    this.bundledTemplateLabel,
  });

  final PosterCanvasBackgroundMode mode;
  final Color solidColor;
  final Uint8List? imageBytes;
  final String templateId;
  /// When set, [describeSelection] treats [PosterCanvasBackgroundMode.image] as a bundled layout template.
  final String? bundledTemplateLabel;

  PosterCanvasBackground copyWith({
    PosterCanvasBackgroundMode? mode,
    Color? solidColor,
    Uint8List? imageBytes,
    String? templateId,
    String? bundledTemplateLabel,
    bool clearImageBytes = false,
    bool clearBundledTemplateLabel = false,
  }) {
    return PosterCanvasBackground(
      mode: mode ?? this.mode,
      solidColor: solidColor ?? this.solidColor,
      imageBytes: clearImageBytes ? null : (imageBytes ?? this.imageBytes),
      templateId: templateId ?? this.templateId,
      bundledTemplateLabel: clearBundledTemplateLabel
          ? null
          : (bundledTemplateLabel ?? this.bundledTemplateLabel),
    );
  }

  /// Short human-readable lines for UI (headline + detail).
  (String headline, String detail) describeSelection() {
    switch (mode) {
      case PosterCanvasBackgroundMode.solid:
        return (
          'Solid color',
          '${_hexRgb(solidColor)} is on the canvas',
        );
      case PosterCanvasBackgroundMode.image:
        final has = imageBytes != null && imageBytes!.isNotEmpty;
        final label = bundledTemplateLabel;
        if (label != null && has) {
          return (
            'Layout template',
            '$label — background and sample layers are on the canvas',
          );
        }
        return (
          'Gallery image',
          has
              ? 'Your gallery photo is on the canvas'
              : 'Pick a photo below — canvas uses solid fill until then',
        );
      case PosterCanvasBackgroundMode.template:
        return (
          'Poster template',
          '${posterTemplateLabel(templateId)} is on the canvas',
        );
    }
  }

  /// Resolves to a [BoxDecoration] for the canvas under all layers.
  BoxDecoration toDecoration() {
    switch (mode) {
      case PosterCanvasBackgroundMode.template:
        return kPosterTemplateDecorations[templateId] ??
            BoxDecoration(color: solidColor);
      case PosterCanvasBackgroundMode.image:
        final bytes = imageBytes;
        if (bytes != null && bytes.isNotEmpty) {
          return BoxDecoration(
            image: DecorationImage(
              image: MemoryImage(bytes),
              fit: BoxFit.cover,
            ),
          );
        }
        return BoxDecoration(color: solidColor);
      case PosterCanvasBackgroundMode.solid:
        return BoxDecoration(color: solidColor);
    }
  }
}

String _hexRgb(Color c) {
  final r = ((c.r * 255.0).round()).clamp(0, 255);
  final g = ((c.g * 255.0).round()).clamp(0, 255);
  final b = ((c.b * 255.0).round()).clamp(0, 255);
  final rr = r.toRadixString(16).padLeft(2, '0').toUpperCase();
  final gg = g.toRadixString(16).padLeft(2, '0').toUpperCase();
  final bb = b.toRadixString(16).padLeft(2, '0').toUpperCase();
  return '#$rr$gg$bb';
}
