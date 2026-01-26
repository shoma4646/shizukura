import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import '../config/game_config.dart';
import '../utils/pixel_art.dart';
import '../sprites/room_sprites.dart';

/// 個別の部屋を表現するコンポーネント
class Room extends PositionComponent with TapCallbacks {
  /// 部屋が存在するか（true: 存在する, false: 埋まっている）
  bool isExist;

  /// グリッド上のX座標
  final int gridX;

  /// グリッド上のY座標
  final int gridY;

  Room({required this.gridX, required this.gridY, this.isExist = true})
    : super(size: Vector2.all(GameConfig.roomSize));

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final pixelSize = size.x / 16;  // 16x16タイル

    if (isExist) {
      // 床を描画
      PixelArt.draw(
        canvas: canvas,
        data: RoomSprites.floorTile,
        palette: RoomSprites.floorPalette(GameConfig.roomExistColor),
        pixelSize: pixelSize,
      );
    } else {
      // 壁（埋まっている）を描画
      PixelArt.draw(
        canvas: canvas,
        data: RoomSprites.wallTile,
        palette: RoomSprites.wallPalette(GameConfig.roomBuriedColor),
        pixelSize: pixelSize,
      );
    }

    // 枠線
    final borderPaint = Paint()
      ..color = GameConfig.roomBorderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = GameConfig.roomBorderWidth;

    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRect(rect, borderPaint);
  }

  @override
  void onTapDown(TapDownEvent event) {
    toggle();
  }

  /// 部屋の状態を切り替える
  void toggle() {
    isExist = !isExist;
  }
}
