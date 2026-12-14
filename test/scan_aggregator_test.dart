import 'package:flutter_test/flutter_test.dart';
import 'package:rl_playground/logic/board_mapping.dart';
import 'package:rl_playground/logic/detection_frame.dart';
import 'package:rl_playground/logic/marker_ids.dart';
import 'package:rl_playground/logic/scan_aggregator.dart';

const _quad = [MarkerPoint(0, 0), MarkerPoint(0.1, 0), MarkerPoint(0.1, 0.1), MarkerPoint(0, 0.1)];

DetectedMarker _m(int id) => DetectedMarker(id: id, center: const MarkerPoint(0.5, 0.5), corners: _quad);

/// A frame where the board was found and the given markers sit at (u, v).
DetectionFrame _boardFrame(List<BoardPoint> points, {List<int> extraIds = const []}) {
  final ids = <int>[...boardCornerIds, ...points.map((p) => p.id), ...extraIds];
  return DetectionFrame(
    frameWidth: 960,
    frameHeight: 1280,
    timestampNs: 0,
    processingMs: 0,
    markers: ids.map(_m).toList(),
    boardFound: true,
    boardPoints: points,
  );
}

DetectionFrame _noBoardFrame() => DetectionFrame(
      frameWidth: 960,
      frameHeight: 1280,
      timestampNs: 0,
      processingMs: 0,
      markers: [_m(1)],
      boardFound: false,
      boardPoints: const [],
    );

/// All five objects on distinct cells of a 5x5 grid.
List<BoardPoint> _allObjects() => const [
      BoardPoint(1, 0.1, 0.1), // row 0 col 0
      BoardPoint(2, 0.5, 0.1), // row 0 col 2
      BoardPoint(3, 0.5, 0.5), // row 2 col 2
      BoardPoint(4, 0.9, 0.5), // row 2 col 4
      BoardPoint(5, 0.9, 0.9), // row 4 col 4
    ];

void main() {
  test('no frames: board not found, all objects missing', () {
    final r = ScanAggregator().summarize(5);
    expect(r.boardFound, isFalse);
    expect(r.isComplete, isFalse);
    expect(r.missingObjects.length, 5);
    expect(r.framesUsed, 0);
  });

  test('frames without the board do not place anything', () {
    final agg = ScanAggregator()..add(_noBoardFrame())..add(_noBoardFrame());
    final r = agg.summarize(5);
    expect(r.framesUsed, 2);
    expect(r.boardFrames, 0);
    expect(r.placements, isEmpty);
  });

  test('complete layout from consistent frames', () {
    final agg = ScanAggregator();
    for (var i = 0; i < 3; i++) {
      agg.add(_boardFrame(_allObjects()));
    }
    final r = agg.summarize(5);
    expect(r.isComplete, isTrue);
    expect(r.boardFrames, 3);
    expect(r.placements[1]!.cell, const GridCell(0, 0));
    expect(r.placements[2]!.cell, const GridCell(0, 2));
    expect(r.placements[3]!.cell, const GridCell(2, 2));
    expect(r.placements[4]!.cell, const GridCell(2, 4));
    expect(r.placements[5]!.cell, const GridCell(4, 4));
    expect(r.placements[2]!.votes, 3);
    expect(r.placements[2]!.confidence, 1.0);
  });

  test('majority vote wins, ties go to the smaller cell', () {
    final agg = ScanAggregator();
    // Machine A: two frames in row 0 col 2, one in row 0 col 3.
    agg.add(_boardFrame(const [BoardPoint(2, 0.5, 0.1)]));
    agg.add(_boardFrame(const [BoardPoint(2, 0.65, 0.1)]));
    agg.add(_boardFrame(const [BoardPoint(2, 0.5, 0.1)]));
    // Machine B: one frame each in row 1 col 1 and row 1 col 0 -> tie -> col 0.
    agg.add(_boardFrame(const [BoardPoint(3, 0.3, 0.3)]));
    agg.add(_boardFrame(const [BoardPoint(3, 0.1, 0.3)]));
    final r = agg.summarize(5);
    expect(r.placements[2]!.cell, const GridCell(0, 2));
    expect(r.placements[2]!.votes, 2);
    expect(r.placements[2]!.boardFrames, 5);
    expect(r.placements[2]!.confidence, closeTo(0.4, 1e-9));
    expect(r.placements[3]!.cell, const GridCell(1, 0));
    expect(r.missingObjects, [LayoutObject.input, LayoutObject.storage, LayoutObject.output]);
  });

  test('two objects in one cell is a conflict', () {
    final agg = ScanAggregator()
      ..add(_boardFrame(const [
        BoardPoint(1, 0.1, 0.1),
        BoardPoint(2, 0.15, 0.15), // same cell as Input on 5x5
        BoardPoint(3, 0.5, 0.5),
        BoardPoint(4, 0.9, 0.5),
        BoardPoint(5, 0.9, 0.9),
      ]));
    final r = agg.summarize(5);
    expect(r.conflicts, {
      const GridCell(0, 0): [1, 2],
    });
    expect(r.isComplete, isFalse);
  });

  test('markers outside the board, unknown and duplicate IDs are reported', () {
    final agg = ScanAggregator()
      ..add(_boardFrame(
        const [BoardPoint(4, 1.5, 0.5), BoardPoint(21, 0.5, 0.9), BoardPoint(21, 0.1, 0.9)],
        extraIds: const [42, 21],
      ));
    final r = agg.summarize(5);
    expect(r.outsideBoardIds, [4]);
    expect(r.unknownIds, [42]);
    // 21 appears in markers 3 times (2 from points + 1 extra).
    expect(r.duplicateIds, [21]);
    // The first board point for 21 counts: u 0.5 -> col 2, v 0.9 -> row 4.
    expect(r.placements[21]!.cell, const GridCell(4, 2));
    expect(r.obstaclePlacements.map((p) => p.markerId).toList(), [21]);
    expect(r.placements.containsKey(4), isFalse);
    expect(r.missingObjects.contains(LayoutObject.storage), isTrue);
  });

  test('only the last windowSize frames are used', () {
    final agg = ScanAggregator(windowSize: 2);
    agg.add(_boardFrame(const [BoardPoint(2, 0.1, 0.1)])); // dropped
    agg.add(_boardFrame(const [BoardPoint(2, 0.9, 0.9)]));
    agg.add(_boardFrame(const [BoardPoint(2, 0.9, 0.9)]));
    expect(agg.frameCount, 2);
    final r = agg.summarize(5);
    expect(r.placements[2]!.cell, const GridCell(4, 4));
    expect(r.placements[2]!.votes, 2);
  });

  test('grid size changes the cells', () {
    final agg = ScanAggregator()..add(_boardFrame(const [BoardPoint(3, 0.5, 0.5)]));
    expect(agg.summarize(5).placements[3]!.cell, const GridCell(2, 2));
    expect(agg.summarize(4).placements[3]!.cell, const GridCell(2, 2));
    final agg2 = ScanAggregator()..add(_boardFrame(const [BoardPoint(3, 0.45, 0.45)]));
    // 5x5: 2.25 -> 2; 4x4: 1.8 -> 1
    expect(agg2.summarize(5).placements[3]!.cell, const GridCell(2, 2));
    expect(agg2.summarize(4).placements[3]!.cell, const GridCell(1, 1));
  });
}
