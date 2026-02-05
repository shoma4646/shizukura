import 'package:flutter/material.dart';

/// 幽霊のドット絵データ
class GhostSprites {
  // 8x8 冷気（ColdSpot）
  // 0=透明, 1=明るい, 2=中間, 3=暗い
  static const List<List<int>> coldSpot = [
    [0, 0, 1, 1, 1, 1, 0, 0],
    [0, 1, 2, 2, 2, 2, 1, 0],
    [1, 2, 1, 2, 2, 1, 2, 1],
    [1, 2, 2, 2, 2, 2, 2, 1],
    [1, 2, 2, 2, 2, 2, 2, 1],
    [1, 2, 2, 2, 2, 2, 2, 1],
    [0, 1, 2, 1, 1, 2, 1, 0],
    [0, 0, 1, 0, 0, 1, 0, 0],
  ];

  // 10x10 浮遊霊（FloatingGhost）
  static const List<List<int>> floating = [
    [0, 0, 0, 1, 1, 1, 1, 0, 0, 0],
    [0, 0, 1, 2, 2, 2, 2, 1, 0, 0],
    [0, 1, 2, 2, 2, 2, 2, 2, 1, 0],
    [1, 2, 1, 1, 2, 2, 1, 1, 2, 1],
    [1, 2, 1, 3, 2, 2, 1, 3, 2, 1],
    [1, 2, 2, 2, 2, 2, 2, 2, 2, 1],
    [1, 2, 2, 1, 1, 1, 1, 2, 2, 1],
    [0, 1, 2, 2, 2, 2, 2, 2, 1, 0],
    [0, 1, 2, 1, 2, 2, 1, 2, 1, 0],
    [0, 0, 1, 0, 1, 1, 0, 1, 0, 0],
  ];

  // 12x12 怨霊（VengefulGhost）
  static const List<List<int>> vengeful = [
    [0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0],
    [0, 0, 0, 1, 2, 2, 2, 2, 1, 0, 0, 0],
    [0, 0, 1, 2, 2, 2, 2, 2, 2, 1, 0, 0],
    [0, 1, 2, 1, 1, 2, 2, 1, 1, 2, 1, 0],
    [0, 1, 2, 3, 1, 2, 2, 3, 1, 2, 1, 0],
    [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
    [1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 1],
    [1, 2, 1, 2, 2, 2, 2, 2, 2, 1, 2, 1],
    [0, 1, 2, 1, 1, 1, 1, 1, 1, 2, 1, 0],
    [0, 1, 2, 2, 2, 2, 2, 2, 2, 2, 1, 0],
    [0, 0, 1, 2, 1, 2, 2, 1, 2, 1, 0, 0],
    [0, 0, 0, 1, 0, 1, 1, 0, 1, 0, 0, 0],
  ];

  /// 冷気のパレット
  static List<Color> coldSpotPalette(Color baseColor) => [
    Colors.transparent,
    baseColor.withValues(alpha: 0.9),  // 明るい
    baseColor.withValues(alpha: 0.6),  // 中間
    baseColor.withValues(alpha: 0.3),  // 暗い
  ];

  /// 浮遊霊のパレット
  static List<Color> floatingPalette(Color baseColor) => [
    Colors.transparent,
    baseColor.withValues(alpha: 0.9),
    baseColor.withValues(alpha: 0.7),
    const Color(0xFF000000),  // 目
  ];

  /// 怨霊のパレット
  static List<Color> vengefulPalette(Color baseColor) => [
    Colors.transparent,
    baseColor.withValues(alpha: 0.95),
    baseColor.withValues(alpha: 0.75),
    const Color(0xFF000000),  // 目
  ];
}
