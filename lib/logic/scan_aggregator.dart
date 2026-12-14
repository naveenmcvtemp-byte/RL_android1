/// Turns the last few camera frames into one scanned layout by voting.
///
/// Only real detections are used: an object that was never seen inside the
/// board is reported as missing, never guessed.
library;

import 'board_mapping.dart';
import 'detection_frame.dart';
import 'marker_ids.dart';

class Placement {
  const Placement({
    required this.markerId,
    required this.cell,
    required this.votes,
    required this.boardFrames,
  });

  final int markerId;
  final GridCell cell;

  /// Frames in which the marker was in [cell].
  final int votes;

  /// Frames in which the board was found (the most votes possible).
  final int boardFrames;

  double get confidence => boardFrames == 0 ? 0 : votes / boardFrames;
}

class ScanResult {
  const ScanResult({
    required this.gridSize,
    required this.framesUsed,
    required this.boardFrames,
    required this.placements,
    required this.missingObjects,
    required this.outsideBoardIds,
    required this.unknownIds,
    required this.duplicateIds,
    required this.conflicts,
  });

  final int gridSize;
  final int framesUsed;
  final int boardFrames;

  /// Objects and obstacles placed on the grid, by marker ID.
  final Map<int, Placement> placements;

  /// Objects never seen inside the board.
  final List<LayoutObject> missingObjects;

  /// Markers seen only outside the board.
  final List<int> outsideBoardIds;

  /// Marker IDs that mean nothing in this app.
  final List<int> unknownIds;

  /// Marker IDs seen twice in the same frame.
  final List<int> duplicateIds;

  /// Cells claimed by more than one marker (cell → marker IDs).
  final Map<GridCell, List<int>> conflicts;

  bool get boardFound => boardFrames > 0;

  bool get isComplete =>
      boardFound && missingObjects.isEmpty && conflicts.isEmpty && duplicateIds.isEmpty;

  List<Placement> get obstaclePlacements =>
      placements.values.where((p) => isObstacleId(p.markerId)).toList()
        ..sort((a, b) => a.markerId - b.markerId);
}

class ScanAggregator {
  ScanAggregator({this.windowSize = 15}) : assert(windowSize > 0);

  /// How many recent frames are kept for voting.
  final int windowSize;

  final List<DetectionFrame> _frames = <DetectionFrame>[];

  int get frameCount => _frames.length;

  void add(DetectionFrame frame) {
    _frames.add(frame);
    while (_frames.length > windowSize) {
      _frames.removeAt(0);
    }
  }

  void clear() => _frames.clear();

  ScanResult summarize(int gridSize) {
    final votes = <int, Map<GridCell, int>>{};
    final outsideIds = <int>{};
    final unknown = <int>{};
    final duplicates = <int>{};
    var boardFrames = 0;

    for (final frame in _frames) {
      duplicates.addAll(frame.duplicateIds);
      for (final m in frame.markers) {
        if (roleOf(m.id) == MarkerRole.unknown) unknown.add(m.id);
      }
      if (!frame.boardFound) continue;
      boardFrames++;

      final seenInFrame = <int>{};
      for (final p in frame.boardPoints) {
        // A duplicated ID only counts once per frame.
        if (!seenInFrame.add(p.id)) continue;
        final role = roleOf(p.id);
        if (role != MarkerRole.object && role != MarkerRole.obstacle) continue;
        final cell = cellForBoardPoint(p.u, p.v, gridSize);
        if (cell == null) {
          outsideIds.add(p.id);
          continue;
        }
        final perCell = votes.putIfAbsent(p.id, () => <GridCell, int>{});
        perCell[cell] = (perCell[cell] ?? 0) + 1;
      }
    }

    final placements = <int, Placement>{};
    votes.forEach((id, perCell) {
      GridCell? bestCell;
      var bestVotes = 0;
      perCell.forEach((cell, n) {
        final current = bestCell;
        if (current == null || n > bestVotes || (n == bestVotes && cell.compareTo(current) < 0)) {
          bestCell = cell;
          bestVotes = n;
        }
      });
      final chosen = bestCell;
      if (chosen != null) {
        placements[id] = Placement(markerId: id, cell: chosen, votes: bestVotes, boardFrames: boardFrames);
      }
    });

    final byCell = <GridCell, List<int>>{};
    for (final p in placements.values) {
      byCell.putIfAbsent(p.cell, () => <int>[]).add(p.markerId);
    }
    final conflicts = <GridCell, List<int>>{};
    byCell.forEach((cell, ids) {
      if (ids.length > 1) conflicts[cell] = ids..sort();
    });

    final missing = LayoutObject.values.where((o) => !placements.containsKey(o.markerId)).toList();
    final outside = outsideIds.where((id) => !placements.containsKey(id)).toList()..sort();

    return ScanResult(
      gridSize: gridSize,
      framesUsed: _frames.length,
      boardFrames: boardFrames,
      placements: placements,
      missingObjects: missing,
      outsideBoardIds: outside,
      unknownIds: unknown.toList()..sort(),
      duplicateIds: duplicates.toList()..sort(),
      conflicts: conflicts,
    );
  }
}
