import '../config/balance.dart';

/// Result of recovering an absence from a persisted departure timestamp.
class AbsenceRecovery {
  /// Sanitised absence in seconds (>= 0, capped).
  final double seconds;

  /// True if the raw measurement was anomalous (negative / absurd) and was
  /// clamped. Callers may log this in debug mode (spec §17).
  final bool anomalous;

  const AbsenceRecovery(this.seconds, this.anomalous);
}

/// Compute wall-clock absence between a saved [departureEpochMs] and
/// [nowEpochMs], defending against duplicate callbacks, negative durations,
/// device clock changes and absurd values (spec §17).
AbsenceRecovery recoverAbsence(int departureEpochMs, int nowEpochMs) {
  final rawMs = nowEpochMs - departureEpochMs;
  if (rawMs <= 0) {
    // Clock moved backwards or duplicate resume: treat as zero absence.
    return AbsenceRecovery(0, rawMs < 0);
  }
  final rawSeconds = rawMs / 1000.0;
  if (rawSeconds > Balance.maxSaneAbsenceSeconds) {
    return AbsenceRecovery(Balance.maxSaneAbsenceSeconds.toDouble(), true);
  }
  return AbsenceRecovery(rawSeconds, false);
}
