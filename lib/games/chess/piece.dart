enum ChessPieceType {
  king,
  queen,
  rook,
  bishop,
  knight,
  pawn,
}

enum ChessPieceColor {
  white,
  black,
}

class ChessPiece {
  final ChessPieceType type;
  final ChessPieceColor color;

  ChessPiece({required this.type, required this.color});

  String getSymbol() {
    switch (type) {
      case ChessPieceType.king:
        return color == ChessPieceColor.white ? '♔' : '♚';
      case ChessPieceType.queen:
        return color == ChessPieceColor.white ? '♕' : '♛';
      case ChessPieceType.rook:
        return color == ChessPieceColor.white ? '♖' : '♜';
      case ChessPieceType.bishop:
        return color == ChessPieceColor.white ? '♗' : '♝';
      case ChessPieceType.knight:
        return color == ChessPieceColor.white ? '♘' : '♞';
      case ChessPieceType.pawn:
        return color == ChessPieceColor.white ? '♙' : '♟';
    }       
  }
}