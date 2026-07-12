import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/core/config/balance.dart';
import 'package:idle_ant_colony/features/attack/domain/attack.dart';

void main() {
  group('Attack.computeWave', () {
    test('36s away -> 1 termite', () {
      expect(Attack.computeWave(36, 0).count, 1);
    });

    test('3 minutes -> 5 termites', () {
      expect(Attack.computeWave(180, 0).count, 5);
    });

    test('5 minutes -> ~8 termites with retained fraction', () {
      final w = Attack.computeWave(300, 0);
      expect(w.count, 8); // floor(300/36) = 8
      expect(w.remainingProgress, closeTo(300 / 36 - 8, 1e-6));
    });

    test('10 minutes -> ~16 termites', () {
      expect(Attack.computeWave(600, 0).count, 16);
    });

    test('24 minutes -> 40 (cap)', () {
      expect(Attack.computeWave(Balance.termiteCapSeconds.toDouble(), 0).count,
          Balance.maxTermiteWave);
    });

    test('carried fractional progress across two short exits', () {
      final first = Attack.computeWave(20, 0);
      expect(first.count, 0);
      expect(first.remainingProgress, closeTo(20 / 36, 1e-6));
      final second = Attack.computeWave(20, first.remainingProgress);
      expect(second.count, 1);
      expect(second.remainingProgress, closeTo(40 / 36 - 1, 1e-6));
    });

    test('excess above the 40 cap is discarded, only fraction carried', () {
      final w = Attack.computeWave(100000, 0); // capped by sanitize + cap
      expect(w.count, Balance.maxTermiteWave);
      expect(w.remainingProgress, lessThan(1.0));
      // Immediately computing again with no absence must NOT yield a 2nd wave.
      final next = Attack.computeWave(0, w.remainingProgress);
      expect(next.count, 0);
    });

    test('negative / NaN absence yields zero', () {
      expect(Attack.computeWave(-500, 0).count, 0);
      expect(Attack.computeWave(double.nan, 0).count, 0);
    });
  });

  group('Attack.resolveCombat', () {
    test('workers exceed termites -> survivors, queen lives', () {
      final r = Attack.resolveCombat(70, 20);
      expect(r.workerLosses, 20);
      expect(r.survivingWorkers, 50);
      expect(r.survivingTermites, 0);
      expect(r.queenDies, false);
    });

    test('equal counts -> mutual annihilation, queen lives', () {
      final r = Attack.resolveCombat(30, 30);
      expect(r.survivingWorkers, 0);
      expect(r.survivingTermites, 0);
      expect(r.queenDies, false);
    });

    test('termites exceed workers -> queen dies', () {
      final r = Attack.resolveCombat(10, 25);
      expect(r.workerLosses, 10);
      expect(r.survivingWorkers, 0);
      expect(r.survivingTermites, 15);
      expect(r.queenDies, true);
    });

    test('zero workers -> all termites reach queen', () {
      final r = Attack.resolveCombat(0, 5);
      expect(r.queenDies, true);
      expect(r.survivingTermites, 5);
    });
  });
}
