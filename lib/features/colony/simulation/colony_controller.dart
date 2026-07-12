import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/audio/audio_service.dart';
import '../../../core/clock/clock.dart';
import '../../../core/config/balance.dart';
import '../../../core/haptics/haptics_service.dart';
import '../../../core/keep_awake/keep_awake_service.dart';
import '../../../core/lifecycle/lifecycle_state.dart';
import '../../../core/persistence/colony_repository.dart';
import '../../../core/utils/time_recovery.dart';
import '../../attack/domain/attack.dart';
import '../../high_scores/domain/high_scores.dart';
import '../../settings/domain/settings.dart';
import '../../summary/domain/summary.dart';
import '../domain/colony_state.dart';
import '../domain/production.dart';
import '../domain/session_stats.dart';

/// The immediate combat outcome the Flame layer must animate. The LOGICAL
/// result is already applied + persisted before this is published, so the
/// choreography is purely cosmetic and can be interrupted safely (spec §21).
class AttackChoreography {
  final int termiteCount;
  final int defenderCount; // workers present when the wave hit
  final int workerLosses;
  final int survivingWorkers;
  final int survivingTermites;
  final bool queenDies;

  const AttackChoreography({
    required this.termiteCount,
    required this.defenderCount,
    required this.workerLosses,
    required this.survivingWorkers,
    required this.survivingTermites,
    required this.queenDies,
  });
}

/// Central simulation orchestrator (spec §18). Owns the authoritative
/// [ColonyState], drives the lifecycle state machine, and coordinates
/// persistence, audio, haptics and keep-awake. Pure math is delegated to the
/// domain layer so this class stays a thin, testable coordinator.
class ColonyController extends ChangeNotifier {
  ColonyController({
    required this.repo,
    required this.clock,
    required this.audio,
    required this.haptics,
    required this.keepAwake,
    Settings? settings,
    HighScores? highScores,
    ColonyState? initialState,
  })  : _settings = settings ?? const Settings(),
        _highScores = highScores ?? const HighScores(),
        _state = initialState ?? ColonyState.newColony(clock.wallEpochMs()) {
    _totalFocusPrecise = _state.totalColonyFocusSeconds.toDouble();
  }

  final ColonyRepository repo;
  final Clock clock;
  final AudioService audio;
  final HapticsService haptics;
  final KeepAwakeService keepAwake;

  ColonyState _state;
  Settings _settings;
  HighScores _highScores;
  LifecyclePhase _phase = LifecyclePhase.idle;

  double _totalFocusPrecise = 0;
  double _autosaveAccumulator = 0;

  // Published cosmetic hooks the Flame layer reads.
  AttackChoreography? _pendingChoreography;
  SessionSummary? _lastSummary;
  GameOverSummary? _lastGameOver;

  ColonyState get state => _state;
  Settings get settings => _settings;
  HighScores get highScores => _highScores;
  LifecyclePhase get phase => _phase;
  AttackChoreography? get pendingChoreography => _pendingChoreography;
  SessionSummary? get lastSummary => _lastSummary;
  GameOverSummary? get lastGameOver => _lastGameOver;

  bool get sessionActive => _state.sessionActive;
  bool get isFocusing => _phase == LifecyclePhase.foreground;

  /// On cold start, does a session need to be resumed (and possibly attacked)?
  bool get needsSessionResume => _state.exists && _state.sessionActive;

  /// Was the app terminated mid-absence (an attack is owed on resume)?
  bool get hasUnresolvedDeparture =>
      _state.sessionActive &&
      (_state.attackPending || _state.departureEpochMs != null);

  // -------------------------------------------------------------------------
  // Loading
  // -------------------------------------------------------------------------
  static Future<ColonyController> boot({
    required ColonyRepository repo,
    required Clock clock,
    required AudioService audio,
    required HapticsService haptics,
    required KeepAwakeService keepAwake,
  }) async {
    final settings = repo.loadSettings();
    final highScores = repo.loadHighScores();
    final now = clock.wallEpochMs();
    final loaded = repo.loadColony(nowEpochMs: now);
    audio.updateSettings(settings);
    haptics.enabled = settings.haptics;
    final controller = ColonyController(
      repo: repo,
      clock: clock,
      audio: audio,
      haptics: haptics,
      keepAwake: keepAwake,
      settings: settings,
      highScores: highScores,
      initialState: loaded,
    );
    // Restore the lifecycle phase from persisted state.
    if (controller.needsSessionResume) {
      controller._phase = controller.hasUnresolvedDeparture
          ? LifecyclePhase.backgroundDepartureRecorded
          : LifecyclePhase.foreground;
    }
    return controller;
  }

