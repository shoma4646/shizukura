import 'package:flutter/material.dart';

/// 侵入者のドット絵データ
class IntruderSprites {
  // 8x8 学生（基本）
  // 0=透明, 1=輪郭, 2=肌, 3=服, 4=髪
  static const List<List<int>> student = [
    [0, 0, 4, 4, 4, 4, 0, 0],
    [0, 4, 4, 4, 4, 4, 4, 0],
    [0, 4, 2, 4, 4, 2, 4, 0],
    [0, 0, 2, 2, 2, 2, 0, 0],
    [0, 0, 2, 1, 1, 2, 0, 0],
    [0, 3, 3, 3, 3, 3, 3, 0],
    [0, 3, 3, 3, 3, 3, 3, 0],
    [0, 0, 1, 0, 0, 1, 0, 0],
  ];

  // 8x8 怯えてる学生
  static const List<List<int>> studentScared = [
    [0, 0, 4, 4, 4, 4, 0, 0],
    [0, 4, 4, 4, 4, 4, 4, 0],
    [0, 4, 5, 4, 4, 5, 4, 0],
    [0, 0, 2, 2, 2, 2, 0, 0],
    [0, 0, 2, 6, 6, 2, 0, 0],
    [0, 3, 3, 3, 3, 3, 3, 0],
    [0, 3, 3, 3, 3, 3, 3, 0],
    [0, 1, 0, 0, 0, 0, 1, 0],
  ];

  /// 学生のパレット（恐怖度で変化）
  static List<Color> studentPalette(Color baseColor, double fearRatio) {
    final skinColor = Color.lerp(
      const Color(0xFFFFDDBB),
      const Color(0xFFDDBBAA),
      fearRatio,
    )!;
    
    return [
      Colors.transparent,       // 0: 透明
      const Color(0xFF333333),  // 1: 輪郭/靴
      skinColor,                // 2: 肌
      baseColor,                // 3: 服
      const Color(0xFF443322),  // 4: 髪
      const Color(0xFFFFFFFF),  // 5: 白目（怯え）
      const Color(0xFF000000),  // 6: 口（怯え）
    ];
  }
}
