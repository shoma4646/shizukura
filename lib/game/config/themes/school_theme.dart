import 'dart:ui';
import '../stage_theme.dart';

/// 廃校テーマ
class SchoolTheme extends StageTheme {
  @override
  String get name => 'school';

  @override
  String get displayName => '廃校';

  @override
  Color get backgroundColor => const Color(0xFF0F0F1A);

  @override
  Color get roomFloorColor => const Color(0xFF2A2A4A);

  @override
  Color get roomWallColor => const Color(0xFF1A1A2E);

  @override
  Color get roomBorderColor => const Color(0xFF3A3A5A);

  @override
  Color get coldSpotColor => const Color(0xFF88CCFF);

  @override
  Color get floatingGhostColor => const Color(0xFFAA88FF);

  @override
  Color get vengefulGhostColor => const Color(0xFFFF4444);

  @override
  Color get intruderNormalColor => const Color(0xFFFFAA44);

  @override
  Color get intruderScaredColor => const Color(0xFFFF4444);

  @override
  Color get accentColor => const Color(0xFF4A6A8A);
}
