import 'package:flutter/material.dart';

/// A text layer on the poster canvas with explicit styling (Tamil-safe via [fontFamilyKey] + Google Fonts).
class CanvasTextElement {
  const CanvasTextElement({
    required this.id,
    required this.text,
    required this.position,
    this.fontSize = 24,
    this.color = const Color(0xFF1A1A1A),
    this.shadowEnabled = false,
    this.shadowColor = const Color(0x66000000),
    this.shadowBlur = 6,
    this.shadowOffset = const Offset(2, 3),
    this.strokeEnabled = false,
    this.strokeColor = Colors.white,
    this.strokeWidth = 2,
    this.fontFamilyKey = CanvasTextElement.defaultTamilFontKey,
  });

  /// Default: Noto Sans Tamil (Google Fonts) — full Tamil glyph coverage.
  static const String defaultTamilFontKey = 'notoSansTamil';

  final String id;
  final String text;
  final Offset position;
  final double fontSize;
  final Color color;
  final bool shadowEnabled;
  final Color shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;
  final bool strokeEnabled;
  final Color strokeColor;
  final double strokeWidth;
  final String fontFamilyKey;

  CanvasTextElement copyWith({
    String? id,
    String? text,
    Offset? position,
    double? fontSize,
    Color? color,
    bool? shadowEnabled,
    Color? shadowColor,
    double? shadowBlur,
    Offset? shadowOffset,
    bool? strokeEnabled,
    Color? strokeColor,
    double? strokeWidth,
    String? fontFamilyKey,
  }) {
    return CanvasTextElement(
      id: id ?? this.id,
      text: text ?? this.text,
      position: position ?? this.position,
      fontSize: fontSize ?? this.fontSize,
      color: color ?? this.color,
      shadowEnabled: shadowEnabled ?? this.shadowEnabled,
      shadowColor: shadowColor ?? this.shadowColor,
      shadowBlur: shadowBlur ?? this.shadowBlur,
      shadowOffset: shadowOffset ?? this.shadowOffset,
      strokeEnabled: strokeEnabled ?? this.strokeEnabled,
      strokeColor: strokeColor ?? this.strokeColor,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      fontFamilyKey: fontFamilyKey ?? this.fontFamilyKey,
    );
  }
}
