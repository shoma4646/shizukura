import 'dart:ui';

/// ステージテーマの基底クラス
abstract class StageTheme {
  /// テーマID
  String get name;

  /// 表示名
  String get displayName;

  // 背景色
  Color get backgroundColor;

  // 部屋の色
  Color get roomFloorColor;
  Color get roomWallColor;
  Color get roomBorderColor;

  // 幽霊の色
  Color get coldSpotColor;
  Color get floatingGhostColor;
  Color get vengefulGhostColor;

  // 侵入者の色
  Color get intruderNormalColor;
  Color get intruderScaredColor;

  // アクセント
  Color get accentColor;
}
