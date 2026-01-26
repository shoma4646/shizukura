import 'package:flame/components.dart';
import '../components/room.dart';
import '../config/game_config.dart';

/// 4×4グリッドを管理するマネージャー
class GridManager extends PositionComponent {
  final List<List<Room>> _rooms = [];

  GridManager() : super();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _createRooms();
  }

  /// 16個の部屋を生成して配置
  void _createRooms() {
    for (int y = 0; y < GameConfig.gridRows; y++) {
      final row = <Room>[];
      for (int x = 0; x < GameConfig.gridCols; x++) {
        final room = Room(gridX: x, gridY: y);

        final posX = x * (GameConfig.roomSize + GameConfig.roomPadding);
        final posY = y * (GameConfig.roomSize + GameConfig.roomPadding);
        room.position = Vector2(posX, posY);

        add(room);
        row.add(room);
      }
      _rooms.add(row);
    }
  }

  /// グリッド座標から部屋を取得
  Room? getRoomAt(int x, int y) {
    if (x < 0 ||
        x >= GameConfig.gridCols ||
        y < 0 ||
        y >= GameConfig.gridRows) {
      return null;
    }
    return _rooms[y][x];
  }

  /// すべての部屋を取得
  List<Room> getAllRooms() {
    return _rooms.expand((row) => row).toList();
  }
}
