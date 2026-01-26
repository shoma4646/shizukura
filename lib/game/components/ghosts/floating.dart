import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../ghost.dart';
import '../room.dart';
import '../../config/game_config.dart';

/// 浮遊霊を表現する幽霊
class FloatingGhost extends Ghost {
  static final Random _random = Random();
  double _moveTimer = 0;
  static const double moveInterval = 2.0;

  FloatingGhost({required Room room})
    : super(fearValue: GameConfig.floatingFear, level: 1, currentRoom: room) {
    position = getRoomCenter(room);
  }

  @override
  Color get color => GameConfig.floatingGhostColor;

  @override
  double get opacity => 0.75;

  @override
  void update(double dt) {
    super.update(dt);

    _moveTimer += dt;
    if (_moveTimer >= moveInterval) {
      _moveTimer = 0;
      _moveRandomly();
    }
  }

  void _moveRandomly() {
    if (currentRoom == null) return;

    final roomCenter = getRoomCenter(currentRoom!);
    final maxOffset = currentRoom!.size.x / 3;

    final offsetX = (_random.nextDouble() - 0.5) * 2 * maxOffset;
    final offsetY = (_random.nextDouble() - 0.5) * 2 * maxOffset;

    position = roomCenter + Vector2(offsetX, offsetY);
  }
}
