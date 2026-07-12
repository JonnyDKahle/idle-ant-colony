import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/core/config/balance.dart';
import 'package:idle_ant_colony/features/colony/domain/colony_state.dart';
import 'package:idle_ant_colony/features/colony/domain/production.dart';

ColonyState _active({
  int workers = 0,
  int produced = 0,
  int step = 0,
  double progress = 0,
}) {
  return ColonyState.newColony(0).copyWith(
    sessionActive: true,
    workerCount: workers,
    totalWorkersProduced: produced,
    excavationStep: step,
    workerProgress: progress,
  );
}

void main() {
  group('Production', () {
    test('180s of focus produces exactly one worker', () {
      final s = Production.apply(_active(), Balance.workerProductionSeconds.toDouble());
      expect(s.workerCount, 1);
      expect(s.totalWorkersProduced, 1);
      expect(s.excavationStep, 1);
      expect(s.workerProgress, closeTo(0, 1e-9));
    });

    test('fractional progress accumulates across ticks (90s + 90s)', () {
      var s = Production.apply(_active(), 90);
      expect(s.workerCount, 0);
      expect(s.workerProgress, closeTo(0.5, 1e-6));
      s = Production.apply(s, 90);
      expect(s.workerCount, 1);
      expect(s.workerProgress, closeTo(0, 1e-6));
    });

    test('partial progress is preserved (not reset) between calls', () {
      final s = Production.apply(_active(), 45);
      expect(s.workerProgress, closeTo(0.25, 1e-6));
    });

    test('population cap halts production at 100', () {
      final s = Production.apply(
          _active(workers: 100, produced: 100, step: 100), 100000);
      expect(s.workerCount, Balance.maxWorkers);
      expect(s.workerProgress, lessThanOrEqualTo(1.0));
    });

    test('five hours produces full colony (100 workers, 100 steps)', () {
      final s = Production.apply(
          _active(), Balance.targetFullColonySeconds.toDouble());
      expect(s.workerCount, 100);
      expect(s.excavationStep, 100);
      expect(s.cavePercent, 100);
    });

    test('excavation resumes via monotonic totalWorkersProduced after losses',
        () {
      // Cave at 70 (produced 70), population reduced to 20 by an attack.
      var s = _active(workers: 20, produced: 70, step: 70);
      // Replenish 60 workers worth of focus.
      s = Production.apply(s, 60 * Balance.workerProductionSeconds.toDouble());
      // Population climbs but cave only advances on NEW produced beyond 70.
      expect(s.workerCount, 80);
      expect(s.totalWorkersProduced, 130);
      expect(s.excavationStep, 100); // capped, no duplicate steps
    });

    test('no production when session inactive / attack pending / queen dead', () {
      final inactive = ColonyState.newColony(0);
      expect(Production.apply(inactive, 1000).workerCount, 0);
      final pending = _active().copyWith(attackPending: true);
      expect(Production.apply(pending, 1000).workerCount, 0);
      final dead = _active().copyWith(queenAlive: false);
      expect(Production.apply(dead, 1000).workerCount, 0);
    });
  });
}
