import 'package:flutter/foundation.dart';

/// Identifies one drawable layer on the poster canvas.
enum CanvasLayerKind { text, sticker, image, textArt }

@immutable
class CanvasLayerRef {
  const CanvasLayerRef(this.kind, this.id);

  const CanvasLayerRef.text(String id) : this(CanvasLayerKind.text, id);
  const CanvasLayerRef.sticker(String id) : this(CanvasLayerKind.sticker, id);
  const CanvasLayerRef.image(String id) : this(CanvasLayerKind.image, id);
  const CanvasLayerRef.textArt(String id) : this(CanvasLayerKind.textArt, id);

  final CanvasLayerKind kind;
  final String id;

  String get _key => '${kind.name}:$id';

  @override
  bool operator ==(Object other) {
    return other is CanvasLayerRef && other._key == _key;
  }

  @override
  int get hashCode => _key.hashCode;
}
