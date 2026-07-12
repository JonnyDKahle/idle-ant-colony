import '../../../core/config/balance.dart';
import 'session_stats.dart';

/// Immutable snapshot of the whole colony + current focus session.
///
/// This is the authoritative LOGICAL state (spec §21). Visual/animation state
/// lives in the Flame layer and is never persisted. Every field that must
/// survive process termination (spec §16) is here.
class ColonyState {
  /// Schema version for migration-safe loading.
  static const int schemaVersion = 1;

  // --- Colony existence / queen -------------------------------------------
  final bool exists;
  final bool queenAlive;

  // --- Population / cave ---------------------------------------------------
  final int workerCount;
  final int totalWorkersProduced; // monotonic; gates excavation
  final int excavationStep; // 0..Balance.excavationSteps
  final double workerProgress; // fractional worker in progress [0,1)
  final double termiteProgress; // carried fractional termite progress

  // --- Focus session -------------------------------------------------------
  final bool sessionActive;
  final bool attackPending;
  final double sessionForegroundSeconds; // total active foreground this session
  final double uninterruptedSeconds; // continuous stretch since last resume
  final int? sessionStartEpochMs; // wall time the session began
  final int? departureEpochMs; // last CONFIRMED background departure

  // --- Colony lifetime -----------------------------------------------------
  final int totalColonyFocusSeconds;
  final int colonyCreatedEpochMs;
  final int maxPopulation; // largest worker pop this colony reached
  final int largestWave; // largest termite wave faced this colony

  // --- Current session statistics -----------------------------------------
  final SessionStats sessionStats;

  const ColonyState({
    required this.exists,
    required this.queenAlive,
    required this.workerCount,
    required this.totalWorkersProduced,
    required this.excavationStep,
    required this.workerProgress,
    required this.termiteProgress,
    required this.sessionActive,
    required this.attackPending,
    required this.sessionForegroundSeconds,
    required this.uninterruptedSeconds,
    required this.sessionStartEpochMs,
    required this.departureEpochMs,
    required this.totalColonyFocusSeconds,
    required this.colonyCreatedEpochMs,
    required this.maxPopulation,
    required this.largestWave,
    required this.sessionStats,
  });

  /// A brand-new colony: one queen, no workers, nothing excavated.
  factory ColonyState.newColony(int nowEpochMs) => ColonyState(
        exists: true,
        queenAlive: true,
        workerCount: 0,
        totalWorkersProduced: 0,
        excavationStep: 0,
        workerProgress: 0,
        termiteProgress: 0,
        sessionActive: false,
        attackPending: false,
        sessionForegroundSeconds: 0,
        uninterruptedSeconds: 0,
        sessionStartEpochMs: null,
        departureEpochMs: null,
        totalColonyFocusSeconds: 0,
        colonyCreatedEpochMs: nowEpochMs,
        maxPopulation: 0,
        largestWave: 0,
        sessionStats: const SessionStats(),
      );

  /// Cave completion as a percentage 0..100.
  double get cavePercent =>
      (excavationStep / Balance.excavationSteps * 100).clamp(0, 100);

  bool get caveComplete => excavationStep >= Balance.excavationSteps;

  bool get atPopulationCap => workerCount >= Balance.maxWorkers;

  bool get isDestroyed => exists && !queenAlive;

