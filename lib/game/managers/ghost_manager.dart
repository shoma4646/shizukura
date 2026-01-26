import 'dart:math';
import 'package:flame/components.dart';
import '../components/ghost.dart';
import '../components/ghosts/cold_spot.dart';
import '../components/ghosts/floating.dart';
import '../components/ghosts/vengeful.dart';
import '../components/room.dart';
import 'grid_manager.dart';

/// 幽霊の生成と管理を行うマネージャー
class GhostManager extends Component {
  final GridManager gridManager;
  final List<Ghost> _ghosts = [];
  final Random _random = Random();

  double _spawnTimer = 0;
  static const double spawnInterval = 8.0;
  static const int maxGhosts = 6;

  GhostManager(this.gridManager);

  @override
  void update(double dt) {
    super.update(dt);

    _spawnTimer += dt;
    if (_spawnTimer >= spawnInterval) {
      _spawnTimer = 0;
      _trySpawnColdSpot();
    }

    _checkEvolutions();
  }

  /// 冷気を生成
  void _trySpawnColdSpot() {
    if (_ghosts.length >= maxGhosts) return;

    final rooms = gridManager.getAllRooms().where((r) => r.isExist).toList();
    if (rooms.isEmpty) return;

    final room = rooms[_random.nextInt(rooms.length)];
    final ghostsInRoom = _getGhostsInRoom(room);

    if (ghostsInRoom.length < 2) {
      spawnColdSpot(room);
    }
  }

  /// 冷気を生成
  void spawnColdSpot(Room room) {
    final coldSpot = ColdSpot(room: room);
    _ghosts.add(coldSpot);
    parent?.add(coldSpot);
  }

  /// 浮遊霊を生成
  void spawnFloatingGhost(Room room) {
    final floating = FloatingGhost(room: room);
    _ghosts.add(floating);
    parent?.add(floating);
  }

  /// 怨霊を生成
  void spawnVengefulGhost(Room room) {
    final vengeful = VengefulGhost(room: room);
    _ghosts.add(vengeful);
    parent?.add(vengeful);
  }

  /// 指定した部屋にいる幽霊を取得
  List<Ghost> _getGhostsInRoom(Room room) {
    return _ghosts.where((ghost) => ghost.currentRoom == room).toList();
  }

  /// 進化をチェック
  void _checkEvolutions() {
    final rooms = gridManager.getAllRooms();

    for (final room in rooms) {
      if (!room.isExist) continue;

      final ghostsInRoom = _getGhostsInRoom(room);

      final coldSpots = ghostsInRoom.whereType<ColdSpot>().toList();
      if (coldSpots.length >= 2) {
        _evolveTwoGhosts(coldSpots.take(2).toList(), () {
          spawnFloatingGhost(room);
        });
        continue;
      }

      final floatingGhosts = ghostsInRoom.whereType<FloatingGhost>().toList();
      if (floatingGhosts.length >= 2) {
        _evolveTwoGhosts(floatingGhosts.take(2).toList(), () {
          spawnVengefulGhost(room);
        });
      }
    }
  }

  /// 2体の幽霊を削除して進化
  void _evolveTwoGhosts(List<Ghost> ghosts, void Function() spawnNew) {
    final evolvePosition = ghosts.first.position;

    for (final ghost in ghosts) {
      _ghosts.remove(ghost);
      ghost.removeFromParent();
    }

    spawnNew();

    print(
      '幽霊が進化しました！位置: (${evolvePosition.x.toInt()}, ${evolvePosition.y.toInt()})',
    );
  }

  /// すべての幽霊を取得
  List<Ghost> getAllGhosts() => List.unmodifiable(_ghosts);

  /// 幽霊をクリア
  void clearGhosts() {
    for (final ghost in _ghosts) {
      ghost.removeFromParent();
    }
    _ghosts.clear();
  }
}
