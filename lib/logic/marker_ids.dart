/// Which printed ArUco marker (dictionary 4x4_50) means what.
library;

/// The five layout objects. Their marker ID is fixed.
enum LayoutObject {
  input(1, 'Input station', 'IN', isMovable: false),
  machineA(2, 'Machine A', 'A', isMovable: true),
  machineB(3, 'Machine B', 'B', isMovable: true),
  storage(4, 'Storage', 'S', isMovable: false),
  output(5, 'Output station', 'OUT', isMovable: false);

  const LayoutObject(this.markerId, this.label, this.shortLabel, {required this.isMovable});

  final int markerId;
  final String label;
  final String shortLabel;
  final bool isMovable;

  static LayoutObject? fromMarkerId(int id) {
    for (final o in LayoutObject.values) {
      if (o.markerId == id) return o;
    }
    return null;
  }
}

enum MarkerRole { object, corner, obstacle, unknown }

/// Board corner markers, in the order top-left, top-right, bottom-right, bottom-left.
/// The centre of each corner marker is the board corner.
const List<int> boardCornerIds = [10, 11, 12, 13];

const Map<int, String> boardCornerNames = {
  10: 'top-left',
  11: 'top-right',
  12: 'bottom-right',
  13: 'bottom-left',
};

/// Obstacle markers use IDs 20 to 29.
const int firstObstacleId = 20;
const int lastObstacleId = 29;

bool isObstacleId(int id) => id >= firstObstacleId && id <= lastObstacleId;

MarkerRole roleOf(int id) {
  if (LayoutObject.fromMarkerId(id) != null) return MarkerRole.object;
  if (boardCornerIds.contains(id)) return MarkerRole.corner;
  if (isObstacleId(id)) return MarkerRole.obstacle;
  return MarkerRole.unknown;
}

/// Short text drawn next to a marker in the camera overlay.
String markerLabel(int id) {
  final obj = LayoutObject.fromMarkerId(id);
  if (obj != null) return obj.label;
  final corner = boardCornerNames[id];
  if (corner != null) return 'Corner $corner';
  if (isObstacleId(id)) return 'Obstacle $id';
  return 'Unknown ID $id';
}
