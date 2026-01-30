import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import '../managers/game_manager.dart';
import '../states/game_state.dart';

/// ゲームのHUD（ヘッドアップディスプレイ）
class GameHud extends PositionComponent {
  final GameManager gameManager;
  
  late TextComponent _scoreText;
  late TextComponent _waveText;
  late TextComponent _timerText;
  late TextComponent _phaseText;
  late RectangleComponent _timerBar;
  late RectangleComponent _timerBarBg;
  
  static const double hudHeight = 60;
  static const double padding = 16;
  
  GameHud({required this.gameManager});
  
  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // スコア表示
    _scoreText = TextComponent(
      text: 'スコア: 0',
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      position: Vector2(padding, padding),
    );
    add(_scoreText);
    
    // ウェーブ表示
    _waveText = TextComponent(
      text: 'Wave 1',
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.amber,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      position: Vector2(padding, padding + 24),
    );
    add(_waveText);
    
    // タイマーバー背景
    _timerBarBg = RectangleComponent(
      size: Vector2(200, 16),
      position: Vector2(size.x / 2 - 100, padding),
      paint: Paint()..color = const Color(0xFF333333),
    );
    add(_timerBarBg);
    
    // タイマーバー
    _timerBar = RectangleComponent(
      size: Vector2(200, 16),
      position: Vector2(size.x / 2 - 100, padding),
      paint: Paint()..color = const Color(0xFF88CCFF),
    );
    add(_timerBar);
    
    // タイマーテキスト
    _timerText = TextComponent(
      text: '30',
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
      position: Vector2(size.x / 2, padding + 20),
      anchor: Anchor.topCenter,
    );
    add(_timerText);
    
    // フェーズ表示
    _phaseText = TextComponent(
      text: '準備中',
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.lightGreenAccent,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      position: Vector2(size.x - padding, padding),
      anchor: Anchor.topRight,
    );
    add(_phaseText);
    
    // コールバック設定
    gameManager.onScoreChanged = _updateScore;
    gameManager.onTimerChanged = _updateTimer;
    gameManager.onPhaseChanged = _updatePhase;
  }
  
  void _updateScore() {
    _scoreText.text = 'スコア: ${gameManager.state.score}';
  }
  
  void _updateTimer() {
    final timer = gameManager.state.phaseTimer;
    _timerText.text = timer.ceil().toString();
    
    // タイマーバーの幅を更新
    final maxTime = gameManager.state.phase == GamePhase.preparation
        ? 30.0  // 準備時間
        : 60.0; // プレイ時間
    final ratio = (timer / maxTime).clamp(0.0, 1.0);
    _timerBar.size.x = 200 * ratio;
    
    // 残り時間が少ないと赤くなる
    if (timer <= 10) {
      _timerBar.paint.color = const Color(0xFFFF4444);
    } else if (timer <= 20) {
      _timerBar.paint.color = const Color(0xFFFFAA44);
    } else {
      _timerBar.paint.color = const Color(0xFF88CCFF);
    }
  }
  
  void _updatePhase(GamePhase phase) {
    _waveText.text = 'Wave ${gameManager.state.wave}';
    
    switch (phase) {
      case GamePhase.preparation:
        _phaseText.text = '👻 準備中';
        _phaseText.textRenderer = TextPaint(
          style: const TextStyle(
            color: Colors.lightGreenAccent,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        );
        break;
      case GamePhase.playing:
        _phaseText.text = '🚶 侵入中！';
        _phaseText.textRenderer = TextPaint(
          style: const TextStyle(
            color: Colors.orangeAccent,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        );
        break;
      default:
        _phaseText.text = '';
    }
  }
  
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = Vector2(size.x, hudHeight);
    
    // 位置を再計算
    if (isMounted) {
      _timerBarBg.position.x = size.x / 2 - 100;
      _timerBar.position.x = size.x / 2 - 100;
      _timerText.position.x = size.x / 2;
      _phaseText.position.x = size.x - padding;
    }
  }
}
