/// Maps the unit square (board coordinates u, v in 0..1) onto a four-sided
/// shape in the camera image (projective mapping, Heckbert's square-to-quad).
/// Used to draw the grid lines over the camera preview.
library;

class QuadPoint {
  const QuadPoint(this.x, this.y);
  final double x;
  final double y;
}

class QuadMapping {
  QuadMapping._(this._a, this._b, this._c, this._d, this._e, this._f, this._g, this._h);

  final double _a, _b, _c, _d, _e, _f, _g, _h;

  /// Corners in order: (0,0) top-left, (1,0) top-right, (1,1) bottom-right,
  /// (0,1) bottom-left. Returns null when the shape is degenerate.
  static QuadMapping? fromCorners(QuadPoint p0, QuadPoint p1, QuadPoint p2, QuadPoint p3) {
    final dx1 = p1.x - p2.x;
    final dx2 = p3.x - p2.x;
    final dx3 = p0.x - p1.x + p2.x - p3.x;
    final dy1 = p1.y - p2.y;
    final dy2 = p3.y - p2.y;
    final dy3 = p0.y - p1.y + p2.y - p3.y;
    final den = dx1 * dy2 - dx2 * dy1;
    if (den.abs() < 1e-12) return null;
    final g = (dx3 * dy2 - dx2 * dy3) / den;
    final h = (dx1 * dy3 - dx3 * dy1) / den;
    final a = p1.x - p0.x + g * p1.x;
    final b = p3.x - p0.x + h * p3.x;
    final d = p1.y - p0.y + g * p1.y;
    final e = p3.y - p0.y + h * p3.y;
    return QuadMapping._(a, b, p0.x, d, e, p0.y, g, h);
  }

  QuadPoint map(double u, double v) {
    final w = _g * u + _h * v + 1;
    return QuadPoint((_a * u + _b * v + _c) / w, (_d * u + _e * v + _f) / w);
  }
}
