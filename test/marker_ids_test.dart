import 'package:flutter_test/flutter_test.dart';
import 'package:rl_playground/logic/marker_ids.dart';

void main() {
  test('object IDs 1-5 map to the five layout objects', () {
    expect(LayoutObject.fromMarkerId(1), LayoutObject.input);
    expect(LayoutObject.fromMarkerId(2), LayoutObject.machineA);
    expect(LayoutObject.fromMarkerId(3), LayoutObject.machineB);
    expect(LayoutObject.fromMarkerId(4), LayoutObject.storage);
    expect(LayoutObject.fromMarkerId(5), LayoutObject.output);
    expect(LayoutObject.fromMarkerId(6), isNull);
  });

  test('only the two machines are movable', () {
    final movable = LayoutObject.values.where((o) => o.isMovable).toList();
    expect(movable, [LayoutObject.machineA, LayoutObject.machineB]);
  });

  test('roles', () {
    expect(roleOf(3), MarkerRole.object);
    expect(roleOf(10), MarkerRole.corner);
    expect(roleOf(13), MarkerRole.corner);
    expect(roleOf(20), MarkerRole.obstacle);
    expect(roleOf(29), MarkerRole.obstacle);
    expect(roleOf(30), MarkerRole.unknown);
    expect(roleOf(0), MarkerRole.unknown);
  });

  test('labels', () {
    expect(markerLabel(2), 'Machine A');
    expect(markerLabel(12), 'Corner bottom-right');
    expect(markerLabel(21), 'Obstacle 21');
    expect(markerLabel(42), 'Unknown ID 42');
  });
}
