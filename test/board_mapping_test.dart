import 'package:flutter_test/flutter_test.dart';
import 'package:rl_playground/logic/board_mapping.dart';

void main() {
  test('corners of a 5x5 board', () {
    expect(cellForBoardPoint(0, 0, 5), const GridCell(0, 0));
    expect(cellForBoardPoint(0.99, 0.99, 5), const GridCell(4, 4));
    expect(cellForBoardPoint(1.0, 1.0, 5), const GridCell(4, 4));
  });

  test('u picks the column, v picks the row', () {
    // u 0.5 * 5 = 2.5 -> col 2; v 0.21 * 5 = 1.05 -> row 1
    expect(cellForBoardPoint(0.5, 0.21, 5), const GridCell(1, 2));
    // 4x4: u 0.3 * 4 = 1.2 -> col 1; v 0.8 * 4 = 3.2 -> row 3
    expect(cellForBoardPoint(0.3, 0.8, 4), const GridCell(3, 1));
  });

  test('slightly outside the edge is clamped, far outside is rejected', () {
    expect(cellForBoardPoint(-0.02, 0.5, 5), const GridCell(2, 0));
    expect(cellForBoardPoint(1.02, 0.5, 5), const GridCell(2, 4));
    expect(cellForBoardPoint(-0.1, 0.5, 5), isNull);
    expect(cellForBoardPoint(0.5, 1.2, 5), isNull);
    expect(cellForBoardPoint(0.5, 1.02, 5, tolerance: 0), isNull);
    expect(cellForBoardPoint(double.nan, 0.5, 5), isNull);
  });

  test('invalid grid size throws', () {
    expect(() => cellForBoardPoint(0.5, 0.5, 0), throwsArgumentError);
  });

  test('GridCell equality and ordering', () {
    expect(const GridCell(1, 2) == const GridCell(1, 2), isTrue);
    expect(const GridCell(1, 2).hashCode, const GridCell(1, 2).hashCode);
    expect(const GridCell(0, 4).compareTo(const GridCell(1, 0)), lessThan(0));
    expect(const GridCell(1, 3).compareTo(const GridCell(1, 2)), greaterThan(0));
    expect(const GridCell(1, 2).toString(), 'row 2, col 3');
  });
}
