import 'package:flame/components.dart';
import '../states/game_state.dart';
import '../config/game_config.dart';
import 'intruder_manager.dart';
import 'ghost_manager.dart';

/// ゲーム全体の進行を管理するマネージャー
class GameManager extends Component {
  final GameState state = GameState();
  
  IntruderManager? intruderManager;
  GhostManager? ghostManager;
  
  // コールバック
  void Function(GamePhase phase)? onPhaseChanged;
  void Function()? onScoreChanged;
  void Function()? onTimerChanged;
  
  @override
  void update(double dt) {
    super.update(dt);
    
    switch (state.phase) {
      case GamePhase.preparation:
        _updatePreparation(dt);
        break;
      case GamePhase.playing:
        _updatePlaying(dt);
        break;
      default:
        break;
    }
  }
  
  /// 準備フェーズの更新
  void _updatePreparation(double dt) {
    state.phaseTimer -= dt;
    onTimerChanged?.call();
    
    if (state.phaseTimer <= 0) {
      startPlayPhase();
    }
  }
  
  /// プレイフェーズの更新
  void _updatePlaying(double dt) {
    state.phaseTimer -= dt;
    onTimerChanged?.call();
    
    if (state.phaseTimer <= 0 || state.isGameOver) {
      endWave();
    }
  }
  
  /// ゲーム開始（準備フェーズへ）
  void startGame() {
    state.reset();
    startPreparationPhase();
  }
  
  /// 準備フェーズ開始
  void startPreparationPhase() {
    state.phase = GamePhase.preparation;
    state.phaseTimer = GameConfig.prepareTime;
    intruderManager?.clearIntruders();
    onPhaseChanged?.call(state.phase);
  }
  
  /// プレイフェーズ開始
  void startPlayPhase() {
    state.phase = GamePhase.playing;
    state.phaseTimer = GameConfig.playTime;
    onPhaseChanged?.call(state.phase);
  }
  
  /// スキップして次のフェーズへ
  void skipToNextPhase() {
    if (state.phase == GamePhase.preparation) {
      startPlayPhase();
    }
  }
  
  /// ウェーブ終了
  void endWave() {
    state.phase = GamePhase.result;
    intruderManager?.clearIntruders();
    onPhaseChanged?.call(state.phase);
  }
  
  /// 次のウェーブへ
  void nextWave() {
    if (state.isGameOver) {
      // ゲームオーバー → タイトルへ
      state.phase = GamePhase.ready;
      onPhaseChanged?.call(state.phase);
    } else {
      // 次のウェーブ
      state.wave++;
      startPreparationPhase();
    }
  }
  
  /// 侵入者が撤退した時
  void onIntruderRetreated() {
    state.onIntruderScared();
    onScoreChanged?.call();
  }
  
  /// 侵入者がゴールに到達した時
  void onIntruderReachedGoal() {
    state.onIntruderEscaped();
    onScoreChanged?.call();
    
    if (state.isGameOver) {
      endWave();
    }
  }
  
  /// 一時停止
  void pause() {
    if (state.phase == GamePhase.playing || state.phase == GamePhase.preparation) {
      state.phase = GamePhase.paused;
      onPhaseChanged?.call(state.phase);
    }
  }
  
  /// 再開
  void resume() {
    if (state.phase == GamePhase.paused) {
      state.phase = GamePhase.playing;
      onPhaseChanged?.call(state.phase);
    }
  }
  
  /// フェーズ名を取得
  String get phaseName {
    switch (state.phase) {
      case GamePhase.ready:
        return 'スタート';
      case GamePhase.preparation:
        return '準備中';
      case GamePhase.playing:
        return 'プレイ中';
      case GamePhase.result:
        return state.isGameOver ? 'ゲームオーバー' : 'ウェーブクリア';
      case GamePhase.paused:
        return '一時停止';
    }
  }
}
