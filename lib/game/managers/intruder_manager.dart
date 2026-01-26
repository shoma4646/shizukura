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

  double _spawnTimer = 0;
  static const double spawnInterval = 10.0;
  static const int maxIntruders = 3;

  IntruderManager({
    required this.gridManager,
    required this.pathFinder,
    required this.ghostManager,
  });

  @override
  void update(double dt) {
    super.update(dt);

    _spawnTimer += dt;
    if (_spawnTimer >= spawnInterval) {
      _spawnTimer = 0;
      spawnIntruder();
    }

    _updateIntruders(dt);
    _removeFinishedIntruders();
  }

  /// 侵入者を生成
  void spawnIntruder() {
    if (_intruders.length >= maxIntruders) return;

    final startPoint = Point<int>(0, 1);
    final goalPoint = Point<int>(GameConfig.gridCols - 1, 0);

    final path = pathFinder.findPath(startPoint, goalPoint);
    if (path == null) return;

    final worldPath = _convertPathToWorld(path);

    final startRoom = gridManager.getRoomAt(startPoint.x, startPoint.y);
    if (startRoom == null) return;

    final startPos = startRoom.position + startRoom.size / 2;

    final intruder = Intruder(startPosition: startPos);
    intruder.setPath(worldPath);

    intruder.onReachGoal = () {
      _onIntruderReachGoal(intruder);
    };

    intruder.onRetreat = () {
      _onIntruderRetreat(intruder);
    };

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

  /// 終了した侵入者を削除
  void _removeFinishedIntruders() {
    _intruders.removeWhere((intruder) {
      if (intruder.isRetreating || intruder.hasReachedGoal) {
        intruder.removeFromParent();
        return true;
      }
      return false;
    });
  }

  /// 侵入者がゴールに到達
  void _onIntruderReachGoal(Intruder intruder) {
    print('侵入者がゴールに到達しました！');
  }

  /// 侵入者が撤退
  void _onIntruderRetreat(Intruder intruder) {
    print('侵入者が撤退しました！');
  }

  /// すべての侵入者を取得
  List<Intruder> getAllIntruders() => List.unmodifiable(_intruders);

  /// 侵入者をクリア
  void clearIntruders() {
    for (final intruder in _intruders) {
      intruder.removeFromParent();
    }
    _intruders.clear();
  }
}
