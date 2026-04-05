import 'dart:typed_data';

import 'package:flutter/material.dart';

/// A gallery-imported image on the poster canvas (bytes in memory via [image_picker]).
class CanvasImageElement {
  const CanvasImageElement({
    required this.id,
    required this.bytes,
    required this.position,
    this.label = 'Picture',
    this.width = 160,
    this.height = 160,
    this.rotation = 0,
    this.opacity = 1,
  });

  final String id;
  final Uint8List bytes;
  final Offset position;
  final String label;
  final double width;
  final double height;
  final double rotation;
  final double opacity;

  ImageProvider<Object> imageProvider() => MemoryImage(bytes);

  CanvasImageElement copyWith({
    String? id,
    Uint8List? bytes,
    Offset? position,
    String? label,
    double? width,
    double? height,
    double? rotation,
    double? opacity,
  }) {
    return CanvasImageElement(
      id: id ?? this.id,
      bytes: bytes ?? this.bytes,
      position: position ?? this.position,
      label: label ?? this.label,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      opacity: opacity ?? this.opacity,
    );
  }
}
