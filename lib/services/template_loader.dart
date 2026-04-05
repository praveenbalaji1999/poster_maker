import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/canvas_layer_ref.dart';
import '../models/canvas_sticker_element.dart';
import '../models/canvas_text_element.dart';
import '../models/poster_canvas_background.dart';

/// ## Template folder layout
///
/// Each template lives under **`assets/templates/<folder>/`** with:
///
/// - **`manifest.json`** — describes background image, sample texts, sample stickers,
///   and optional z-order.
/// - **Image files** referenced from the manifest (typically `background.png` and any
///   sticker PNGs in the same folder).
///
/// The app discovers templates by scanning **`AssetManifest.json`** for keys ending in
/// **`/manifest.json`** under `assets/templates/`.
///
/// ## `manifest.json` schema
///
/// | Field | Type | Description |
/// |-------|------|-------------|
/// | `id` | string | Stable id (should match folder name). |
/// | `label` | string | Shown in the picker. |
/// | `version` | int? | Optional, for future migrations. |
/// | `background` | string | **Relative** path next to the manifest (e.g. `background.png`) **or** full `assets/...` path. |
/// | `texts` | array | Sample text layers (see below). |
/// | `stickers` | array | Sample stickers using **asset** images (see below). |
/// | `layerOrder` | array? | Draw order: first = back. Entries: `{ "kind": "text"\|"sticker", "index": n }`. If omitted, all texts then all stickers. |
///
/// **Text entry:** `text`, `position` `{dx,dy}`, optional `fontSize`, `color` (`#RRGGBB` / `#AARRGGBB`),
/// `fontFamilyKey` (`notoSansTamil`, `notoSerifTamil`, `muktaMalar`), optional shadow/stroke fields
/// matching [CanvasTextElement].
///
/// **Sticker entry:** `asset` (relative or full `assets/...`), `position`, optional `width`, `height`,
/// `rotation` (radians), `opacity`, `label`.
class PosterTemplateManifest {
  PosterTemplateManifest({
    required this.id,
    required this.label,
    required this.manifestAssetPath,
    required this.resolvedBackgroundAssetPath,
    required this.textSpecs,
    required this.stickerSpecs,
    required this.layerOrderSpecs,
  });

  final String id;
  final String label;
  /// Bundle path of this manifest, e.g. `assets/templates/tamil_welcome/manifest.json`.
  final String manifestAssetPath;
  /// Fully resolved asset path for the background image.
  final String resolvedBackgroundAssetPath;
  final List<TemplateTextSpec> textSpecs;
  final List<TemplateStickerSpec> stickerSpecs;
  final List<TemplateLayerOrderEntry> layerOrderSpecs;

  /// Directory containing `manifest.json` (no trailing slash).
  String get templateAssetDir {
    final i = manifestAssetPath.lastIndexOf('/');
    return manifestAssetPath.substring(0, i);
  }

  static PosterTemplateManifest parse(
    String json,
    String manifestAssetPath,
  ) {
    final obj = jsonDecode(json) as Map<String, dynamic>;
    final id = obj['id'] as String? ?? 'template';
    final label = obj['label'] as String? ?? id;
    final bgRaw = obj['background'] as String? ?? 'background.png';
    final dir = manifestAssetPath.contains('/')
        ? manifestAssetPath.substring(0, manifestAssetPath.lastIndexOf('/'))
        : 'assets/templates';

    final resolvedBg = TemplateLoader.resolveAssetPath(dir, bgRaw);

    final texts = <TemplateTextSpec>[];
    final textList = obj['texts'];
    if (textList is List) {
      for (final item in textList) {
        if (item is Map<String, dynamic>) {
          texts.add(TemplateTextSpec.fromJson(item));
        }
      }
    }

    final stickers = <TemplateStickerSpec>[];
    final stickerList = obj['stickers'];
    if (stickerList is List) {
      for (final item in stickerList) {
        if (item is Map<String, dynamic>) {
          stickers.add(TemplateStickerSpec.fromJson(item));
        }
      }
    }

    final order = <TemplateLayerOrderEntry>[];
    final orderRaw = obj['layerOrder'];
    if (orderRaw is List) {
      for (final item in orderRaw) {
        if (item is Map<String, dynamic>) {
          order.add(TemplateLayerOrderEntry.fromJson(item));
        }
      }
    }

    return PosterTemplateManifest(
      id: id,
      label: label,
      manifestAssetPath: manifestAssetPath,
      resolvedBackgroundAssetPath: resolvedBg,
      textSpecs: texts,
      stickerSpecs: stickers,
      layerOrderSpecs: order,
    );
  }
}

class TemplateTextSpec {
  TemplateTextSpec({
    required this.text,
    required this.position,
    this.fontSize = 24,
    this.color = const Color(0xFF1A1A1A),
    this.fontFamilyKey = CanvasTextElement.defaultTamilFontKey,
    this.shadowEnabled = false,
    this.shadowColor = const Color(0x66000000),
    this.shadowBlur = 6,
    this.shadowOffset = const Offset(2, 3),
    this.strokeEnabled = false,
    this.strokeColor = Colors.white,
    this.strokeWidth = 2,
  });

