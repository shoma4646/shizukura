import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../config/game_config.dart';
import '../utils/pixel_art.dart';
import '../sprites/intruder_sprites.dart';
import 'ghost.dart';

/// 侵入者を表現するコンポーネント
class Intruder extends PositionComponent {
  /// 恐怖ゲージ（0〜fearMax）
  double fearGauge = 0;

  /// 恐怖耐性
  final int fearMax;

  /// 移動速度
  final double speed;

  /// 現在の経路（グリッド座標のワールド座標変換後）
  List<Vector2> _path = [];

  /// 現在の経路インデックス
  int _currentPathIndex = 0;

  /// 撤退中かどうか
  bool _isRetreating = false;

  /// ゴールに到達した時のコールバック
  void Function()? onReachGoal;

  /// 撤退した時のコールバック
  void Function()? onRetreat;

  /// 侵入者のサイズ
  static const double intruderSize = 24.0;
  static const double pixelSize = 3.0;

  Intruder({
    required Vector2 startPosition,
    this.fearMax = GameConfig.studentFearMax,
    this.speed = GameConfig.studentSpeed,
  }) : super(
         position: startPosition,
         size: Vector2.all(intruderSize),
         anchor: Anchor.center,
       );

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final fearRatio = (fearGauge / fearMax).clamp(0.0, 1.0);
    
    // 恐怖度に応じてスプライトを切り替え
    final spriteData = fearRatio > 0.7 
      ? IntruderSprites.studentScared 
      : IntruderSprites.student;
    
    final palette = IntruderSprites.studentPalette(
      GameConfig.intruderNormalColor,
      fearRatio,
    );

    final spriteWidth = spriteData[0].length * pixelSize;
    final spriteHeight = spriteData.length * pixelSize;
    final offsetX = (size.x - spriteWidth) / 2;
    final offsetY = (size.y - spriteHeight) / 2;

    PixelArt.draw(
      canvas: canvas,
      data: spriteData,
      palette: palette,
      pixelSize: pixelSize,
      offsetX: offsetX,
      offsetY: offsetY,
    );

    // 恐怖時のエフェクト
    if (fearRatio > 0.7) {
      final panicPaint = Paint()
        ..color = Colors.yellow.withValues(alpha: 0.2)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      
      canvas.drawCircle(
        Offset(size.x / 2, size.y / 2),
        size.x / 2 + 2,
        panicPaint,
      );
    }

    _renderFearGauge(canvas);
  }

  /// 恐怖ゲージを描画
  void _renderFearGauge(Canvas canvas) {
    const barWidth = 32.0;
    const barHeight = 4.0;
    const barOffsetY = -8.0;

    final bgPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.7)
      ..style = PaintingStyle.fill;

    final barBgRect = Rect.fromLTWH(
      (size.x - barWidth) / 2,
      barOffsetY,
      barWidth,
      barHeight,
    );
    canvas.drawRect(barBgRect, bgPaint);

    if (fearGauge > 0) {
      final fearRatio = (fearGauge / fearMax).clamp(0.0, 1.0);
      final fearColor = Color.lerp(
        const Color(0xFF44DD44),
        const Color(0xFFDD4444),
        fearRatio,
      )!;

      final fearPaint = Paint()
        ..color = fearColor
        ..style = PaintingStyle.fill;

      final fearBarRect = Rect.fromLTWH(
        (size.x - barWidth) / 2,
        barOffsetY,
        barWidth * fearRatio,
        barHeight,
      );
      canvas.drawRect(fearBarRect, fearPaint);
    }

    // ピクセルっぽい枠
    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRect(barBgRect, borderPaint);
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_isRetreating) {
      return;
    }

    if (_path.isNotEmpty && _currentPathIndex < _path.length) {
      _moveAlongPath(dt);
    }
  }

  /// 経路を設定
  void setPath(List<Vector2> path) {
    _path = path;
    _currentPathIndex = 0;
  }

  /// 経路に沿って移動
  void _moveAlongPath(double dt) {
    final target = _path[_currentPathIndex];
    final direction = target - position;
    final distance = direction.length;

    if (distance < 5) {
      _currentPathIndex++;
      if (_currentPathIndex >= _path.length) {
        onReachGoal?.call();
      }
    } else {
      final velocity = direction.normalized() * speed * 20;
      position += velocity * dt;
    }
  }

  /// 恐怖値を追加
  void addFear(double value) {
    fearGauge = (fearGauge + value).clamp(0, fearMax.toDouble());

    if (fearGauge >= fearMax) {
      retreat();
    }
  }

  /// 幽霊からの恐怖を計算して追加
  void updateFearFromGhosts(List<Ghost> ghosts, double dt) {
    double fearIncrease = 0;

    for (var ghost in ghosts) {
      final distance = position.distanceTo(ghost.position);
      if (distance > 0 && distance < 200) {
        final distanceFactor = max(distance, 20);
        final fearContribution = (ghost.fearValue * 100) / distanceFactor;
        fearIncrease += fearContribution;
      }
    }

    addFear(fearIncrease * dt * 0.15);
  }

  /// 撤退処理
  void retreat() {
    _isRetreating = true;
    onRetreat?.call();
  }

  bool get isRetreating => _isRetreating;
  bool get hasReachedGoal => _currentPathIndex >= _path.length;
}
