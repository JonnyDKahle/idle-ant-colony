import 'dart:math' as math;

import '../../../core/config/balance.dart';

/// Result of converting an absence into a termite wave (spec §7).
class TermiteWave {
  /// Number of termites to spawn this wave (0..[Balance.maxTermiteWave]).
  final int count;

  /// Fractional termite progress to carry forward to the next absence.
  final double remainingProgress;

  const TermiteWave(this.count, this.remainingProgress);

  bool get isEmpty => count == 0;
}

/// Deterministic outcome of worker-vs-termite combat (spec §10).
class CombatResult {
  final int workerLosses;
  final int survivingWorkers;
  final int survivingTermites;

  const CombatResult({
    required this.workerLosses,
    required this.survivingWorkers,
    required this.survivingTermites,
  });

  bool get queenDies => survivingTermites > 0;
}

/// Pure attack + combat math.
class Attack {
  const Attack._();

  /// Clamp an absence measurement to a sane, non-negative range.
  ///
  /// Negative durations (device clock moved backwards, duplicate callbacks)
  /// become 0. Absurdly large values (clock jump) are capped so they cannot
  /// create invalid state — the wave itself is still capped at 40 (spec §17).
  static double sanitizeAbsence(double absenceSeconds) {
    if (absenceSeconds.isNaN || absenceSeconds <= 0) return 0;
    if (absenceSeconds > Balance.maxSaneAbsenceSeconds) {
      return Balance.maxSaneAbsenceSeconds.toDouble();
    }
    return absenceSeconds;
  }

  /// Convert an [absenceSeconds] absence (plus any [carriedProgress]) into a
  /// termite wave.
  ///
  /// - `termiteProgress += absenceSeconds / 36`
  /// - `count = min(40, floor(termiteProgress))`
  /// - Only the fractional remainder is carried forward; any whole surplus
  ///   above the 40 cap is DISCARDED so one long absence cannot chain into a
  ///   second maximum wave (spec §7).
  static TermiteWave computeWave(double absenceSeconds, double carriedProgress) {
    final absence = sanitizeAbsence(absenceSeconds);
    final progress =
        (carriedProgress.isFinite ? carriedProgress : 0.0) +
            absence * Balance.termiteProgressPerSecond;
    // Epsilon absorbs FP drift (e.g. 36 * (1/36) landing at 0.999999...).
    final whole = (progress + 1e-9).floor();
    final count = math.min(Balance.maxTermiteWave, whole);
    // Carry only the fraction; discard whole surplus (capped or not, this is
    // just progress - floor(progress)).
    final remaining = progress - whole;
    return TermiteWave(count, remaining < 0 ? 0 : remaining);
  }

  /// Resolve one-to-one combat between [workers] and [termites].
  ///
  /// Each pair destroys each other. Any surviving termite reaches the queen.
  static CombatResult resolveCombat(int workers, int termites) {
    final w = workers < 0 ? 0 : workers;
    final t = termites < 0 ? 0 : termites;
    return CombatResult(
      workerLosses: math.min(w, t),
      survivingWorkers: math.max(0, w - t),
      survivingTermites: math.max(0, t - w),
    );
  }
}
