/// Board geometry for a standard 15x15 Ludo board.
///
/// Coordinates are (row, col) on the 15x15 grid, row 0 at the top.
///
/// Token "progress" values:
///   -1        token is in the yard (not yet in play)
///   0..50     token is on the shared 52-cell track (relative to its start)
///   51..55    token is in its private home column
///   56        token has reached the centre (finished)
library;

enum PlayerColor { red, green, yellow, blue }

const int yardProgress = -1;
const int lastTrackProgress = 50;
const int finishedProgress = 56;
const int trackLength = 52;

class Cell {
  final int row;
  final int col;
  const Cell(this.row, this.col);

  @override
  bool operator ==(Object other) =>
      other is Cell && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => 'Cell($row, $col)';
}

/// The 52 shared track cells in clockwise order, starting at Red's start cell.
final List<Cell> trackCells = _buildTrack();

List<Cell> _buildTrack() {
  final cells = <Cell>[];
  void line(int r0, int c0, int r1, int c1) {
    final dr = (r1 - r0).sign;
    final dc = (c1 - c0).sign;
    var r = r0;
    var c = c0;
    while (true) {
      cells.add(Cell(r, c));
      if (r == r1 && c == c1) break;
      r += dr;
      c += dc;
    }
  }

  line(6, 1, 6, 5);
  line(5, 6, 0, 6);
  line(0, 7, 0, 8);
  line(1, 8, 5, 8);
  line(6, 9, 6, 14);
  line(7, 14, 8, 14);
  line(8, 13, 8, 9);
  line(9, 8, 14, 8);
  line(14, 7, 14, 6);
  line(13, 6, 9, 6);
  line(8, 5, 8, 0);
  line(7, 0, 6, 0);
  return cells;
}

/// Index into [trackCells] of each colour's start cell.
const Map<PlayerColor, int> startIndex = {
  PlayerColor.red: 0,
  PlayerColor.green: 13,
  PlayerColor.yellow: 26,
  PlayerColor.blue: 39,
};

/// Track indices where tokens cannot be captured (start cells + star cells).
const Set<int> safeTrackIndices = {0, 8, 13, 21, 26, 34, 39, 47};

/// Index into [trackCells] for a token at track [progress] (0..50).
int trackIndex(PlayerColor color, int progress) =>
    (startIndex[color]! + progress) % trackLength;

/// The five private home-column cells for each colour (progress 51..55).
final Map<PlayerColor, List<Cell>> homeColumns = {
  PlayerColor.red: [for (var c = 1; c <= 5; c++) Cell(7, c)],
  PlayerColor.green: [for (var r = 1; r <= 5; r++) Cell(r, 7)],
  PlayerColor.yellow: [for (var c = 13; c >= 9; c--) Cell(7, c)],
  PlayerColor.blue: [for (var r = 13; r >= 9; r--) Cell(r, 7)],
};

/// Top-left cell of each colour's 6x6 yard.
const Map<PlayerColor, Cell> yardOrigin = {
  PlayerColor.red: Cell(0, 0),
  PlayerColor.green: Cell(0, 9),
  PlayerColor.yellow: Cell(9, 9),
  PlayerColor.blue: Cell(9, 0),
};

/// Continuous centre (row, col) of a token, in grid units where the centre of
/// cell (r, c) is (r + 0.5, c + 0.5).
({double row, double col}) tokenCenter(
  PlayerColor color,
  int tokenIndex,
  int progress,
) {
  if (progress == yardProgress) {
    final o = yardOrigin[color]!;
    final dr = tokenIndex < 2 ? 2.0 : 4.0;
    final dc = tokenIndex.isEven ? 2.0 : 4.0;
    return (row: o.row + dr, col: o.col + dc);
  }
  if (progress == finishedProgress) {
    // Park finished tokens in the centre triangle of their colour.
    const offsets = {
      PlayerColor.red: (row: 7.5, col: 6.8),
      PlayerColor.green: (row: 6.8, col: 7.5),
      PlayerColor.yellow: (row: 7.5, col: 8.2),
      PlayerColor.blue: (row: 8.2, col: 7.5),
    };
    return offsets[color]!;
  }
  final Cell cell;
  if (progress <= lastTrackProgress) {
    cell = trackCells[trackIndex(color, progress)];
  } else {
    cell = homeColumns[color]![progress - lastTrackProgress - 1];
  }
  return (row: cell.row + 0.5, col: cell.col + 0.5);
}
