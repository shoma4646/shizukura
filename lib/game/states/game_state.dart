/// ゲームのフェーズを表す列挙型
enum GamePhase {
  /// タイトル/準備画面
  ready,
  
  /// 準備フェーズ（幽霊配置）
  preparation,
  
  /// プレイフェーズ（侵入者が来る）
  playing,
  
  /// 結果表示
  result,
  
  /// 一時停止
  paused,
}

/// ゲームの状態を管理するクラス
class GameState {
  GamePhase phase;
  int score;
  int wave;
  int intrudersScared;
  int intrudersEscaped;
  double phaseTimer;
  
  GameState({
    this.phase = GamePhase.ready,
    this.score = 0,
    this.wave = 1,
    this.intrudersScared = 0,
    this.intrudersEscaped = 0,
    this.phaseTimer = 0,
  });
  
  /// 状態をリセット
  void reset() {
    phase = GamePhase.ready;
    score = 0;
    wave = 1;
    intrudersScared = 0;
    intrudersEscaped = 0;
    phaseTimer = 0;
  }
  
  /// スコアを追加
  void addScore(int points) {
    score += points;
  }
  
  /// 侵入者を怖がらせた
  void onIntruderScared() {
    intrudersScared++;
    addScore(100 * wave);
  }
  
  /// 侵入者に逃げられた
  void onIntruderEscaped() {
    intrudersEscaped++;
    addScore(-50);
  }
  
  /// 結果判定
  bool get isGameOver => intrudersEscaped >= 5;
  bool get isWaveCleared => intrudersScared >= waveTarget;
  int get waveTarget => 3 + (wave - 1) * 2; // Wave1: 3, Wave2: 5, Wave3: 7...
}
