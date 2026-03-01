class Either<L, R> { // I love rust btw so i wanted to have smth like 
  final L? _left;
  final R? _right;

  Either.left(L left)
      : _left = left,
        _right = null;

  Either.right(R right)
      : _left = null,
        _right = right;

  bool get isLeft => _left != null;
  bool get isRight => _right != null;

  T fold<T>(T Function(L left) leftFn, T Function(R right) rightFn) {
    if (isLeft) {
      return leftFn(_left as L);
    } else {
      return rightFn(_right as R);
    }
  }
}

Either<L, R> Left<L, R>(L value) => Either.left(value);
Either<L, R> Right<L, R>(R value) => Either.right(value);
//TODO: Do research to be sure of the implementation