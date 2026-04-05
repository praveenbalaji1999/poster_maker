import 'dart:typed_data';

import 'package:flutter/material.dart';

enum StickerSourceType { asset, memory }

/// A sticker layer placed on the poster canvas.
class CanvasStickerElement {
  const CanvasStickerElement({
    required this.id,
    required this.position,
    required this.sourceType,
    this.assetPath,
    this.memoryBytes,
    this.label = 'Sticker',
    this.width = 120,
    this.height = 120,
    this.rotation = 0,
    this.opacity = 1,
  }) : assert(
          (sourceType == StickerSourceType.asset && assetPath != null) ||
              (sourceType == StickerSourceType.memory && memoryBytes != null),
          'Sticker source does not match provided data.',
        );

  final String id;
  final Offset position;
  final StickerSourceType sourceType;
  final String? assetPath;
  final Uint8List? memoryBytes;
  final String label;
  final double width;
  final double height;
  final double rotation;
  final double opacity;

  ImageProvider<Object> imageProvider() {
    switch (sourceType) {
      case StickerSourceType.asset:
        return AssetImage(assetPath!);
      case StickerSourceType.memory:
        return MemoryImage(memoryBytes!);
    }
  }

  CanvasStickerElement copyWith({
    String? id,
    Offset? position,
    StickerSourceType? sourceType,
    Object? assetPath = _sentinel,
    Object? memoryBytes = _sentinel,
    String? label,
    double? width,
    double? height,
    double? rotation,
    double? opacity,
  }) {
    return CanvasStickerElement(
      id: id ?? this.id,
      position: position ?? this.position,
      sourceType: sourceType ?? this.sourceType,
      assetPath: identical(assetPath, _sentinel) ? this.assetPath : assetPath as String?,
      memoryBytes: identical(memoryBytes, _sentinel)
          ? this.memoryBytes
          : memoryBytes as Uint8List?,
      label: label ?? this.label,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      opacity: opacity ?? this.opacity,
    );
  }
}

const Object _sentinel = Object();