  // -------------------------------------------------------------------------
  // Session control
  // -------------------------------------------------------------------------
  Future<void> startSession() async {
    if (!_state.exists || !_state.queenAlive) return;
    _phase = Lifecycle.reduce(_phase, LifecycleEvent.startSession);
    _state = _state.copyWith(
      sessionActive: true,
      attackPending: false,
      clearDeparture: true,
      sessionStartEpochMs: clock.wallEpochMs(),
      sessionForegroundSeconds: 0,
      uninterruptedSeconds: 0,
      sessionStats: const SessionStats(),
    );
    _lastSummary = null;
    _lastGameOver = null;
    await keepAwake.enable();
    await audio.startAmbience();
    unawaited(haptics.sessionStart());
    await _save();
    notifyListeners();
  }

  /// Advance the foreground simulation by [dtSeconds]. Called from the focus
  /// scene's update loop. No-op unless we are genuinely focusing.
  void tickForeground(double dtSeconds) {
    if (_phase != LifecyclePhase.foreground) return;
    if (dtSeconds <= 0) return;
    // Guard against long frame stalls / suspensions producing a huge jump.
    final dt = math.min(dtSeconds, 1.0);

    final before = _state;
    _state = _state.copyWith(
      sessionForegroundSeconds: _state.sessionForegroundSeconds + dt,
      uninterruptedSeconds: _state.uninterruptedSeconds + dt,
    );
    _totalFocusPrecise += dt;
    _state = _state.copyWith(
      totalColonyFocusSeconds: _totalFocusPrecise.floor(),
    );

    _state = Production.apply(_state, dt);

    final producedWorker = _state.workerCount > before.workerCount;
    final excavated = _state.excavationStep > before.excavationStep;
    if (producedWorker) {
      unawaited(audio.playSfx(Sfx.eggHatch));
      _bumpPopulationHighScore();
    }
    if (excavated) {
      unawaited(audio.playSfx(Sfx.dig));
    }

    _autosaveAccumulator += dt;
    if (producedWorker || excavated || _autosaveAccumulator >= 5.0) {
      _autosaveAccumulator = 0;
      unawaited(_save());
    }
    notifyListeners();
  }

  /// Intentional end via the hold gesture (spec §3.2) — no termites.
  Future<SessionSummary> endSessionIntentional() async {
    if (_phase != LifecyclePhase.foreground) {
      // Nothing to end; return a snapshot summary.
      return SessionSummary.fromState(_state);
    }
    _phase = Lifecycle.reduce(_phase, LifecycleEvent.endSessionIntentional);
    final beaten = _commitHighScores();
    final summary = SessionSummary.fromState(_state, beaten: beaten);
    _lastSummary = summary;

    _state = _state.copyWith(
      sessionActive: false,
      attackPending: false,
      clearDeparture: true,
      clearSessionStart: true,
      uninterruptedSeconds: 0,
      // NB: workerProgress is intentionally preserved (spec §6.1).
    );
    await keepAwake.disable();
    await audio.stopAmbience();
    unawaited(haptics.holdComplete());
    if (beaten.isNotEmpty) {
      unawaited(audio.playSfx(Sfx.highScore));
      unawaited(haptics.newHighScore());
    }
    await _save();
    notifyListeners();
    return summary;
  }

  // -------------------------------------------------------------------------
  // Lifecycle events (from LifecycleController)
  // -------------------------------------------------------------------------

  /// A CONFIRMED background transition (iOS paused/hidden).
  Future<void> onAppBackgrounded() async {
    if (_phase != LifecyclePhase.foreground) return; // ignore duplicates
    _phase = Lifecycle.reduce(_phase, LifecycleEvent.appPaused);
    // Capture the just-ended uninterrupted stretch before it resets.
    _commitUninterruptedHighScore();
    _state = _state.copyWith(
      departureEpochMs: clock.wallEpochMs(),
      attackPending: true,
      uninterruptedSeconds: 0,
    );
    await keepAwake.disable();
    await audio.stopAmbience();
    await _save(); // critical: persist departure before iOS may suspend us
    notifyListeners();
  }

  /// App returned to the foreground.
  Future<void> onAppResumed() async {
    if (_phase != LifecyclePhase.backgroundDepartureRecorded) return;
    _phase = Lifecycle.reduce(_phase, LifecycleEvent.appResumed);
    await _resolveReturn();
  }

