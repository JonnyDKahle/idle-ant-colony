/// Human-readable formatting helpers for the summary / high-score screens.
class Format {
  const Format._();

  /// e.g. 45s -> "45s", 754s -> "12m 34s", 5400s -> "1h 30m".
  static String duration(num seconds) {
    final s = seconds.floor().clamp(0, 1 << 31);
    if (s < 60) return '${s}s';
    if (s < 3600) {
      final m = s ~/ 60;
      final rem = s % 60;
      return '${m}m ${rem.toString().padLeft(2, '0')}s';
    }
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  static String percent(num value) => '${value.round()}%';
}