  final String text;
  final Offset position;
  final double fontSize;
  final Color color;
  final String fontFamilyKey;
  final bool shadowEnabled;
  final Color shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;
  final bool strokeEnabled;
  final Color strokeColor;
  final double strokeWidth;

  static TemplateTextSpec fromJson(Map<String, dynamic> json) {
    final pos = json['position'];
    return TemplateTextSpec(
      text: json['text'] as String? ?? '',
      position: TemplateLoader.readTemplateOffset(pos),
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 24,
      color: TemplateLoader.parseColor(json['color'] as String?),
      fontFamilyKey:
          json['fontFamilyKey'] as String? ?? CanvasTextElement.defaultTamilFontKey,
      shadowEnabled: json['shadowEnabled'] as bool? ?? false,
      shadowColor: TemplateLoader.parseColor(json['shadowColor'] as String?),
      shadowBlur: (json['shadowBlur'] as num?)?.toDouble() ?? 6,
      shadowOffset: TemplateLoader.readTemplateOffset(
        json['shadowOffset'],
        fallback: const Offset(2, 3),
      ),
      strokeEnabled: json['strokeEnabled'] as bool? ?? false,
      strokeColor: TemplateLoader.parseColor(json['strokeColor'] as String?),
      strokeWidth: (json['strokeWidth'] as num?)?.toDouble() ?? 2,
    );
  }
}

class TemplateStickerSpec {
  TemplateStickerSpec({
    required this.assetRef,
    required this.position,
    this.label = 'Sticker',
    this.width = 120,
    this.height = 120,
    this.rotation = 0,
    this.opacity = 1,
  });

  final String assetRef;
  final Offset position;
  final String label;
  final double width;
  final double height;
  final double rotation;
  final double opacity;

  static TemplateStickerSpec fromJson(Map<String, dynamic> json) {
    final pos = json['position'];
    return TemplateStickerSpec(
      assetRef: json['asset'] as String? ?? '',
      position: TemplateLoader.readTemplateOffset(pos),
      label: json['label'] as String? ?? 'Sticker',
      width: (json['width'] as num?)?.toDouble() ?? 120,
      height: (json['height'] as num?)?.toDouble() ?? 120,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0,
      opacity: (json['opacity'] as num?)?.toDouble() ?? 1,
    );
  }
}

class TemplateLayerOrderEntry {
  TemplateLayerOrderEntry({required this.kind, required this.index});

  final CanvasLayerKind kind;
  final int index;

