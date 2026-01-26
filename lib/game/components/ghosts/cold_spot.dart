import 'package:flutter/material.dart';
import '../ghost.dart';
import '../room.dart';
import '../../config/game_config.dart';
import '../../sprites/ghost_sprites.dart';

/// 冷気を表現する幽霊
class ColdSpot extends Ghost {
  ColdSpot({required Room room})
    : super(fearValue: GameConfig.coldSpotFear, level: 1, currentRoom: room) {
    position = getRoomCenter(room);
  }

  @override
  Color get color => GameConfig.coldSpotColor;

  @override
  List<List<int>> get spriteData => GhostSprites.coldSpot;

  @override
  List<Color> get palette => GhostSprites.coldSpotPalette(color);
}
