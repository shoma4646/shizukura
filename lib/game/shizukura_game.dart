import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'managers/grid_manager.dart';
import 'managers/ghost_manager.dart';
import 'managers/intruder_manager.dart';
import 'managers/path_finder.dart';
import 'config/game_config.dart';

/// しずくらのメインゲームクラス
class ShizukuraGame extends FlameGame {
  late GridManager _gridManager;
  late PathFinder _pathFinder;
  late GhostManager _ghostManager;
  late IntruderManager _intruderManager;

  @override
  Color backgroundColor() => GameConfig.backgroundColor;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _gridManager = GridManager();

    final gridWidth = GameConfig.totalGridWidth;
    final gridHeight = GameConfig.totalGridHeight;

    _gridManager.position = Vector2(
      (size.x - gridWidth) / 2,
      (size.y - gridHeight) / 2,
    );

    await add(_gridManager);

    _pathFinder = PathFinder(_gridManager);
    _ghostManager = GhostManager(_gridManager);
    _intruderManager = IntruderManager(
      gridManager: _gridManager,
      pathFinder: _pathFinder,
      ghostManager: _ghostManager,
    );

    await _gridManager.add(_ghostManager);
    await _gridManager.add(_intruderManager);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);

    if (isMounted && children.isNotEmpty) {
      final gridWidth = GameConfig.totalGridWidth;
      final gridHeight = GameConfig.totalGridHeight;

      _gridManager.position = Vector2(
        (size.x - gridWidth) / 2,
        (size.y - gridHeight) / 2,
      );
    }
  }
}
