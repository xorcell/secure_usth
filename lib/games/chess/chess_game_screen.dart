import 'package:flutter/material.dart';
import 'chess_board.dart';

class ChessGameScreen extends StatelessWidget {
  const ChessGameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chess')),
      body: const ChessBoard(),
    );
    //return ChessBoard();
  }
}
