import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/core/config/balance.dart';
import 'package:idle_ant_colony/features/colony/domain/colony_state.dart';

void main() {
  group('ColonyState persistence', () {
    test('round-trips through JSON', () {
      final s = ColonyState.newColony(1000).copyWith(
        workerCount: 42,
        totalWorkersProduced: 55,
        excavationStep: 55,
        workerProgress: 0.3,
        termiteProgress: 0.4,
        sessionActive: true,
        departureEpochMs: 999,
        maxPopulation: 60,
        largestWave: 12,
      );
      final back = ColonyState.fromJson(s.toJson(), nowEpochMs: 0);
      expect(back.workerCount, 42);
      expect(back.totalWorkersProduced, 55);
      expect(back.excavationStep, 55);
      expect(back.workerProgress, closeTo(0.3, 1e-9));
      expect(back.termiteProgress, closeTo(0.4, 1e-9));
      expect(back.departureEpochMs, 999);
      expect(back.maxPopulation, 60);
    });

    test('corrupt / missing fields fall back to safe defaults', () {
      final back = ColonyState.fromJson(
        {'workerCount': 'not-a-number', 'excavationStep': 999999},
        nowEpochMs: 4242,
      );
      expect(back.workerCount, 0);
      expect(back.excavationStep, Balance.excavationSteps); // clamped
      expect(back.exists, true);
      expect(back.queenAlive, true);
      expect(back.colonyCreatedEpochMs, 4242); // default from now
    });

    test('totalWorkersProduced is never below workerCount', () {
      final back = ColonyState.fromJson(
        {'workerCount': 50, 'totalWorkersProduced': 10},
        nowEpochMs: 0,
      );
      expect(back.totalWorkersProduced, greaterThanOrEqualTo(50));
    });

    test('cavePercent + caveComplete derive from step', () {
      final s = ColonyState.newColony(0).copyWith(excavationStep: 50);
      expect(s.cavePercent, 50);
      expect(s.caveComplete, false);
      expect(s.copyWith(excavationStep: 100).caveComplete, true);
    });
  });
}
