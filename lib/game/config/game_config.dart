import 'dart:ui';
import 'stage_theme.dart';
import 'themes/school_theme.dart';

/// ゲーム全体の定数を管理するクラス
class GameConfig {
  // 現在のテーマ
  static StageTheme currentTheme = SchoolTheme();

  // グリッド設定
  static const int gridRows = 4;
  static const int gridCols = 4;
  static const double roomSize = 80.0;
  static const double roomPadding = 4.0;

  // 色の定義（テーマから取得）
  static Color get backgroundColor => currentTheme.backgroundColor;
  static Color get roomExistColor => currentTheme.roomFloorColor;
  static Color get roomBuriedColor => currentTheme.roomWallColor;
  static Color get roomBorderColor => currentTheme.roomBorderColor;
  static const double roomBorderWidth = 2.0;

  // 幽霊の色
  static Color get coldSpotColor => currentTheme.coldSpotColor;
  static Color get floatingGhostColor => currentTheme.floatingGhostColor;
  static Color get vengefulGhostColor => currentTheme.vengefulGhostColor;

  // 侵入者の色
  static Color get intruderNormalColor => currentTheme.intruderNormalColor;
  static Color get intruderScaredColor => currentTheme.intruderScaredColor;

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

  // テーマ切り替え
  static void setTheme(StageTheme theme) {
    currentTheme = theme;
  }
}