  /// Called by the focus scene on first build after a cold-start resume, in
  /// case the app was terminated while away.
  Future<void> resumeOnLaunchIfNeeded() async {
    if (_phase == LifecyclePhase.backgroundDepartureRecorded &&
        hasUnresolvedDeparture) {
      _phase = Lifecycle.reduce(_phase, LifecycleEvent.appResumed);
      await _resolveReturn();
    } else if (_phase == LifecyclePhase.foreground && _state.sessionActive) {
      // Crashed mid-foreground: simply continue the session.
      await keepAwake.enable();
      await audio.startAmbience();
    }
  }

  Future<void> _resolveReturn() async {
    final departure = _state.departureEpochMs;
    final now = clock.wallEpochMs();
    final recovery = departure == null
        ? const AbsenceRecovery(0, false)
        : recoverAbsence(departure, now);
    if (recovery.anomalous && kDebugMode) {
      debugPrint('[Colony] anomalous absence from $departure to $now');
    }

    final wave = Attack.computeWave(recovery.seconds, _state.termiteProgress);

    if (wave.isEmpty) {
      // Not enough accumulated time for a termite: resume seamlessly.
      _phase = Lifecycle.reduce(_phase, LifecycleEvent.attackEmpty);
      _state = _state.copyWith(
        termiteProgress: wave.remainingProgress,
        attackPending: false,
        clearDeparture: true,
      );
      await keepAwake.enable();
      await audio.startAmbience();
      await _save();
      notifyListeners();
      return;
    }

    // --- Resolve combat LOGICALLY and persist immediately (transactional).
    _phase = Lifecycle.reduce(_phase, LifecycleEvent.attackBegan);
    final defenders = _state.workerCount;
    final result = Attack.resolveCombat(defenders, wave.count);
    unawaited(haptics.termiteArrival());
    unawaited(audio.playSfx(Sfx.termite));

    final largestWave = math.max(_state.largestWave, wave.count);
    if (result.queenDies) {
      _state = _state.copyWith(
        queenAlive: false,
        workerCount: 0,
        sessionActive: false,
        attackPending: false,
        clearDeparture: true,
        termiteProgress: wave.remainingProgress,
        largestWave: largestWave,
        sessionStats: _state.sessionStats.copyWith(
          workersLost: _state.sessionStats.workersLost + result.workerLosses,
        ),
      );
    } else {
      _state = _state.copyWith(
        workerCount: result.survivingWorkers,
        attackPending: false,
        clearDeparture: true,
        termiteProgress: wave.remainingProgress,
        largestWave: largestWave,
        sessionStats: _state.sessionStats.copyWith(
          workersLost: _state.sessionStats.workersLost + result.workerLosses,
          attacksSurvived: _state.sessionStats.attacksSurvived + 1,
          largestWaveSurvived:
              math.max(_state.sessionStats.largestWaveSurvived, wave.count),
        ),
      );
    }
    await _save(); // persisted BEFORE any cosmetic replay

    _pendingChoreography = AttackChoreography(
      termiteCount: wave.count,
      defenderCount: defenders,
      workerLosses: result.workerLosses,
      survivingWorkers: result.survivingWorkers,
      survivingTermites: result.survivingTermites,
      queenDies: result.queenDies,
    );
    notifyListeners();
  }

  /// Called by the focus scene when the cosmetic combat animation finishes.
  Future<void> completeAttackChoreography() async {
    final chore = _pendingChoreography;
    _pendingChoreography = null;
    if (chore == null) return;

    if (chore.queenDies) {
      _phase = Lifecycle.reduce(_phase, LifecycleEvent.colonyDestroyed);
      await _handleDestruction(chore.termiteCount);
    } else {
      _phase = Lifecycle.reduce(_phase, LifecycleEvent.attackSurvived);
      _bumpPopulationHighScore();
      await keepAwake.enable();
      await audio.startAmbience();
      await _save();
      notifyListeners();
    }
  }

