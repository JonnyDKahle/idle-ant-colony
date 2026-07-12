import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/features/high_scores/domain/high_scores.dart';

void main() {
  group('updateHighScores', () {
    test('beats every record from an empty baseline', () {
      final u = updateHighScores(
        const HighScores(),
        population: 40,
        uninterruptedFocusSeconds: 600,
        cavePercent: 55,
        totalFocusSessionSeconds: 900,
        termiteWaveSurvived: 12,
      );
      expect(u.beaten, {
        HighScoreRecord.population,
        HighScoreRecord.uninterruptedFocus,
        HighScoreRecord.cavePercent,
        HighScoreRecord.totalFocusSession,
        HighScoreRecord.termiteWave,
      });
      expect(u.scores.largestPopulation, 40);
      expect(u.scores.highestCavePercent, 55);
    });

    test('equal values do not beat existing records', () {
      const base = HighScores(largestPopulation: 50, highestCavePercent: 80);
      final u = updateHighScores(base, population: 50, cavePercent: 80);
      expect(u.anyBeaten, false);
      expect(u.scores.largestPopulation, 50);
    });

    test('only the strictly greater fields are updated', () {
      const base = HighScores(largestPopulation: 50, largestTermiteWaveSurvived: 10);
      final u = updateHighScores(base, population: 60, termiteWaveSurvived: 5);
      expect(u.beaten, {HighScoreRecord.population});
      expect(u.scores.largestPopulation, 60);
      expect(u.scores.largestTermiteWaveSurvived, 10);
    });

    test('json round-trips', () {
      const hs = HighScores(
        largestPopulation: 77,
        longestUninterruptedFocusSeconds: 1234,
        highestCavePercent: 63.5,
        longestTotalFocusSessionSeconds: 4321,
        largestTermiteWaveSurvived: 22,
      );
      final back = HighScores.fromJson(hs.toJson());
      expect(back.largestPopulation, 77);
      expect(back.highestCavePercent, 63.5);
      expect(back.largestTermiteWaveSurvived, 22);
    });
  });
}
