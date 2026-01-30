import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../config/game_config.dart';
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

  /// 撤退完了したかどうか
  bool _hasRetreated = false;

  /// ゴール到達完了したかどうか
  bool _hasReachedGoal = false;

  /// 侵入者のサイズ
  static const double intruderSize = 16.0;

  /// 撤退アニメーション用
  double _retreatTimer = 0;
  static const double retreatDuration = 0.5;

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

    // 撤退中は透明度を変える
    final retreatAlpha = _isRetreating 
        ? (1.0 - (_retreatTimer / retreatDuration)).clamp(0.0, 1.0)
        : 1.0;

    final center = size / 2;
    final fearRatio = (fearGauge / fearMax).clamp(0.0, 1.0);
    final intruderColor = Color.lerp(
      GameConfig.intruderNormalColor,
      GameConfig.intruderScaredColor,
      fearRatio,
    )!.withValues(alpha: retreatAlpha);

    final bodyPaint = Paint()
      ..color = intruderColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center.toOffset(), intruderSize / 2, bodyPaint);

    final borderPaint = Paint()
      ..color = intruderColor.withValues(alpha: 0.8 * retreatAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    canvas.drawCircle(center.toOffset(), intruderSize / 2, borderPaint);

    // パニック時のエフェクト
    if (fearRatio > 0.7 && !_isRetreating) {
      final panicPaint = Paint()
        ..color = Colors.yellow.withValues(alpha: 0.3)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

      canvas.drawCircle(center.toOffset(), intruderSize / 2 + 4, panicPaint);
    }

    // 撤退中のエフェクト
    if (_isRetreating) {
      final escapePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.5 * retreatAlpha)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawCircle(center.toOffset(), intruderSize / 2 + 8, escapePaint);
    }

    if (!_isRetreating) {
      _renderFearGauge(canvas);
    }
  }

  /// 恐怖ゲージを描画
  void _renderFearGauge(Canvas canvas) {
    const barWidth = 32.0;
    const barHeight = 5.0;
    const barOffsetY = -16.0;

    final bgPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    final barBgRect = Rect.fromLTWH(
      (size.x - barWidth) / 2,
      barOffsetY,
      barWidth,
      barHeight,
    );
    final bgRRect = RRect.fromRectAndRadius(
      barBgRect,
      const Radius.circular(2),
    );
    canvas.drawRRect(bgRRect, bgPaint);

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
      final fearRRect = RRect.fromRectAndRadius(
        fearBarRect,
        const Radius.circular(2),
      );
      canvas.drawRRect(fearRRect, fearPaint);

      final borderPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      canvas.drawRRect(bgRRect, borderPaint);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_isRetreating) {
      _retreatTimer += dt;
      if (_retreatTimer >= retreatDuration) {
        _hasRetreated = true;
      }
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
        _hasReachedGoal = true;
      }
    } else {
      final velocity = direction.normalized() * speed * 20;
      position += velocity * dt;
    }
  }

  /// 恐怖値を追加
  void addFear(double value) {
    if (_isRetreating || _hasReachedGoal) return;
    
    fearGauge = (fearGauge + value).clamp(0, fearMax.toDouble());

    if (fearGauge >= fearMax) {
      retreat();
    }
  }

  /// 幽霊からの恐怖を計算して追加
  void updateFearFromGhosts(List<Ghost> ghosts, double dt) {
    if (_isRetreating || _hasReachedGoal) return;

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
    if (_isRetreating) return;
    _isRetreating = true;
    _retreatTimer = 0;
  }

  bool get isRetreating => _isRetreating;
  bool get hasRetreated => _hasRetreated;
  bool get hasReachedGoal => _hasReachedGoal;
}
