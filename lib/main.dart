import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'game/shizukura_game.dart';

void main() {
  runApp(const ShizukuraApp());
}

class ShizukuraApp extends StatelessWidget {
  const ShizukuraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'しずかに暮らしたいのに。',
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: GameWidget(game: ShizukuraGame())),
    );
  }
}
