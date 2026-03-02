import 'package:flutter/material.dart';
import 'piece.dart';

class ChessBoard extends StatefulWidget {
  const ChessBoard({Key? key}) : super(key: key);

  @override
  State<ChessBoard> createState() => _ChessBoardState();
}

class _ChessBoardState extends State<ChessBoard> {
  late List<ChessPiece?> board;
  int? selectedSquare;
  List<int> validMoves = [];
  ChessPieceColor currentTurn = ChessPieceColor.white;
  String? gameStatus; // null = playing, "checkmate", "stalemate"
  ChessPieceColor? winner;

  @override
  void initState() {
    super.initState();
    _initializeBoard();
  }

  void _initializeBoard() {
    board = List.filled(64, null);

    // Initialize pawns
    for (int i = 0; i < 8; i++) {
      board[8 + i] = ChessPiece(
        type: ChessPieceType.pawn,
        color: ChessPieceColor.white,
      );
      board[48 + i] = ChessPiece(
        type: ChessPieceType.pawn,
        color: ChessPieceColor.black,
      );
    }

    // Initialize rooks
    board[0] = ChessPiece(type: ChessPieceType.rook, color: ChessPieceColor.white);
    board[7] = ChessPiece(type: ChessPieceType.rook, color: ChessPieceColor.white);
    board[56] = ChessPiece(type: ChessPieceType.rook, color: ChessPieceColor.black);
    board[63] = ChessPiece(type: ChessPieceType.rook, color: ChessPieceColor.black);

    // Initialize knights
    board[1] = ChessPiece(type: ChessPieceType.knight, color: ChessPieceColor.white);
    board[6] = ChessPiece(type: ChessPieceType.knight, color: ChessPieceColor.white);
    board[57] = ChessPiece(type: ChessPieceType.knight, color: ChessPieceColor.black);
    board[62] = ChessPiece(type: ChessPieceType.knight, color: ChessPieceColor.black);

    // Initialize bishops
    board[2] = ChessPiece(type: ChessPieceType.bishop, color: ChessPieceColor.white);
    board[5] = ChessPiece(type: ChessPieceType.bishop, color: ChessPieceColor.white);
    board[58] = ChessPiece(type: ChessPieceType.bishop, color: ChessPieceColor.black);
    board[61] = ChessPiece(type: ChessPieceType.bishop, color: ChessPieceColor.black);

    // Initialize queens
    board[3] = ChessPiece(type: ChessPieceType.queen, color: ChessPieceColor.white);
    board[59] = ChessPiece(type: ChessPieceType.queen, color: ChessPieceColor.black);

    // Initialize kings
    board[4] = ChessPiece(type: ChessPieceType.king, color: ChessPieceColor.white);
    board[60] = ChessPiece(type: ChessPieceType.king, color: ChessPieceColor.black);
  }

  void _onSquareTapped(int index) {
    // Don't allow moves if game is over
    if (gameStatus != null) return;
    
    setState(() {
      if (selectedSquare == null) {
        // Select piece if there's one on this square AND it's the correct color's turn
        if (board[index] != null && board[index]!.color == currentTurn) {
          selectedSquare = index;
          validMoves = _calculateValidMoves(index);
        }
      } else {
        // Try to move piece
        if (validMoves.contains(index)) {
          _movePiece(selectedSquare!, index);
          
          // Switch turns after successful move
          currentTurn = currentTurn == ChessPieceColor.white 
              ? ChessPieceColor.black 
              : ChessPieceColor.white;
          
          // Check game status after move
          _checkGameStatus();
        }
        selectedSquare = null;
        validMoves = [];
      }
    });
  }

