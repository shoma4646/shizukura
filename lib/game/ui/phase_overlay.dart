import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import '../managers/game_manager.dart';
import '../states/game_state.dart';

/// フェーズ間のオーバーレイ表示
class PhaseOverlay extends PositionComponent with TapCallbacks {
  final GameManager gameManager;
  
  late RectangleComponent _background;
  late TextComponent _titleText;
  late TextComponent _subtitleText;
  late TextComponent _actionText;
  
  bool _isVisible = true;
  
  PhaseOverlay({required this.gameManager});
  
  @override
  Future<void> onLoad() async {
    await super.onLoad();
    
    // 半透明背景
    _background = RectangleComponent(
      size: size,
      paint: Paint()..color = const Color(0xCC1a1a2e),
    );
    add(_background);
    
    // タイトル
    _titleText = TextComponent(
      text: 'しずくら',
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 48,
          fontWeight: FontWeight.bold,
        ),
      ),
      anchor: Anchor.center,
      position: Vector2(size.x / 2, size.y / 2 - 40),
    );
    add(_titleText);
    
    // サブタイトル
    _subtitleText = TextComponent(
      text: '廃校を守れ！',
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.grey,
          fontSize: 20,
        ),
      ),
      anchor: Anchor.center,
      position: Vector2(size.x / 2, size.y / 2 + 20),
    );
    add(_subtitleText);
    
    // アクション
    _actionText = TextComponent(
      text: 'タップしてスタート',
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.lightBlueAccent,
          fontSize: 18,
        ),
      ),
      anchor: Anchor.center,
      position: Vector2(size.x / 2, size.y / 2 + 80),
    );
    add(_actionText);
    
    // フェーズ変更時のコールバック
    final originalCallback = gameManager.onPhaseChanged;
    gameManager.onPhaseChanged = (phase) {
      originalCallback?.call(phase);
      _onPhaseChanged(phase);
    };
  }
  
  void _onPhaseChanged(GamePhase phase) {
    switch (phase) {
      case GamePhase.ready:
        _showReadyScreen();
        break;
      case GamePhase.preparation:
        _showPreparationScreen();
        break;
      case GamePhase.playing:
        _hide();
        break;
      case GamePhase.result:
        _showResultScreen();
        break;
      case GamePhase.paused:
        _showPauseScreen();
        break;
    }
  }
  
  void _showReadyScreen() {
    _isVisible = true;
    _background.paint.color = const Color(0xCC1a1a2e);
    _titleText.text = '👻 しずくら';
    _subtitleText.text = '廃校を守れ！';
    _actionText.text = 'タップしてスタート';
    _setVisibility(true);
  }
  
  void _showPreparationScreen() {
    _isVisible = true;
    _background.paint.color = const Color(0x99224422);
    _titleText.text = 'Wave ${gameManager.state.wave}';
    _subtitleText.text = '幽霊を配置してください';
    _actionText.text = 'タップで準備完了';
    _setVisibility(true);
    
    // 2秒後に自動で消える
    Future.delayed(const Duration(seconds: 2), () {
      if (gameManager.state.phase == GamePhase.preparation) {
        _hide();
      }
    });
  }
  
  void _showResultScreen() {
    _isVisible = true;
    final state = gameManager.state;
    
    if (state.isGameOver) {
      _background.paint.color = const Color(0xCC442222);
      _titleText.text = '💀 ゲームオーバー';
      _subtitleText.text = '最終スコア: ${state.score}';
      _actionText.text = 'タップでリトライ';
    } else {
      _background.paint.color = const Color(0xCC222244);
      _titleText.text = '✨ Wave ${state.wave} クリア！';
      _subtitleText.text = 'スコア: ${state.score}\n撃退: ${state.intrudersScared} / 逃走: ${state.intrudersEscaped}';
      _actionText.text = 'タップで次のWaveへ';
    }
    _setVisibility(true);
  }
  
  void _showPauseScreen() {
    _isVisible = true;
    _background.paint.color = const Color(0xCC1a1a2e);
    _titleText.text = '⏸️ 一時停止';
    _subtitleText.text = '';
    _actionText.text = 'タップで再開';
    _setVisibility(true);
  }
  
  void _hide() {
    _isVisible = false;
    _setVisibility(false);
  }
  
  void _setVisibility(bool visible) {
    _background.paint.color = visible 
        ? _background.paint.color.withValues(alpha: visible ? 0.8 : 0.0)
        : const Color(0x00000000);
    
    final alpha = visible ? 1.0 : 0.0;
    _titleText.textRenderer = TextPaint(
      style: TextStyle(
        color: Colors.white.withValues(alpha: alpha),
        fontSize: 48,
        fontWeight: FontWeight.bold,
      ),
    );
    _subtitleText.textRenderer = TextPaint(
      style: TextStyle(
        color: Colors.grey.withValues(alpha: alpha),
        fontSize: 20,
      ),
    );
    _actionText.textRenderer = TextPaint(
      style: TextStyle(
        color: Colors.lightBlueAccent.withValues(alpha: alpha),
        fontSize: 18,
      ),
    );
  }
  
  @override
  bool onTapDown(TapDownEvent event) {
    if (!_isVisible) return false;
    
    switch (gameManager.state.phase) {
      case GamePhase.ready:
        gameManager.startGame();
        break;
      case GamePhase.preparation:
        gameManager.skipToNextPhase();
        _hide();
        break;
      case GamePhase.result:
        gameManager.nextWave();
        break;
      case GamePhase.paused:
        gameManager.resume();
        break;
      default:
        break;
    }
    return true;
  }
  
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    this.size = size;
    
    if (isMounted) {
      _background.size = size;
      _titleText.position = Vector2(size.x / 2, size.y / 2 - 40);
      _subtitleText.position = Vector2(size.x / 2, size.y / 2 + 20);
      _actionText.position = Vector2(size.x / 2, size.y / 2 + 80);
    }
  }
}
