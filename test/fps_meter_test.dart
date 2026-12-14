import 'package:flutter_test/flutter_test.dart';
import 'package:rl_playground/logic/fps_meter.dart';

void main() {
  test('needs two frames', () {
    final m = FpsMeter();
    expect(m.fps, 0);
    m.add(0);
    expect(m.fps, 0);
  });

  test('30 fps from 33.3 ms spacing', () {
    final m = FpsMeter();
    for (var i = 0; i < 10; i++) {
      m.add(i * 33333333);
    }
    // 9 intervals over 299999997 ns
    expect(m.fps, closeTo(30.0, 0.01));
  });

  test('keeps only the window', () {
    final m = FpsMeter(window: 3);
    m.add(0);
    m.add(1000000000); // slow start
    m.add(1100000000);
    m.add(1200000000);
    // window now 1.0 s, 1.1 s, 1.2 s -> 2 intervals over 0.2 s = 10 fps
    expect(m.fps, closeTo(10.0, 1e-9));
  });

  test('non-increasing timestamps give 0', () {
    final m = FpsMeter();
    m.add(5);
    m.add(5);
    expect(m.fps, 0);
  });
}
