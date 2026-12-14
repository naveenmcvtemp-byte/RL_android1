/// Board coordinates (0..1) to grid cells.
library;

class GridCell implements Comparable<GridCell> {
  const GridCell(this.row, this.col);
  final int row;
  final int col;

  @override
  bool operator ==(Object other) => other is GridCell && other.row == row && other.col == col;

  @override
  int get hashCode => row * 1000 + col;

  @override
  int compareTo(GridCell other) => row != other.row ? row - other.row : col - other.col;

  @override
  String toString() => 'row ${row + 1}, col ${col + 1}';
}

/// Default allowance for marker centres that land slightly outside the board
/// because of detection noise (3% of the board width).
const double defaultEdgeTolerance = 0.03;

/// Returns the grid cell for board point (u, v), or null when the point is
/// outside the board by more than [tolerance].
GridCell? cellForBoardPoint(double u, double v, int gridSize, {double tolerance = defaultEdgeTolerance}) {
  if (gridSize <= 0) {
    throw ArgumentError.value(gridSize, 'gridSize', 'must be positive');
  }
  if (u.isNaN || v.isNaN) return null;
  if (u < -tolerance || u > 1 + tolerance || v < -tolerance || v > 1 + tolerance) {
    return null;
  }
  return GridCell(_index(v, gridSize), _index(u, gridSize));
}

int _index(double t, int n) {
  var i = (t * n).floor();
  if (i < 0) i = 0;
  if (i > n - 1) i = n - 1;
  return i;
}
