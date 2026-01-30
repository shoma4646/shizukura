import 'package:flame/game.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'managers/grid_manager.dart';
import 'managers/ghost_manager.dart';
import 'managers/intruder_manager.dart';
import 'managers/path_finder.dart';
import 'managers/game_manager.dart';
import 'config/game_config.dart';
import 'ui/game_hud.dart';
import 'ui/phase_overlay.dart';
import 'states/game_state.dart';

/// しずくらのメインゲームクラス
class ShizukuraGame extends FlameGame with TapCallbacks {
  late GridManager _gridManager;
  late PathFinder _pathFinder;
  late GhostManager _ghostManager;
  late IntruderManager _intruderManager;
  late GameManager _gameManager;
  late GameHud _hud;
  late PhaseOverlay _overlay;

  @override
  Color backgroundColor() => GameConfig.backgroundColor;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // ゲームマネージャー
    _gameManager = GameManager();
    await add(_gameManager);

    // グリッドマネージャー
    _gridManager = GridManager();
    _centerGrid();
    await add(_gridManager);

    // パスファインダー
    _pathFinder = PathFinder(_gridManager);

    // ゴーストマネージャー
    _ghostManager = GhostManager(_gridManager);
    await _gridManager.add(_ghostManager);

    // 侵入者マネージャー
    _intruderManager = IntruderManager(
      gridManager: _gridManager,
      pathFinder: _pathFinder,
      ghostManager: _ghostManager,
    );
    await _gridManager.add(_intruderManager);

    // マネージャー間の連携
    _gameManager.intruderManager = _intruderManager;
    _gameManager.ghostManager = _ghostManager;
    
    // 侵入者イベントをゲームマネージャーに接続
    _intruderManager.onIntruderRetreated = _gameManager.onIntruderRetreated;
    _intruderManager.onIntruderReachedGoal = _gameManager.onIntruderReachedGoal;

    // HUD
    _hud = GameHud(gameManager: _gameManager);
    _hud.size = Vector2(size.x, GameHud.hudHeight);
    _hud.priority = 10;
    await add(_hud);

    // フェーズオーバーレイ
    _overlay = PhaseOverlay(gameManager: _gameManager);
    _overlay.size = size;
    _overlay.priority = 20;
    await add(_overlay);

    // フェーズ変更時に侵入者マネージャーを制御
    _gameManager.onPhaseChanged = (phase) {
      _handlePhaseChange(phase);
    };
  }

  void _centerGrid() {
    final gridWidth = GameConfig.totalGridWidth;
    final gridHeight = GameConfig.totalGridHeight;
    final hudOffset = GameHud.hudHeight;

    _gridManager.position = Vector2(
      (size.x - gridWidth) / 2,
      hudOffset + (size.y - hudOffset - gridHeight) / 2,
    );
  }

  void _handlePhaseChange(GamePhase phase) {
    switch (phase) {
      case GamePhase.playing:
        _intruderManager.setActive(true);
        break;
      case GamePhase.preparation:
      case GamePhase.result:
      case GamePhase.ready:
      case GamePhase.paused:
        _intruderManager.setActive(false);
        break;
    }
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);

    if (isMounted && children.isNotEmpty) {
      _centerGrid();
      _hud.size = Vector2(size.x, GameHud.hudHeight);
      _overlay.size = size;
    }
  }
}
