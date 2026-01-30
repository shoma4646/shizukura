import 'dart:math';
import 'package:flame/components.dart';
import '../components/intruder.dart';
import '../config/game_config.dart';
import 'grid_manager.dart';
import 'path_finder.dart';
import 'ghost_manager.dart';

/// 侵入者の生成と管理を行うマネージャー
class IntruderManager extends Component {
  final GridManager gridManager;
  final PathFinder pathFinder;
  final GhostManager ghostManager;

  final List<Intruder> _intruders = [];
  final Random _random = Random();

  double _spawnTimer = 0;
  double _spawnInterval = 8.0;
  int _maxIntruders = 3;
  bool _isActive = false;

  // コールバック
  void Function()? onIntruderRetreated;
  void Function()? onIntruderReachedGoal;

  IntruderManager({
    required this.gridManager,
    required this.pathFinder,
    required this.ghostManager,
  });

  /// アクティブ状態を設定
  void setActive(bool active) {
    _isActive = active;
    if (!active) {
      _spawnTimer = 0;
    }
  }

  /// 難易度を設定（ウェーブに応じて）
  void setDifficulty(int wave) {
    _spawnInterval = max(3.0, 8.0 - wave * 0.5);
    _maxIntruders = min(6, 3 + wave);
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (!_isActive) return;

    _spawnTimer += dt;
    if (_spawnTimer >= _spawnInterval) {
      _spawnTimer = 0;
      spawnIntruder();
    }

    _updateIntruders(dt);
    _checkIntruderStatus();
  }

  /// 侵入者を生成
  void spawnIntruder() {
    if (_intruders.length >= _maxIntruders) return;

    // ランダムな開始位置と目標位置
    final startCol = 0;
    final startRow = _random.nextInt(GameConfig.gridRows);
    final goalCol = GameConfig.gridCols - 1;
    final goalRow = _random.nextInt(GameConfig.gridRows);

    final startPoint = Point<int>(startCol, startRow);
    final goalPoint = Point<int>(goalCol, goalRow);

    final path = pathFinder.findPath(startPoint, goalPoint);
    if (path == null) return;

    final worldPath = _convertPathToWorld(path);

    final startRoom = gridManager.getRoomAt(startPoint.x, startPoint.y);
    if (startRoom == null) return;

    final startPos = startRoom.position + startRoom.size / 2;

    final intruder = Intruder(startPosition: startPos);
    intruder.setPath(worldPath);

    _intruders.add(intruder);
    parent?.add(intruder);
  }

  /// グリッド経路をワールド座標に変換
  List<Vector2> _convertPathToWorld(List<Point<int>> path) {
    final worldPath = <Vector2>[];

    for (final point in path) {
      final room = gridManager.getRoomAt(point.x, point.y);
      if (room != null) {
        final center = room.position + room.size / 2;
        worldPath.add(center);
      }
    }

    return worldPath;
  }

  /// 侵入者を更新
  void _updateIntruders(double dt) {
    final ghosts = ghostManager.getAllGhosts();

    for (final intruder in _intruders) {
      intruder.updateFearFromGhosts(ghosts, dt);
    }
  }

  /// 侵入者の状態をチェック
  void _checkIntruderStatus() {
    final toRemove = <Intruder>[];

    for (final intruder in _intruders) {
      if (intruder.hasRetreated) {
        onIntruderRetreated?.call();
        toRemove.add(intruder);
      } else if (intruder.hasReachedGoal) {
        onIntruderReachedGoal?.call();
        toRemove.add(intruder);
      }
    }

    for (final intruder in toRemove) {
      intruder.removeFromParent();
      _intruders.remove(intruder);
    }
  }

  /// すべての侵入者を取得
  List<Intruder> getAllIntruders() => List.unmodifiable(_intruders);

  /// 侵入者をクリア
  void clearIntruders() {
    for (final intruder in _intruders) {
      intruder.removeFromParent();
    }
    _intruders.clear();
    _spawnTimer = 0;
  }

  /// 侵入者数を取得
  int get intruderCount => _intruders.length;
}
