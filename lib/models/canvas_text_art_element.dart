import 'package:flutter/material.dart';

/// Visual preset for [CanvasTextArtElement] (gradient, effects, etc.).
enum TextArtVisualStyle {
  gradient,
  outline,
  shadow,
  glow,
  threeD,
  stroke,
}

extension TextArtVisualStyleLabel on TextArtVisualStyle {
  String get shortLabel => switch (this) {
        TextArtVisualStyle.gradient => 'Gradient',
        TextArtVisualStyle.outline => 'Outline',
        TextArtVisualStyle.shadow => 'Shadow',
        TextArtVisualStyle.glow => 'Glow',
        TextArtVisualStyle.threeD => '3D',
        TextArtVisualStyle.stroke => 'Stroke',
      };
}

/// Bundled Tamil font declared in [pubspec.yaml] (`NotoSansTamilTextArt`).
const String kTextArtTamilFontFamily = 'NotoSansTamilTextArt';

/// Decorative text layer: gradient / outline / shadow / glow / 3D / stroke using
/// the bundled Noto Sans Tamil font.
class CanvasTextArtElement {
  const CanvasTextArtElement({
    required this.id,
    required this.text,
    required this.position,
    this.width = 300,
    this.height = 120,
    this.rotation = 0,
    this.opacity = 1,
    this.fontSize = 32,
    this.style = TextArtVisualStyle.gradient,
    this.gradientStart = const Color(0xFFFF6B6B),
    this.gradientEnd = const Color(0xFF4ECDC4),
    this.fillColor = const Color(0xFF1A1A1A),
    this.outlineColor = Colors.white,
    this.strokeWidth = 3,
    this.shadowColor = const Color(0x80000000),
    this.shadowBlur = 10,
    this.shadowOffset = const Offset(4, 4),
    this.glowColor = const Color(0xFF00E5FF),
    this.glowBlur = 16,
    this.threeDDepthColor = const Color(0xFF424242),
    this.threeDOffset = const Offset(3, 3),
    this.threeDSteps = 5,
  });

  final String id;
  final String text;
  final Offset position;
  final double width;
  final double height;
  final double rotation;
  final double opacity;
  final double fontSize;
  final TextArtVisualStyle style;
  final Color gradientStart;
  final Color gradientEnd;
  final Color fillColor;
  final Color outlineColor;
  final double strokeWidth;
  final Color shadowColor;
  final double shadowBlur;
  final Offset shadowOffset;
  final Color glowColor;
  final double glowBlur;
  final Color threeDDepthColor;
  final Offset threeDOffset;
  final int threeDSteps;

  CanvasTextArtElement copyWith({
    String? id,
    String? text,
    Offset? position,
    double? width,
    double? height,
    double? rotation,
    double? opacity,
    double? fontSize,
    TextArtVisualStyle? style,
    Color? gradientStart,
    Color? gradientEnd,
    Color? fillColor,
    Color? outlineColor,
    double? strokeWidth,
    Color? shadowColor,
    double? shadowBlur,
    Offset? shadowOffset,
    Color? glowColor,
    double? glowBlur,
    Color? threeDDepthColor,
    Offset? threeDOffset,
    int? threeDSteps,
  }) {
    return CanvasTextArtElement(
      id: id ?? this.id,
      text: text ?? this.text,
      position: position ?? this.position,
      width: width ?? this.width,
      height: height ?? this.height,
      rotation: rotation ?? this.rotation,
      opacity: opacity ?? this.opacity,
      fontSize: fontSize ?? this.fontSize,
      style: style ?? this.style,
      gradientStart: gradientStart ?? this.gradientStart,
      gradientEnd: gradientEnd ?? this.gradientEnd,
      fillColor: fillColor ?? this.fillColor,
      outlineColor: outlineColor ?? this.outlineColor,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      shadowColor: shadowColor ?? this.shadowColor,
      shadowBlur: shadowBlur ?? this.shadowBlur,
      shadowOffset: shadowOffset ?? this.shadowOffset,
      glowColor: glowColor ?? this.glowColor,
      glowBlur: glowBlur ?? this.glowBlur,
      threeDDepthColor: threeDDepthColor ?? this.threeDDepthColor,
      threeDOffset: threeDOffset ?? this.threeDOffset,
      threeDSteps: threeDSteps ?? this.threeDSteps,
    );
  }
}
