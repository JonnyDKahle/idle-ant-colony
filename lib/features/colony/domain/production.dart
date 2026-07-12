import 'dart:math' as math;

import '../../../core/config/balance.dart';
import 'colony_state.dart';

/// Pure worker-production logic (spec §6.1).
///
/// Progress accrues from ACTIVE FOREGROUND time only. Partial progress is
/// preserved across sessions and is never reset by an intentional end.
class Production {
  const Production._();

  /// Apply [activeSeconds] of foreground focus to [state], producing whole
  /// workers as progress crosses 1.0 and advancing excavation.
  ///
  /// Returns a new [ColonyState]. Does nothing if the queen is dead, the
  /// session is inactive, an attack is pending, or [activeSeconds] <= 0.
  static ColonyState apply(ColonyState state, double activeSeconds) {
    if (!state.queenAlive ||
        !state.sessionActive ||
        state.attackPending ||
        activeSeconds <= 0) {
      return state;
    }

    // Small epsilon absorbs floating-point drift so that, e.g., 180 discrete
    // 1-second ticks reliably complete exactly one worker.
    const eps = 1e-9;
    var progress = state.workerProgress + activeSeconds * Balance.workerProgressPerSecond;
    var workers = state.workerCount;
    var produced = state.totalWorkersProduced;
    var step = state.excavationStep;
    var eggs = state.sessionStats.eggsLaid;
    var hatched = state.sessionStats.antsHatched;
    var digs = state.sessionStats.excavationSteps;
    var maxPop = state.maxPopulation;

    // Spawn whole workers while there is room in the population.
    while (progress >= 1.0 - eps && workers < Balance.maxWorkers) {
      progress -= 1.0;
      if (progress < 0) progress = 0;
      workers += 1;
      produced += 1;
      eggs += 1;
      hatched += 1;
      final newStep = math.min(produced, Balance.excavationSteps);
      if (newStep > step) {
        step = newStep;
        digs += 1;
      }
      if (workers > maxPop) maxPop = workers;
    }

    // At the population cap there is nowhere for further progress to go, so
    // clamp it to avoid unbounded accumulation. A later attack that frees a
    // slot lets this stored fraction complete quickly.
    if (workers >= Balance.maxWorkers && progress > 1.0) {
      progress = 1.0;
    }

    return state.copyWith(
      workerCount: workers,
      totalWorkersProduced: produced,
      excavationStep: step,
      workerProgress: progress,
      maxPopulation: maxPop,
      sessionStats: state.sessionStats.copyWith(
        eggsLaid: eggs,
        antsHatched: hatched,
        excavationSteps: digs,
      ),
    );
  }

  /// How many whole workers [activeSeconds] would produce from a standing
  /// start (ignoring the population cap). Useful for previews/tests.
  static int workersFor(double activeSeconds, {double startProgress = 0}) {
    if (activeSeconds <= 0) return 0;
    return (startProgress + activeSeconds * Balance.workerProgressPerSecond)
        .floor();
  }
}
