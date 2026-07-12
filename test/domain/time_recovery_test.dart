import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/core/config/balance.dart';
import 'package:idle_ant_colony/core/utils/time_recovery.dart';

void main() {
  group('recoverAbsence', () {
    test('normal absence in seconds', () {
      final r = recoverAbsence(1000, 1000 + 5000);
      expect(r.seconds, closeTo(5, 1e-9));
      expect(r.anomalous, false);
    });

    test('clock moved backwards -> zero, flagged anomalous', () {
      final r = recoverAbsence(10000, 5000);
      expect(r.seconds, 0);
      expect(r.anomalous, true);
    });

    test('duplicate resume (same instant) -> zero, not anomalous', () {
      final r = recoverAbsence(5000, 5000);
      expect(r.seconds, 0);
      expect(r.anomalous, false);
    });

    test('absurd future clock jump is capped', () {
      final r = recoverAbsence(0, 1000 * 60 * 60 * 24 * 365);
      expect(r.seconds, Balance.maxSaneAbsenceSeconds.toDouble());
      expect(r.anomalous, true);
    });
  });
}