  void _movePiece(int from, int to) {
    final capturedPiece = board[to];
    
    board[to] = board[from];
    board[from] = null;
    
    // Show capture notification
    if (capturedPiece != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Captured ${capturedPiece.type.name}!'),
          duration: const Duration(seconds: 1),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<int> _calculateValidMoves(int index) {
    final moves = <int>[];
    final piece = board[index];

    if (piece == null) return moves;

    final row = index ~/ 8;
    final col = index % 8;

    switch (piece.type) {
      case ChessPieceType.pawn:
        _addPawnMoves(moves, row, col, piece, index);
        break;

      case ChessPieceType.rook:
        final directions = [
          [-1, 0], // Up
          [1, 0],  // Down
          [0, -1], // Left
          [0, 1],  // Right
        ];
        _addLineMoves(moves, row, col, directions, piece);
        break;

      case ChessPieceType.knight:
        _addKnightMoves(moves, row, col, piece);
        break;

      case ChessPieceType.bishop:
        final directions = [
          [-1, -1], // Up-Left
          [-1, 1],  // Up-Right
          [1, -1],  // Down-Left
          [1, 1],   // Down-Right
        ];
        _addLineMoves(moves, row, col, directions, piece);
        break;

      case ChessPieceType.queen:
        final directions = [
          [-1, 0], [1, 0], [0, -1], [0, 1],     // Rook moves
          [-1, -1], [-1, 1], [1, -1], [1, 1],   // Bishop moves
        ];
        _addLineMoves(moves, row, col, directions, piece);
        break;

      case ChessPieceType.king:
        _addKingMoves(moves, row, col, piece);
        break;
    }

    return moves;
  }

  // Helper method for pieces that move in straight lines
  void _addLineMoves(
    List<int> moves,
    int row,
    int col,
    List<List<int>> directions,
    ChessPiece piece,
  ) {
    for (var direction in directions) {
      int dr = direction[0];
      int dc = direction[1];
      int distance = 1;

      while (true) {
        final newRow = row + (dr * distance);
        final newCol = col + (dc * distance);

        // Fixed: Changed > to >= for proper boundary check
        if (newRow < 0 || newRow >= 8 || newCol < 0 || newCol >= 8) {
          break;
        }

        final newIndex = newRow * 8 + newCol;

        if (board[newIndex] == null) {
          moves.add(newIndex);
          distance++;
        } else if (board[newIndex]!.color != piece.color) {
          moves.add(newIndex);
          break;
        } else {
          break;
        }
      }
    }
  }

  // Helper method for King movement (moves one square in any direction)
  void _addKingMoves(
    List<int> moves,
    int row,
    int col,
    ChessPiece piece,
  ) {
    for (int dr = -1; dr <= 1; dr++) {
      for (int dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;

        final newRow = row + dr;
        final newCol = col + dc;

        if (newRow >= 0 && newRow < 8 && newCol >= 0 && newCol < 8) {
          final newIndex = newRow * 8 + newCol;
          if (board[newIndex] == null ||
              board[newIndex]!.color != piece.color) {
            moves.add(newIndex);
          }
        }
      }
    }
  }

  // Helper method for Knight movement (L-shape)
  void _addKnightMoves(
    List<int> moves,
    int row,
    int col,
    ChessPiece piece,
  ) {
    final knightMoves = [
      [-2, -1], [-2, 1],
      [-1, -2], [-1, 2],
      [1, -2], [1, 2],
      [2, -1], [2, 1],
    ];

    for (var move in knightMoves) {
      final newRow = row + move[0];
      final newCol = col + move[1];

      if (newRow >= 0 && newRow < 8 && newCol >= 0 && newCol < 8) {
        final newIndex = newRow * 8 + newCol;
        if (board[newIndex] == null ||
            board[newIndex]!.color != piece.color) {
          moves.add(newIndex);
        }
      }
    }
  }

  // Helper method for Pawn movement
  void _addPawnMoves(
    List<int> moves,
    int row,
    int col,
    ChessPiece piece,
    int currentIndex,
  ) {
    // White pawns move UP the board (increasing row numbers, positive direction)
    // Black pawns move DOWN the board (decreasing row numbers, negative direction)
    final direction = piece.color == ChessPieceColor.white ? 1 : -1;
    
    // White pawns start at row 1 (indices 8-15), Black at row 6 (indices 48-55)
    final startRow = piece.color == ChessPieceColor.white ? 1 : 6;

    // Move forward 1 square
    final oneStep = currentIndex + (direction * 8);
    if (oneStep >= 0 && oneStep < 64 && board[oneStep] == null) {
      moves.add(oneStep);

      // Move forward 2 squares from starting position
      if (row == startRow) {
        final twoStep = currentIndex + (direction * 16);
        if (board[twoStep] == null) {
          moves.add(twoStep);
        }
      }
    }

    // Capture diagonally
    final captureOffsets = [direction * 8 - 1, direction * 8 + 1];
    for (var offset in captureOffsets) {
      final targetIndex = currentIndex + offset;
      if (targetIndex >= 0 && targetIndex < 64) {
        final targetRow = targetIndex ~/ 8;
        final targetCol = targetIndex % 8;

        // Make sure we didn't wrap around the board
        if ((targetRow - row).abs() == 1 && (targetCol - col).abs() == 1) {
          if (board[targetIndex] != null &&
              board[targetIndex]!.color != piece.color) {
            moves.add(targetIndex);
          }
        }
      }
    }
  }

  Color _getSquareColor(int index, int row, int col) {
    if (selectedSquare == index) {
      return Colors.yellow.shade700;
    }
    if (validMoves.contains(index)) {
      return Colors.green.shade300;
    }
    
    // Highlight king if in check
    final piece = board[index];
    if (piece != null && 
        piece.type == ChessPieceType.king && 
        piece.color == currentTurn &&
        _isKingInCheck(currentTurn)) {
      return Colors.red.shade400;
    }
    
    final isBlackSquare = (row + col) % 2 == 1;
    return isBlackSquare ? Colors.brown.shade600 : Colors.brown.shade100;
  }

  // Check if the king of given color is in check
  bool _isKingInCheck(ChessPieceColor kingColor) {
    // Find the king's position
    int? kingIndex;
    for (int i = 0; i < 64; i++) {
      if (board[i]?.type == ChessPieceType.king && 
          board[i]?.color == kingColor) {
        kingIndex = i;
        break;
      }
    }
    
    if (kingIndex == null) return false;
    
    // Check if any opponent piece can attack the king
    final opponentColor = kingColor == ChessPieceColor.white 
        ? ChessPieceColor.black 
        : ChessPieceColor.white;
    
    for (int i = 0; i < 64; i++) {
      if (board[i]?.color == opponentColor) {
        final moves = _calculateValidMoves(i);
        if (moves.contains(kingIndex)) {
          return true; // King is under attack
        }
      }
    }
    
    return false;
  }

  // Check if player has any legal moves
  bool _hasLegalMoves(ChessPieceColor color) {
    for (int i = 0; i < 64; i++) {
      if (board[i]?.color == color) {
        final moves = _calculateValidMoves(i);
        if (moves.isNotEmpty) {
          return true;
        }
      }
    }
    return false;
  }

  // Check game status after each move
  void _checkGameStatus() {
    final inCheck = _isKingInCheck(currentTurn);
    final hasLegalMoves = _hasLegalMoves(currentTurn);
    
    if (!hasLegalMoves) {
      if (inCheck) {
        // Checkmate - opponent wins!
        gameStatus = 'checkmate';
        winner = currentTurn == ChessPieceColor.white 
            ? ChessPieceColor.black 
            : ChessPieceColor.white;
        _showGameOverDialog('Checkmate!', '${winner == ChessPieceColor.white ? "White" : "Black"} wins!');
      } else {
        // Stalemate - it's a draw
        gameStatus = 'stalemate';
        _showGameOverDialog('Stalemate!', 'The game is a draw.');
      }
    } else if (inCheck) {
      // Just in check, not checkmate
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${currentTurn == ChessPieceColor.white ? "White" : "Black"} is in check!'),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  // Show game over dialog
  void _showGameOverDialog(String title, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                _initializeBoard();
                currentTurn = ChessPieceColor.white;
                gameStatus = null;
                winner = null;
                selectedSquare = null;
                validMoves = [];
              });
            },
            child: const Text('New Game'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade800,
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Chess Game'),
            if (gameStatus == null)
              Text(
                '${currentTurn == ChessPieceColor.white ? "White" : "Black"}\'s Turn',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.normal),
              )
            else if (gameStatus == 'checkmate')
              Text(
                'Checkmate! ${winner == ChessPieceColor.white ? "White" : "Black"} wins!',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.yellow),
              )
            else if (gameStatus == 'stalemate')
              const Text(
                'Stalemate - Draw!',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.yellow),
              ),
          ],
        ),
        centerTitle: true,
        backgroundColor: Colors.brown.shade700,
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            padding: const EdgeInsets.all(16),
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 8,
              ),
              itemCount: 64,
              itemBuilder: (context, index) {
                final row = index ~/ 8;
                final col = index % 8;
                final piece = board[index];

                return GestureDetector(
                  onTap: () => _onSquareTapped(index),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _getSquareColor(index, row, col),
                      border: Border.all(color: Colors.black12, width: 0.5),
                    ),
                    child: Center(
                      child: piece == null
                          ? const SizedBox.shrink()
                          : Text(
                              piece.getSymbol(),
                              style: TextStyle(
                                fontSize: 48,
                                height: 1.0,
                                fontWeight: FontWeight.bold,
                                color: piece.color == ChessPieceColor.white
                                    ? Colors.white
                                    : Colors.black,
                                shadows: [
                                  Shadow(
                                    offset: const Offset(0, 0),
                                    blurRadius: 3,
                                    color: piece.color == ChessPieceColor.white
                                        ? Colors.black
                                        : Colors.white,
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}