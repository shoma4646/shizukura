import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'room.dart';
import '../utils/pixel_art.dart';

/// 幽霊の基底クラス
abstract class Ghost extends PositionComponent {
  /// 恐怖値
  final int fearValue;

  /// レベル（1 or 2）
  final int level;

  /// 現在いる部屋
  Room? currentRoom;

  /// 幽霊の色
  Color get color;

  /// ドット絵データ
  List<List<int>> get spriteData;

  /// パレット
  List<Color> get palette;

  /// 1ピクセルのサイズ
  double get pixelSize => level == 1 ? 2.5 : 2.0;

  Ghost({required this.fearValue, required this.level, this.currentRoom})
    : super(size: Vector2.all(32.0), anchor: Anchor.center);

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final spriteWidth = spriteData[0].length * pixelSize;
    final spriteHeight = spriteData.length * pixelSize;
    final offsetX = (size.x - spriteWidth) / 2;
    final offsetY = (size.y - spriteHeight) / 2;

    // グロー効果付きで描画
    PixelArt.drawWithGlow(
      canvas: canvas,
      data: spriteData,
      palette: palette,
      pixelSize: pixelSize,
      glowColor: color,
      glowRadius: level == 2 ? 6 : 4,
      offsetX: offsetX,
      offsetY: offsetY,
    );
  }

  /// 部屋の中心位置を取得
  Vector2 getRoomCenter(Room room) {
    return room.position + room.size / 2;
  }

  /// 指定した部屋に移動
  void moveToRoom(Room room) {
    currentRoom = room;
    position = getRoomCenter(room);
  }
}
