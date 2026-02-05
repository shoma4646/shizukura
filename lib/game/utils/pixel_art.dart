import 'package:flutter/material.dart';

/// ピクセルアート描画ユーティリティ
class PixelArt {
  /// ピクセルデータからCanvasに描画
  /// 
  /// [data] - 2Dリスト。各値はパレットのインデックス（0は透明）
  /// [palette] - 色のリスト。インデックス0は使わない（透明扱い）
  /// [pixelSize] - 1ピクセルのサイズ
  /// [offsetX], [offsetY] - 描画開始位置
  static void draw({
    required Canvas canvas,
    required List<List<int>> data,
    required List<Color> palette,
    required double pixelSize,
    double offsetX = 0,
    double offsetY = 0,
  }) {
    final paint = Paint()..style = PaintingStyle.fill;
    
    for (int y = 0; y < data.length; y++) {
      for (int x = 0; x < data[y].length; x++) {
        final colorIndex = data[y][x];
        if (colorIndex > 0 && colorIndex < palette.length) {
          paint.color = palette[colorIndex];
          canvas.drawRect(
            Rect.fromLTWH(
              offsetX + x * pixelSize,
              offsetY + y * pixelSize,
              pixelSize,
              pixelSize,
            ),
            paint,
          );
        }
      }
    }
  }
  
  /// グロー効果付きで描画
  static void drawWithGlow({
    required Canvas canvas,
    required List<List<int>> data,
    required List<Color> palette,
    required double pixelSize,
    required Color glowColor,
    double glowRadius = 4,
    double offsetX = 0,
    double offsetY = 0,
  }) {
    // グロー（ぼかし）を先に描画
    final glowPaint = Paint()
      ..color = glowColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowRadius);
    
    for (int y = 0; y < data.length; y++) {
      for (int x = 0; x < data[y].length; x++) {
        if (data[y][x] > 0) {
          canvas.drawRect(
            Rect.fromLTWH(
              offsetX + x * pixelSize - 2,
              offsetY + y * pixelSize - 2,
              pixelSize + 4,
              pixelSize + 4,
            ),
            glowPaint,
          );
        }
      }
    }
    
    // 本体を描画
    draw(
      canvas: canvas,
      data: data,
      palette: palette,
      pixelSize: pixelSize,
      offsetX: offsetX,
      offsetY: offsetY,
    );
  }
}
