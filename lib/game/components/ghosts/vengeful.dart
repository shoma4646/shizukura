import 'package:flutter/material.dart';
import '../ghost.dart';
import '../room.dart';
import '../intruder.dart';
import '../../config/game_config.dart';
import '../../sprites/ghost_sprites.dart';

/// 怨霊を表現する幽霊
class VengefulGhost extends Ghost {
  Intruder? _targetIntruder;
  static const double chaseSpeed = 50.0;

  VengefulGhost({required Room room})
    : super(fearValue: GameConfig.vengefulFear, level: 2, currentRoom: room) {
    position = getRoomCenter(room);
  }

  @override
  Color get color => GameConfig.vengefulGhostColor;

  @override
  List<List<int>> get spriteData => GhostSprites.vengeful;

  @override
  List<Color> get palette => GhostSprites.vengefulPalette(color);

  @override
  void update(double dt) {
    super.update(dt);

    if (_targetIntruder != null) {
      _chaseTarget(dt);
    }
  }

  /// 追跡する侵入者を設定
  void setTarget(Intruder? intruder) {
    _targetIntruder = intruder;
  }

  /// ターゲットを追跡
  void _chaseTarget(double dt) {
    if (_targetIntruder == null) return;

    final direction = _targetIntruder!.position - position;
    final distance = direction.length;

    if (distance > 5) {
      final velocity = direction.normalized() * chaseSpeed;
      position += velocity * dt;
    }
  }
}
