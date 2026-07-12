import '../../colony/domain/colony_state.dart';
import '../../high_scores/domain/high_scores.dart';

/// Session summary shown after an intentional end (spec §3.3). Pure snapshot
/// derived from the colony state plus which high-score records were beaten.
class SessionSummary {
  final double focusSeconds;
  final int eggsLaid;
  final int antsHatched;
  final int excavationSteps;
  final int attacksSurvived;
  final int workersLost;
  final int currentPopulation;
  final double cavePercent;
  final Set<HighScoreRecord> beatenRecords;

  const SessionSummary({
    required this.focusSeconds,
    required this.eggsLaid,
    required this.antsHatched,
    required this.excavationSteps,
    required this.attacksSurvived,
    required this.workersLost,
    required this.currentPopulation,
    required this.cavePercent,
    required this.beatenRecords,
  });

  bool get newHighScore => beatenRecords.isNotEmpty;

  factory SessionSummary.fromState(
    ColonyState s, {
    Set<HighScoreRecord> beaten = const {},
  }) {
    return SessionSummary(
      focusSeconds: s.sessionForegroundSeconds,
      eggsLaid: s.sessionStats.eggsLaid,
      antsHatched: s.sessionStats.antsHatched,
      excavationSteps: s.sessionStats.excavationSteps,
      attacksSurvived: s.sessionStats.attacksSurvived,
      workersLost: s.sessionStats.workersLost,
      currentPopulation: s.workerCount,
      cavePercent: s.cavePercent,
      beatenRecords: beaten,
    );
  }
}

/// Game-over summary shown when the colony is destroyed (spec §11).
class GameOverSummary {
  final int finalWave;
  final int maxPopulation;
  final int totalFocusSeconds;
  final double cavePercent;
  final Set<HighScoreRecord> beatenRecords;

  const GameOverSummary({
    required this.finalWave,
    required this.maxPopulation,
    required this.totalFocusSeconds,
    required this.cavePercent,
    required this.beatenRecords,
  });

  bool get newHighScore => beatenRecords.isNotEmpty;

  factory GameOverSummary.fromState(
    ColonyState s, {
    required int finalWave,
    Set<HighScoreRecord> beaten = const {},
  }) {
    return GameOverSummary(
      finalWave: finalWave,
      maxPopulation: s.maxPopulation,
      totalFocusSeconds: s.totalColonyFocusSeconds,
      cavePercent: s.cavePercent,
      beatenRecords: beaten,
    );
  }
}