  ColonyState copyWith({
    bool? exists,
    bool? queenAlive,
    int? workerCount,
    int? totalWorkersProduced,
    int? excavationStep,
    double? workerProgress,
    double? termiteProgress,
    bool? sessionActive,
    bool? attackPending,
    double? sessionForegroundSeconds,
    double? uninterruptedSeconds,
    int? sessionStartEpochMs,
    bool clearSessionStart = false,
    int? departureEpochMs,
    bool clearDeparture = false,
    int? totalColonyFocusSeconds,
    int? colonyCreatedEpochMs,
    int? maxPopulation,
    int? largestWave,
    SessionStats? sessionStats,
  }) {
    return ColonyState(
      exists: exists ?? this.exists,
      queenAlive: queenAlive ?? this.queenAlive,
      workerCount: workerCount ?? this.workerCount,
      totalWorkersProduced: totalWorkersProduced ?? this.totalWorkersProduced,
      excavationStep: excavationStep ?? this.excavationStep,
      workerProgress: workerProgress ?? this.workerProgress,
      termiteProgress: termiteProgress ?? this.termiteProgress,
      sessionActive: sessionActive ?? this.sessionActive,
      attackPending: attackPending ?? this.attackPending,
      sessionForegroundSeconds:
          sessionForegroundSeconds ?? this.sessionForegroundSeconds,
      uninterruptedSeconds: uninterruptedSeconds ?? this.uninterruptedSeconds,
      sessionStartEpochMs: clearSessionStart
          ? null
          : (sessionStartEpochMs ?? this.sessionStartEpochMs),
      departureEpochMs:
          clearDeparture ? null : (departureEpochMs ?? this.departureEpochMs),
      totalColonyFocusSeconds:
          totalColonyFocusSeconds ?? this.totalColonyFocusSeconds,
      colonyCreatedEpochMs: colonyCreatedEpochMs ?? this.colonyCreatedEpochMs,
      maxPopulation: maxPopulation ?? this.maxPopulation,
      largestWave: largestWave ?? this.largestWave,
      sessionStats: sessionStats ?? this.sessionStats,
    );
  }

  Map<String, dynamic> toJson() => {
        'v': schemaVersion,
        'exists': exists,
        'queenAlive': queenAlive,
        'workerCount': workerCount,
        'totalWorkersProduced': totalWorkersProduced,
        'excavationStep': excavationStep,
        'workerProgress': workerProgress,
        'termiteProgress': termiteProgress,
        'sessionActive': sessionActive,
        'attackPending': attackPending,
        'sessionForegroundSeconds': sessionForegroundSeconds,
        'uninterruptedSeconds': uninterruptedSeconds,
        'sessionStartEpochMs': sessionStartEpochMs,
        'departureEpochMs': departureEpochMs,
        'totalColonyFocusSeconds': totalColonyFocusSeconds,
        'colonyCreatedEpochMs': colonyCreatedEpochMs,
        'maxPopulation': maxPopulation,
        'largestWave': largestWave,
        'sessionStats': sessionStats.toJson(),
      };

  /// Defensive deserialization. Missing/short fields fall back to safe
  /// defaults rather than throwing (spec §16 corruption tolerance).
  factory ColonyState.fromJson(Map<String, dynamic> j, {required int nowEpochMs}) {
    double d(String k, [double def = 0]) {
      final v = j[k];
      if (v is num && v.isFinite) return v.toDouble();
      return def;
    }

    int i(String k, [int def = 0]) {
      final v = j[k];
      if (v is int) return v;
      if (v is num && v.isFinite) return v.toInt();
      return def;
    }

    int? iOrNull(String k) {
      final v = j[k];
      if (v is int) return v;
      if (v is num && v.isFinite) return v.toInt();
      return null;
    }

    bool b(String k, [bool def = false]) {
      final v = j[k];
      return v is bool ? v : def;
    }

    final stats = j['sessionStats'] is Map
        ? SessionStats.fromJson(
            (j['sessionStats'] as Map).cast<String, dynamic>())
        : const SessionStats();

    final workers = i('workerCount').clamp(0, Balance.maxWorkers);
    final produced = i('totalWorkersProduced').clamp(0, 1 << 30);
    final step = i('excavationStep').clamp(0, Balance.excavationSteps);

    return ColonyState(
      exists: b('exists', true),
      queenAlive: b('queenAlive', true),
      workerCount: workers,
      totalWorkersProduced: produced < workers ? workers : produced,
      excavationStep: step,
      workerProgress: d('workerProgress').clamp(0.0, 5.0),
      termiteProgress: d('termiteProgress').clamp(0.0, 1.0),
      sessionActive: b('sessionActive'),
      attackPending: b('attackPending'),
      sessionForegroundSeconds: d('sessionForegroundSeconds'),
      uninterruptedSeconds: d('uninterruptedSeconds'),
      sessionStartEpochMs: iOrNull('sessionStartEpochMs'),
      departureEpochMs: iOrNull('departureEpochMs'),
      totalColonyFocusSeconds: i('totalColonyFocusSeconds'),
      colonyCreatedEpochMs: i('colonyCreatedEpochMs', nowEpochMs),
      maxPopulation: i('maxPopulation').clamp(0, Balance.maxWorkers),
      largestWave: i('largestWave').clamp(0, Balance.maxTermiteWave),
      sessionStats: stats,
    );
  }
}
