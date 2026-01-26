import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'room.dart';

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

  /// 透明度（0.0〜1.0）
  double get opacity => 0.7;

  /// 幽霊のサイズ
  double get ghostSize {
    switch (level) {
      case 1:
        return 18.0;
      case 2:
        return 24.0;
      default:
        return 20.0;
    }
  }

  Ghost({required this.fearValue, required this.level, this.currentRoom})
    : super(size: Vector2.all(24.0), anchor: Anchor.center);

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final center = size / 2;
    final radius = ghostSize / 2;

    final glowPaint = Paint()
      ..color = color.withValues(alpha: opacity * 0.3)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    canvas.drawCircle(center.toOffset(), radius + 6, glowPaint);

    final fillPaint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center.toOffset(), radius, fillPaint);

    final borderPaint = Paint()
      ..color = color.withValues(alpha: opacity * 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawCircle(center.toOffset(), radius, borderPaint);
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
