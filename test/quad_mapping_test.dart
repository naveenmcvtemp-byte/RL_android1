import 'package:flutter_test/flutter_test.dart';
import 'package:rl_playground/logic/quad_mapping.dart';

void main() {
  test('unit square maps to itself', () {
    final m = QuadMapping.fromCorners(
      const QuadPoint(0, 0),
      const QuadPoint(1, 0),
      const QuadPoint(1, 1),
      const QuadPoint(0, 1),
    )!;
    final p = m.map(0.3, 0.7);
    expect(p.x, closeTo(0.3, 1e-12));
    expect(p.y, closeTo(0.7, 1e-12));
  });

  test('trapezoid: corners exact, centre at the diagonals crossing', () {
    final m = QuadMapping.fromCorners(
      const QuadPoint(0, 0),
      const QuadPoint(4, 0),
      const QuadPoint(3, 2),
      const QuadPoint(1, 2),
    )!;
    final c1 = m.map(1, 0);
    expect(c1.x, closeTo(4, 1e-12));
    expect(c1.y, closeTo(0, 1e-12));
    final c2 = m.map(1, 1);
    expect(c2.x, closeTo(3, 1e-12));
    expect(c2.y, closeTo(2, 1e-12));
    final c3 = m.map(0, 1);
    expect(c3.x, closeTo(1, 1e-12));
    expect(c3.y, closeTo(2, 1e-12));
    final centre = m.map(0.5, 0.5);
    expect(centre.x, closeTo(2, 1e-12));
    expect(centre.y, closeTo(4 / 3, 1e-12));
  });

  test('degenerate shape gives null', () {
    final m = QuadMapping.fromCorners(
      const QuadPoint(0, 0),
      const QuadPoint(1, 0),
      const QuadPoint(2, 0),
      const QuadPoint(3, 0),
    );
    expect(m, isNull);
  });
}
