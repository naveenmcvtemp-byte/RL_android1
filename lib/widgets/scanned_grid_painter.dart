import 'package:flutter/material.dart';

import '../logic/board_mapping.dart';
import '../logic/marker_ids.dart';
import '../logic/scan_aggregator.dart';

/// A simple top-down picture of a scan result: one square per grid cell.
class ScannedGridPainter extends CustomPainter {
  ScannedGridPainter(this.result);

  final ScanResult result;

  @override
  void paint(Canvas canvas, Size size) {
    final n = result.gridSize;
    final cell = size.width / n;

    final byCell = <GridCell, List<int>>{};
    for (final p in result.placements.values) {
      byCell.putIfAbsent(p.cell, () => <int>[]).add(p.markerId);
    }

    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell).deflate(2);
        final ids = byCell[GridCell(r, c)] ?? const <int>[];
        final Color fill;
        final String text;
        if (ids.isEmpty) {
          fill = const Color(0xFFECEFF1);
          text = '';
        } else if (ids.length > 1) {
          fill = const Color(0xFFFF8A80);
          text = ids.map(_short).join('+');
        } else {
          final id = ids.first;
          fill = _colorFor(id);
          text = _short(id);
        }
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), Paint()..color = fill);
        if (text.isNotEmpty) {
          final tp = TextPainter(
            text: TextSpan(
              text: text,
              style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.bold),
            ),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: rect.width);
          tp.paint(canvas, rect.center - Offset(tp.width / 2, tp.height / 2));
        }
      }
    }
  }

  static String _short(int id) {
    final obj = LayoutObject.fromMarkerId(id);
    if (obj != null) return obj.shortLabel;
    if (isObstacleId(id)) return 'X';
    return '?';
  }

  static Color _colorFor(int id) {
    final obj = LayoutObject.fromMarkerId(id);
    if (obj == null) return const Color(0xFF90A4AE); // obstacle
    return obj.isMovable ? const Color(0xFF80D8FF) : const Color(0xFFB9F6CA);
  }

  @override
  bool shouldRepaint(ScannedGridPainter oldDelegate) => oldDelegate.result != result;
}
