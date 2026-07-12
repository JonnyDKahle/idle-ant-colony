/// Persistent, cross-colony high scores (spec §3.3, §16). Preserved when a
/// colony is destroyed and a new one is started.
class HighScores {
  static const int schemaVersion = 1;

  final int largestPopulation;
  final int longestUninterruptedFocusSeconds;
  final double highestCavePercent;
  final int longestTotalFocusSessionSeconds;
  final int largestTermiteWaveSurvived;

  const HighScores({
    this.largestPopulation = 0,
    this.longestUninterruptedFocusSeconds = 0,
    this.highestCavePercent = 0,
    this.longestTotalFocusSessionSeconds = 0,
    this.largestTermiteWaveSurvived = 0,
  });

  Map<String, dynamic> toJson() => {
        'v': schemaVersion,
        'largestPopulation': largestPopulation,
        'longestUninterruptedFocusSeconds': longestUninterruptedFocusSeconds,
        'highestCavePercent': highestCavePercent,
        'longestTotalFocusSessionSeconds': longestTotalFocusSessionSeconds,
        'largestTermiteWaveSurvived': largestTermiteWaveSurvived,
      };

  factory HighScores.fromJson(Map<String, dynamic> j) {
    int i(String k) {
      final v = j[k];
      if (v is int) return v;
      if (v is num && v.isFinite) return v.toInt();
      return 0;
    }

    double dbl(String k) {
      final v = j[k];
      if (v is num && v.isFinite) return v.toDouble();
      return 0;
    }

    return HighScores(
      largestPopulation: i('largestPopulation'),
      longestUninterruptedFocusSeconds: i('longestUninterruptedFocusSeconds'),
      highestCavePercent: dbl('highestCavePercent').clamp(0, 100),
      longestTotalFocusSessionSeconds: i('longestTotalFocusSessionSeconds'),
      largestTermiteWaveSurvived: i('largestTermiteWaveSurvived'),
    );
  }
}

/// Which records were beaten by an update — drives the summary celebration.
enum HighScoreRecord {
  population,
  uninterruptedFocus,
  cavePercent,
  totalFocusSession,
  termiteWave,
}

class HighScoreUpdate {
  final HighScores scores;
  final Set<HighScoreRecord> beaten;

  const HighScoreUpdate(this.scores, this.beaten);

  bool get anyBeaten => beaten.isNotEmpty;
}

/// Pure high-score merge. Each candidate only replaces the stored value if it
/// is strictly greater, and every beaten record is reported.
HighScoreUpdate updateHighScores(
  HighScores current, {
  int population = 0,
  int uninterruptedFocusSeconds = 0,
  double cavePercent = 0,
  int totalFocusSessionSeconds = 0,
  int termiteWaveSurvived = 0,
}) {
  final beaten = <HighScoreRecord>{};

  int keepMaxI(int a, int b, HighScoreRecord r) {
    if (b > a) {
      beaten.add(r);
      return b;
    }
    return a;
  }

  double keepMaxD(double a, double b, HighScoreRecord r) {
    if (b > a) {
      beaten.add(r);
      return b;
    }
    return a;
  }

  final next = HighScores(
    largestPopulation: keepMaxI(
        current.largestPopulation, population, HighScoreRecord.population),
    longestUninterruptedFocusSeconds: keepMaxI(
        current.longestUninterruptedFocusSeconds,
        uninterruptedFocusSeconds,
        HighScoreRecord.uninterruptedFocus),
    highestCavePercent: keepMaxD(
        current.highestCavePercent, cavePercent, HighScoreRecord.cavePercent),
    longestTotalFocusSessionSeconds: keepMaxI(
        current.longestTotalFocusSessionSeconds,
        totalFocusSessionSeconds,
        HighScoreRecord.totalFocusSession),
    largestTermiteWaveSurvived: keepMaxI(current.largestTermiteWaveSurvived,
        termiteWaveSurvived, HighScoreRecord.termiteWave),
  );

  return HighScoreUpdate(next, beaten);
}
