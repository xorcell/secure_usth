import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import 'main.dart';

class RocketGameScreen extends StatelessWidget {
  const RocketGameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Space Shooter')),
      body: GameWidget(game: SpaceShooterGame()),
    );
  }
}