  Future<void> _handleDestruction(int finalWave) async {
    final beaten = _commitHighScores();
    _lastGameOver =
        GameOverSummary.fromState(_state, finalWave: finalWave, beaten: beaten);
    await keepAwake.disable();
    await audio.stopAmbience();
    unawaited(audio.playSfx(Sfx.destroy));
    unawaited(haptics.colonyDestroyed());
    if (beaten.isNotEmpty) unawaited(haptics.newHighScore());
    await _save();
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // Colony lifecycle (new / reset)
  // -------------------------------------------------------------------------
  Future<void> startNewColony() async {
    _phase = LifecyclePhase.idle;
    _state = ColonyState.newColony(clock.wallEpochMs());
    _totalFocusPrecise = 0;
    _autosaveAccumulator = 0;
    _pendingChoreography = null;
    _lastSummary = null;
    _lastGameOver = null;
    await keepAwake.disable();
    await audio.stopAmbience();
    await _save();
    notifyListeners();
  }

  Future<void> resetAllData() async {
    await repo.resetAll();
    _settings = const Settings();
    _highScores = const HighScores();
    audio.updateSettings(_settings);
    haptics.enabled = _settings.haptics;
    await startNewColony();
  }

  // -------------------------------------------------------------------------
  // Settings
  // -------------------------------------------------------------------------
  Future<void> updateSettings(Settings settings) async {
    _settings = settings;
    audio.updateSettings(settings);
    haptics.enabled = settings.haptics;
    await repo.saveSettings(settings);
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // High-score helpers
  // -------------------------------------------------------------------------
  void _bumpPopulationHighScore() {
    final update =
        updateHighScores(_highScores, population: _state.workerCount);
    if (update.anyBeaten) {
      _highScores = update.scores;
      unawaited(repo.saveHighScores(_highScores));
    }
  }

  void _commitUninterruptedHighScore() {
    final update = updateHighScores(_highScores,
        uninterruptedFocusSeconds: _state.uninterruptedSeconds.floor());
    if (update.anyBeaten) {
      _highScores = update.scores;
      unawaited(repo.saveHighScores(_highScores));
    }
  }

  /// Commit all end-of-session records; returns which were beaten.
  Set<HighScoreRecord> _commitHighScores() {
    final update = updateHighScores(
      _highScores,
      population: _state.maxPopulation,
      uninterruptedFocusSeconds: _state.uninterruptedSeconds.floor(),
      cavePercent: _state.cavePercent,
      totalFocusSessionSeconds: _state.sessionForegroundSeconds.floor(),
      termiteWaveSurvived: _state.sessionStats.largestWaveSurvived,
    );
    if (update.anyBeaten) {
      _highScores = update.scores;
      unawaited(repo.saveHighScores(_highScores));
    }
    return update.beaten;
  }

  Future<void> _save() => repo.saveColony(_state);

  // -------------------------------------------------------------------------
  // Debug controls (spec §23). Gated to debug builds at the call site; safe to
  // leave compiled since they are never invoked in release.
  // -------------------------------------------------------------------------
  Future<void> debugAdvanceActiveTime(double seconds) async {
    if (!_state.sessionActive) {
      _state = _state.copyWith(sessionActive: true);
      _phase = LifecyclePhase.foreground;
    }
    _state = _state.copyWith(
      sessionForegroundSeconds: _state.sessionForegroundSeconds + seconds,
      uninterruptedSeconds: _state.uninterruptedSeconds + seconds,
    );
    _totalFocusPrecise += seconds;
    _state = _state.copyWith(totalColonyFocusSeconds: _totalFocusPrecise.floor());
    _state = Production.apply(_state, seconds);
    _bumpPopulationHighScore();
    await _save();
    notifyListeners();
  }

  Future<void> debugSimulateAbsence(double seconds) async {
    _state = _state.copyWith(sessionActive: true);
    _phase = LifecyclePhase.backgroundDepartureRecorded;
    final departure =
        clock.wallEpochMs() - (seconds * 1000).round();
    _state = _state.copyWith(departureEpochMs: departure, attackPending: true);
    await onAppResumed();
  }

  Future<void> debugSetPopulation(int n) async {
    final v = n.clamp(0, Balance.maxWorkers);
    _state = _state.copyWith(
      workerCount: v,
      totalWorkersProduced: math.max(_state.totalWorkersProduced, v),
      maxPopulation: math.max(_state.maxPopulation, v),
    );
    await _save();
    notifyListeners();
  }

  Future<void> debugSetCaveStep(int n) async {
    final v = n.clamp(0, Balance.excavationSteps);
    _state = _state.copyWith(
      excavationStep: v,
      totalWorkersProduced: math.max(_state.totalWorkersProduced, v),
    );
    await _save();
    notifyListeners();
  }

  Future<void> debugDestroyColony() async {
    await debugSetPopulation(0);
    await debugSimulateAbsence(Balance.termiteProductionSeconds.toDouble() * 2);
  }

  // Test/debug hook.
  @visibleForTesting
  void debugSetPhase(LifecyclePhase phase) => _phase = phase;
}

/// Fire-and-forget without lint noise.
void unawaited(Future<void> future) {}
