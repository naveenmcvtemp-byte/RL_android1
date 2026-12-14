import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../logic/board_mapping.dart';
import '../logic/detection_frame.dart';
import '../logic/marker_ids.dart';
import '../logic/quad_mapping.dart';

/// Draws detected markers, the board outline and the grid over the camera preview.
/// All frame coordinates are normalized 0..1, so they scale to the widget size.
class MarkerOverlayPainter extends CustomPainter {
  MarkerOverlayPainter({required this.frame, required this.gridSize});

  final DetectionFrame? frame;
  final int gridSize;

  static const Color cornerColor = Color(0xFF00E5FF);
  static const Color objectColor = Color(0xFF00E676);
  static const Color obstacleColor = Color(0xFFFFAB00);
  static const Color problemColor = Color(0xFFFF1744);

  @override
  void paint(Canvas canvas, Size size) {
    final f = frame;
    if (f == null) return;

    _paintBoard(canvas, size, f);

    final duplicates = f.duplicateIds;
    final cellById = <int, GridCell>{};
    for (final p in f.boardPoints) {
      final cell = cellForBoardPoint(p.u, p.v, gridSize);
      if (cell != null) cellById.putIfAbsent(p.id, () => cell);
    }

    for (final m in f.markers) {
      final role = roleOf(m.id);
      var color = switch (role) {
        MarkerRole.corner => cornerColor,
        MarkerRole.object => objectColor,
        MarkerRole.obstacle => obstacleColor,
        MarkerRole.unknown => problemColor,
      };
      var label = markerLabel(m.id);
      if (duplicates.contains(m.id)) {
        color = problemColor;
        label = '$label (seen twice!)';
      } else if (role == MarkerRole.object || role == MarkerRole.obstacle) {
        final cell = cellById[m.id];
        if (f.boardFound && cell == null) {
          color = problemColor;
          label = '$label (outside board)';
        } else if (cell != null) {
          label = '$label · r${cell.row + 1} c${cell.col + 1}';
        }
      }
      _paintMarker(canvas, size, m, color, label);
    }
  }

  void _paintBoard(Canvas canvas, Size size, DetectionFrame f) {
    final pts = <QuadPoint>[];
    for (final id in boardCornerIds) {
      final c = f.centerOf(id);
      if (c == null) return;
      pts.add(QuadPoint(c.x * size.width, c.y * size.height));
    }
    final mapping = QuadMapping.fromCorners(pts[0], pts[1], pts[2], pts[3]);
    if (mapping == null) return;

    final gridPaint = Paint()
      ..color = cornerColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 1; i < gridSize; i++) {
      final t = i / gridSize;
      _line(canvas, mapping.map(t, 0), mapping.map(t, 1), gridPaint);
      _line(canvas, mapping.map(0, t), mapping.map(1, t), gridPaint);
    }

    final outline = Path()
      ..moveTo(pts[0].x, pts[0].y)
      ..lineTo(pts[1].x, pts[1].y)
      ..lineTo(pts[2].x, pts[2].y)
      ..lineTo(pts[3].x, pts[3].y)
      ..close();
    canvas.drawPath(
      outline,
      Paint()
        ..color = cornerColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _line(Canvas canvas, QuadPoint a, QuadPoint b, Paint paint) {
    canvas.drawLine(Offset(a.x, a.y), Offset(b.x, b.y), paint);
  }

  void _paintMarker(Canvas canvas, Size size, DetectedMarker m, Color color, String label) {
    final path = Path();
    for (var k = 0; k < m.corners.length; k++) {
      final p = Offset(m.corners[k].x * size.width, m.corners[k].y * size.height);
      if (k == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width * 0.6);
    final center = Offset(m.center.x * size.width, m.center.y * size.height);
    final rawTopLeft = center - Offset(tp.width / 2, tp.height + 18);
    final maxX = math.max(0.0, size.width - tp.width);
    final maxY = math.max(0.0, size.height - tp.height);
    final topLeft = Offset(
      math.min(math.max(rawTopLeft.dx, 0.0), maxX),
      math.min(math.max(rawTopLeft.dy, 0.0), maxY),
    );
    final bg = RRect.fromRectAndRadius(
      Rect.fromLTWH(topLeft.dx - 4, topLeft.dy - 2, tp.width + 8, tp.height + 4),
      const Radius.circular(4),
    );
    canvas.drawRRect(bg, Paint()..color = color.withValues(alpha: 0.85));
    tp.paint(canvas, topLeft);
  }

  @override
  bool shouldRepaint(MarkerOverlayPainter oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.gridSize != gridSize;
}
