import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rl_playground/logic/detection_frame.dart';

void main() {
  test('parses the native map (Float64List, like the real channel)', () {
    final map = <Object?, Object?>{
      'type': 'frame',
      'timestampNs': 123456789,
      'processingMs': 12.5,
      'frameWidth': 960,
      'frameHeight': 1280,
      'markers': Float64List.fromList([
        2, 0.5, 0.4, 0.45, 0.35, 0.55, 0.35, 0.55, 0.45, 0.45, 0.45, //
        10, 0.1, 0.1, 0.05, 0.05, 0.15, 0.05, 0.15, 0.15, 0.05, 0.15,
      ]),
      'boardFound': true,
      'board': Float64List.fromList([2, 0.25, 0.75]),
    };
    final f = DetectionFrame.fromMap(map);
    expect(f.frameWidth, 960);
    expect(f.frameHeight, 1280);
    expect(f.timestampNs, 123456789);
    expect(f.processingMs, 12.5);
    expect(f.markers.length, 2);
    expect(f.markers[0].id, 2);
    expect(f.markers[0].center.x, 0.5);
    expect(f.markers[0].center.y, 0.4);
    expect(f.markers[0].corners.length, 4);
    expect(f.markers[0].corners[2].x, 0.55);
    expect(f.markers[0].corners[2].y, 0.45);
    expect(f.markers[1].id, 10);
    expect(f.boardFound, isTrue);
    expect(f.boardPoints.length, 1);
    expect(f.boardPoints[0].id, 2);
    expect(f.boardPoints[0].u, 0.25);
    expect(f.boardPoints[0].v, 0.75);
    expect(f.missingCornerIds, [11, 12, 13]);
    expect(f.duplicateIds, isEmpty);
    expect(f.centerOf(10)!.x, 0.1);
    expect(f.centerOf(99), isNull);
  });

  test('missing fields give an empty frame, not a crash', () {
    final f = DetectionFrame.fromMap(<Object?, Object?>{});
    expect(f.markers, isEmpty);
    expect(f.boardPoints, isEmpty);
    expect(f.boardFound, isFalse);
    expect(f.missingCornerIds, [10, 11, 12, 13]);
  });

  test('duplicate IDs are reported', () {
    final quad = [0.0, 0.0, 0.1, 0.0, 0.1, 0.1, 0.0, 0.1];
    final f = DetectionFrame.fromMap(<Object?, Object?>{
      'markers': <double>[3, 0.05, 0.05, ...quad, 3, 0.5, 0.5, ...quad, 4, 0.7, 0.7, ...quad],
    });
    expect(f.markers.length, 3);
    expect(f.duplicateIds, {3});
  });
}
