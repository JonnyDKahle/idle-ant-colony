/// Time abstraction so simulation logic is testable without real waits.
///
/// [wallEpochMs] is wall-clock time (used for measuring background absence).
/// [monotonicMicros] is a monotonic source (used for foreground progression)
/// that never runs backwards even if the device clock changes.
abstract class Clock {
  int wallEpochMs();
  int monotonicMicros();
}

/// Production clock backed by the real device.
class SystemClock implements Clock {
  const SystemClock();

  @override
  int wallEpochMs() => DateTime.now().millisecondsSinceEpoch;

  @override
  int monotonicMicros() => _stopwatch.elapsedMicroseconds;

  static final Stopwatch _stopwatch = Stopwatch()..start();
}

/// Deterministic clock for tests. Advance time explicitly.
class FakeClock implements Clock {
  FakeClock({int wallEpochMs = 0, int monotonicMicros = 0})
      : _wall = wallEpochMs,
        _mono = monotonicMicros;

  int _wall;
  int _mono;

  @override
  int wallEpochMs() => _wall;

  @override
  int monotonicMicros() => _mono;

  /// Advance both clocks by [seconds].
  void advance(double seconds) {
    final ms = (seconds * 1000).round();
    _wall += ms;
    _mono += ms * 1000;
  }

  /// Advance only wall-clock time (simulate a device clock jump / absence
  /// while the app process is suspended).
  void advanceWallOnly(double seconds) {
    _wall += (seconds * 1000).round();
  }

  void setWallEpochMs(int value) => _wall = value;
}
