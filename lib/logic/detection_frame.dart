/// One analysed camera frame, as sent by the native plugin.
library;

import 'marker_ids.dart';

class MarkerPoint {
  const MarkerPoint(this.x, this.y);
  final double x;
  final double y;
}

/// A marker in the upright camera frame. Coordinates are normalized 0..1.
class DetectedMarker {
  const DetectedMarker({required this.id, required this.center, required this.corners});
  final int id;
  final MarkerPoint center;

  /// Four corners in ArUco order (clockwise from the marker's own top-left).
  final List<MarkerPoint> corners;
}

/// A non-corner marker mapped onto the board: u is left→right, v is top→bottom,
/// both 0..1 inside the board.
class BoardPoint {
  const BoardPoint(this.id, this.u, this.v);
  final int id;
  final double u;
  final double v;
}

class DetectionFrame {
  const DetectionFrame({
    required this.frameWidth,
    required this.frameHeight,
    required this.timestampNs,
    required this.processingMs,
    required this.markers,
    required this.boardFound,
    required this.boardPoints,
  });

  final int frameWidth;
  final int frameHeight;
  final int timestampNs;
  final double processingMs;
  final List<DetectedMarker> markers;
  final bool boardFound;
  final List<BoardPoint> boardPoints;

  /// Parses the map sent on the `layout_native/frames` channel.
  /// markers: flat list, 11 numbers per marker (id, cx, cy, x0, y0 .. x3, y3).
  /// board: flat list, 3 numbers per marker (id, u, v).
  factory DetectionFrame.fromMap(Map<Object?, Object?> map) {
    final flatMarkers = _doubles(map['markers']);
    final markers = <DetectedMarker>[];
    for (var o = 0; o + 11 <= flatMarkers.length; o += 11) {
      final corners = <MarkerPoint>[];
      for (var k = 0; k < 4; k++) {
        corners.add(MarkerPoint(flatMarkers[o + 3 + k * 2], flatMarkers[o + 4 + k * 2]));
      }
      markers.add(DetectedMarker(
        id: flatMarkers[o].round(),
        center: MarkerPoint(flatMarkers[o + 1], flatMarkers[o + 2]),
        corners: corners,
      ));
    }

    final flatBoard = _doubles(map['board']);
    final boardPoints = <BoardPoint>[];
    for (var o = 0; o + 3 <= flatBoard.length; o += 3) {
      boardPoints.add(BoardPoint(flatBoard[o].round(), flatBoard[o + 1], flatBoard[o + 2]));
    }

    return DetectionFrame(
      frameWidth: _int(map['frameWidth']),
      frameHeight: _int(map['frameHeight']),
      timestampNs: _int(map['timestampNs']),
      processingMs: _double(map['processingMs']),
      markers: markers,
      boardFound: map['boardFound'] == true,
      boardPoints: boardPoints,
    );
  }

  /// IDs seen more than once in this frame (a misprint or a reflection).
  Set<int> get duplicateIds {
    final seen = <int>{};
    final dups = <int>{};
    for (final m in markers) {
      if (!seen.add(m.id)) dups.add(m.id);
    }
    return dups;
  }

  /// Board corner IDs not seen in this frame, in corner order.
  List<int> get missingCornerIds {
    final seen = markers.map((m) => m.id).toSet();
    return boardCornerIds.where((id) => !seen.contains(id)).toList();
  }

  /// Centre of the given marker (first one if duplicated), or null.
  MarkerPoint? centerOf(int id) {
    for (final m in markers) {
      if (m.id == id) return m.center;
    }
    return null;
  }
}

List<double> _doubles(Object? value) {
  if (value is List) {
    return value.map((e) => (e as num).toDouble()).toList();
  }
  return const <double>[];
}

int _int(Object? value) => value is num ? value.toInt() : 0;

double _double(Object? value) => value is num ? value.toDouble() : 0.0;
