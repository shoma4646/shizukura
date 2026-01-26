import 'dart:ui';

/// ゲーム全体の定数を管理するクラス
class GameConfig {
  // グリッド設定
  static const int gridRows = 4;
  static const int gridCols = 4;
  static const double roomSize = 80.0;
  static const double roomPadding = 4.0;

  // 色の定義
  static const Color roomExistColor = Color(0xFF8B7355);
  static const Color roomBuriedColor = Color(0xFF3D3D3D);
  static const Color roomBorderColor = Color(0xFF2C2C2C);
  static const double roomBorderWidth = 2.0;

  // フェーズ設定（将来のMS用）
  static const double prepareTime = 30.0;
  static const double playTime = 60.0;

  // ドア設定（将来のMS用）
  static const double doorCooldown = 5.0;
  static const double doorClosedDuration = 3.0;

  // 幽霊設定（将来のMS用）
  static const int coldSpotFear = 5;
  static const int floatingFear = 15;
  static const int vengefulFear = 40;

  // 侵入者設定（将来のMS用）
  static const int studentFearMax = 50;
  static const double studentSpeed = 1.0;

  // 計算用のヘルパー
  static double get totalGridWidth =>
      (roomSize + roomPadding) * gridCols - roomPadding;
  static double get totalGridHeight =>
      (roomSize + roomPadding) * gridRows - roomPadding;
}
