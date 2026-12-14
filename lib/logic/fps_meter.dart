/// Frames per second from real camera timestamps (nanoseconds).
library;

class FpsMeter {
  FpsMeter({this.window = 20});

  final int window;
  final List<int> _timestamps = <int>[];

  void add(int timestampNs) {
    _timestamps.add(timestampNs);
    while (_timestamps.length > window) {
      _timestamps.removeAt(0);
    }
  }

  void clear() => _timestamps.clear();

  /// 0 until two frames with increasing timestamps have arrived.
  double get fps {
    if (_timestamps.length < 2) return 0;
    final span = _timestamps.last - _timestamps.first;
    if (span <= 0) return 0;
    return (_timestamps.length - 1) * 1e9 / span;
  }
}