  static TemplateLayerOrderEntry fromJson(Map<String, dynamic> json) {
    final k = json['kind'] as String? ?? 'text';
    final kind = switch (k) {
      'sticker' => CanvasLayerKind.sticker,
      'image' => CanvasLayerKind.image,
      'textArt' => CanvasLayerKind.textArt,
      _ => CanvasLayerKind.text,
    };
    return TemplateLayerOrderEntry(
      kind: kind,
      index: (json['index'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Result of loading a [PosterTemplateManifest] into concrete canvas models.
class TemplateApplyResult {
  TemplateApplyResult({
    required this.templateId,
    required this.templateLabel,
    required this.backgroundBytes,
    required this.textElements,
    required this.stickerElements,
    required this.layerOrder,
  });

  final String templateId;
  final String templateLabel;
  final Uint8List backgroundBytes;
  final List<CanvasTextElement> textElements;
  final List<CanvasStickerElement> stickerElements;
  final List<CanvasLayerRef> layerOrder;

  /// Background as a full-bleed image (same as picking from gallery).
  PosterCanvasBackground toPosterBackground() {
    return PosterCanvasBackground(
      mode: PosterCanvasBackgroundMode.image,
      imageBytes: backgroundBytes,
      bundledTemplateLabel: templateLabel,
    );
  }
}

/// Discovers and materializes bundled poster templates from **`assets/templates/`**.
class TemplateLoader {
  TemplateLoader._();

  static Offset readTemplateOffset(dynamic raw, {Offset fallback = Offset.zero}) {
    if (raw is Map<String, dynamic>) {
      final dx = (raw['dx'] as num?)?.toDouble() ?? 0;
      final dy = (raw['dy'] as num?)?.toDouble() ?? 0;
      return Offset(dx, dy);
    }
    return fallback;
  }

  /// Lists every `assets/templates/*/manifest.json` from the asset manifest, parses it,
  /// and returns valid [PosterTemplateManifest]s (invalid JSON is skipped).
  static Future<List<PosterTemplateManifest>> discoverTemplates(
    AssetBundle bundle,
  ) async {
    final raw = await bundle.loadString('AssetManifest.json');
    final map = Map<String, dynamic>.from(jsonDecode(raw) as Map<String, dynamic>);
    final paths = map.keys
        .where(
          (k) =>
              k.startsWith('assets/templates/') &&
              k.endsWith('/manifest.json'),
        )
        .toList()
      ..sort();

    final out = <PosterTemplateManifest>[];
    for (final path in paths) {
      try {
        final json = await bundle.loadString(path);
        out.add(PosterTemplateManifest.parse(json, path));
      } catch (e, st) {
        debugPrint('TemplateLoader: skip $path — $e\n$st');
      }
    }
    return out;
  }

  /// Loads image bytes and builds layers with fresh ids. Throws if an asset is missing.
  static Future<TemplateApplyResult> materialize(
    PosterTemplateManifest manifest, {
    AssetBundle? bundle,
    int Function()? uniqueSuffix,
  }) async {
    final b = bundle ?? rootBundle;
    final suffix = uniqueSuffix?.call() ?? DateTime.now().microsecondsSinceEpoch;

    final bgData = await b.load(manifest.resolvedBackgroundAssetPath);
    final bgBytes = bgData.buffer.asUint8List();

    final texts = <CanvasTextElement>[];
    for (var i = 0; i < manifest.textSpecs.length; i++) {
      final s = manifest.textSpecs[i];
      texts.add(
        CanvasTextElement(
          id: 'text_${manifest.id}_${suffix}_$i',
          text: s.text,
          position: s.position,
          fontSize: s.fontSize,
          color: s.color,
          shadowEnabled: s.shadowEnabled,
          shadowColor: s.shadowColor,
          shadowBlur: s.shadowBlur,
          shadowOffset: s.shadowOffset,
          strokeEnabled: s.strokeEnabled,
          strokeColor: s.strokeColor,
          strokeWidth: s.strokeWidth,
          fontFamilyKey: s.fontFamilyKey,
        ),
      );
    }

    final stickers = <CanvasStickerElement>[];
    for (var i = 0; i < manifest.stickerSpecs.length; i++) {
      final s = manifest.stickerSpecs[i];
      if (s.assetRef.isEmpty) {
        throw FormatException('Sticker entry $i missing "asset"');
      }
      final path = resolveAssetPath(manifest.templateAssetDir, s.assetRef);
      await b.load(path);
      stickers.add(
        CanvasStickerElement(
          id: 'sticker_${manifest.id}_${suffix}_$i',
          position: s.position,
          sourceType: StickerSourceType.asset,
          assetPath: path,
          label: s.label,
          width: s.width,
          height: s.height,
          rotation: s.rotation,
          opacity: s.opacity.clamp(0.0, 1.0),
        ),
      );
    }

    final layerOrder = _buildLayerOrder(
      manifest.layerOrderSpecs,
      texts,
      stickers,
    );

    return TemplateApplyResult(
      templateId: manifest.id,
      templateLabel: manifest.label,
      backgroundBytes: bgBytes,
      textElements: texts,
      stickerElements: stickers,
      layerOrder: layerOrder,
    );
  }

  static List<CanvasLayerRef> _buildLayerOrder(
    List<TemplateLayerOrderEntry> spec,
    List<CanvasTextElement> texts,
    List<CanvasStickerElement> stickers,
  ) {
    if (spec.isEmpty) {
      final o = <CanvasLayerRef>[];
      for (final t in texts) {
        o.add(CanvasLayerRef.text(t.id));
      }
      for (final s in stickers) {
        o.add(CanvasLayerRef.sticker(s.id));
      }
      return o;
    }

    final o = <CanvasLayerRef>[];
    for (final e in spec) {
      switch (e.kind) {
        case CanvasLayerKind.text:
          if (e.index >= 0 && e.index < texts.length) {
            o.add(CanvasLayerRef.text(texts[e.index].id));
          }
        case CanvasLayerKind.sticker:
          if (e.index >= 0 && e.index < stickers.length) {
            o.add(CanvasLayerRef.sticker(stickers[e.index].id));
          }
        case CanvasLayerKind.image:
          break;
        case CanvasLayerKind.textArt:
          break;
      }
    }

    for (final t in texts) {
      if (!o.any((r) => r.kind == CanvasLayerKind.text && r.id == t.id)) {
        o.add(CanvasLayerRef.text(t.id));
      }
    }
    for (final s in stickers) {
      if (!o.any((r) => r.kind == CanvasLayerKind.sticker && r.id == s.id)) {
        o.add(CanvasLayerRef.sticker(s.id));
      }
    }
    return o;
  }

  /// [dir] is the template directory (parent of manifest). [ref] is either a full
  /// `assets/...` path or a file name relative to the template folder.
  static String resolveAssetPath(String dir, String ref) {
    final t = ref.trim();
    if (t.startsWith('assets/')) return t;
    if (t.startsWith('/')) {
      return t.substring(1);
    }
    return '$dir/$t'.replaceAll(RegExp(r'//+'), '/');
  }

  static Color parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return const Color(0xFF1A1A1A);
    var s = hex.trim().replaceFirst('#', '');
    if (s.length == 6) {
      final v = int.tryParse(s, radix: 16);
      if (v != null) return Color(0xFF000000 | v);
    }
    if (s.length == 8) {
      final v = int.tryParse(s, radix: 16);
      if (v != null) return Color(v);
    }
    return const Color(0xFF1A1A1A);
  }
}
