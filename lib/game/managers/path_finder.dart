import 'dart:math';
import '../config/game_config.dart';
import 'grid_manager.dart';

/// A*アルゴリズムを使用した経路探索
class PathFinder {
  final GridManager gridManager;

  PathFinder(this.gridManager);

  /// グリッド座標からグリッド座標へのパスを探索
  List<Point<int>>? findPath(Point<int> start, Point<int> goal) {
    if (!_isWalkable(start.x, start.y) || !_isWalkable(goal.x, goal.y)) {
      return null;
    }

    final openSet = PriorityQueue<_Node>((a, b) => a.f.compareTo(b.f));
    final closedSet = <Point<int>>{};
    final cameFrom = <Point<int>, Point<int>>{};
    final gScore = <Point<int>, double>{};

    gScore[start] = 0;
    openSet.add(_Node(start, 0, _heuristic(start, goal)));

    while (openSet.isNotEmpty) {
      final current = openSet.removeFirst();

      if (current.point == goal) {
        return _reconstructPath(cameFrom, current.point);
      }

      closedSet.add(current.point);

      for (final neighbor in _getNeighbors(current.point)) {
        if (closedSet.contains(neighbor)) continue;

        final tentativeG = gScore[current.point]! + 1;

        if (!gScore.containsKey(neighbor) || tentativeG < gScore[neighbor]!) {
          cameFrom[neighbor] = current.point;
          gScore[neighbor] = tentativeG;
          final h = _heuristic(neighbor, goal);
          openSet.add(_Node(neighbor, tentativeG, h));
        }
      }
    }

    return null;
  }

  /// 通行可能か判定
  bool _isWalkable(int x, int y) {
    final room = gridManager.getRoomAt(x, y);
    return room != null && room.isExist;
  }

  /// 隣接するグリッド座標を取得（上下左右）
  List<Point<int>> _getNeighbors(Point<int> point) {
    final neighbors = <Point<int>>[];
    final directions = [
      Point(0, -1), // 上
      Point(0, 1), // 下
      Point(-1, 0), // 左
      Point(1, 0), // 右
    ];

    for (final dir in directions) {
      final nx = point.x + dir.x;
      final ny = point.y + dir.y;

      if (nx >= 0 &&
          nx < GameConfig.gridCols &&
          ny >= 0 &&
          ny < GameConfig.gridRows &&
          _isWalkable(nx, ny)) {
        neighbors.add(Point(nx, ny));
      }
    }

    return neighbors;
  }

  /// ヒューリスティック関数（マンハッタン距離）
  double _heuristic(Point<int> a, Point<int> b) {
    return ((a.x - b.x).abs() + (a.y - b.y).abs()).toDouble();
  }

  /// 経路を再構築
  List<Point<int>> _reconstructPath(
    Map<Point<int>, Point<int>> cameFrom,
    Point<int> current,
  ) {
    final path = <Point<int>>[current];
    var node = current;

    while (cameFrom.containsKey(node)) {
      node = cameFrom[node]!;
      path.insert(0, node);
    }

    return path;
  }
}

/// A*アルゴリズム用のノード
class _Node {
  final Point<int> point;
  final double g;
  final double h;

  _Node(this.point, this.g, this.h);

  double get f => g + h;
}

/// 優先度キュー
class PriorityQueue<E> {
  final List<E> _items = [];
  final Comparator<E> _comparator;

  PriorityQueue(this._comparator);

  void add(E item) {
    _items.add(item);
    _items.sort(_comparator);
  }

  E removeFirst() {
    return _items.removeAt(0);
  }

  bool get isNotEmpty => _items.isNotEmpty;
}
