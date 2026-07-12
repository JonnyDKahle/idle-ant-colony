import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/core/audio/audio_service.dart';
import 'package:idle_ant_colony/core/clock/clock.dart';
import 'package:idle_ant_colony/core/haptics/haptics_service.dart';
import 'package:idle_ant_colony/core/keep_awake/keep_awake_service.dart';
import 'package:idle_ant_colony/core/lifecycle/lifecycle_state.dart';
import 'package:idle_ant_colony/core/persistence/colony_repository.dart';
import 'package:idle_ant_colony/features/colony/domain/colony_state.dart';
import 'package:idle_ant_colony/features/colony/simulation/colony_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ColonyController> _make(FakeClock clock, {ColonyState? state}) async {
  SharedPreferences.setMockInitialValues({});
  final repo = await ColonyRepository.open();
  if (state != null) await repo.saveColony(state);
  return ColonyController.boot(
    repo: repo,
    clock: clock,
    audio: AudioService(disabled: true),
    haptics: HapticsService(enabled: false),
    keepAwake: KeepAwakeService(),
  );
}

void _tick(ColonyController c, double seconds) {
  for (var i = 0; i < seconds.round(); i++) {
    c.tickForeground(1.0);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('start session then focus produces a worker and excavates', () async {
    final clock = FakeClock(wallEpochMs: 1000000);
    final c = await _make(clock);
    await c.startSession();
    expect(c.phase, LifecyclePhase.foreground);
    _tick(c, 180);
    expect(c.state.workerCount, 1);
    expect(c.state.excavationStep, 1);
    expect(c.state.sessionStats.antsHatched, 1);
  });

  test('intentional end preserves partial progress and makes no termites',
      () async {
    final clock = FakeClock(wallEpochMs: 1000000);
    final c = await _make(clock);
    await c.startSession();
    _tick(c, 90); // half a worker
    final summary = await c.endSessionIntentional();
    expect(c.phase, LifecyclePhase.idle);
    expect(c.state.sessionActive, false);
    expect(c.state.workerProgress, closeTo(0.5, 1e-6));
    expect(c.pendingChoreography, isNull);
    expect(summary.focusSeconds, closeTo(90, 1e-6));
  });

  test('leave and return: colony survives a small wave', () async {
    final clock = FakeClock(wallEpochMs: 1000000);
    final c = await _make(clock);
    await c.startSession();
    await c.debugSetPopulation(10);
    await c.onAppBackgrounded();
    expect(c.phase, LifecyclePhase.backgroundDepartureRecorded);
    clock.advanceWallOnly(180); // 5 termites
    await c.onAppResumed();
    expect(c.pendingChoreography, isNotNull);
    expect(c.state.workerCount, 5); // 10 - 5
    await c.completeAttackChoreography();
    expect(c.phase, LifecyclePhase.foreground);
    expect(c.state.sessionStats.attacksSurvived, 1);
    expect(c.state.queenAlive, true);
  });

  test('leave and return: colony is destroyed', () async {
    final clock = FakeClock(wallEpochMs: 1000000);
    final c = await _make(clock);
    await c.startSession();
    await c.debugSetPopulation(3);
    await c.onAppBackgrounded();
    clock.advanceWallOnly(180); // 5 termites vs 3 workers
    await c.onAppResumed();
    expect(c.state.queenAlive, false);
    await c.completeAttackChoreography();
    expect(c.state.isDestroyed, true);
    expect(c.lastGameOver, isNotNull);
    expect(c.lastGameOver!.finalWave, 5);
  });

  test('short absence (<36s) resumes with no attack', () async {
    final clock = FakeClock(wallEpochMs: 1000000);
    final c = await _make(clock);
    await c.startSession();
    await c.debugSetPopulation(5);
    await c.onAppBackgrounded();
    clock.advanceWallOnly(10);
    await c.onAppResumed();
    expect(c.pendingChoreography, isNull);
    expect(c.phase, LifecyclePhase.foreground);
    expect(c.state.workerCount, 5);
  });

  test('no session active: backgrounding creates no termites', () async {
    final clock = FakeClock(wallEpochMs: 1000000);
    final c = await _make(clock);
    await c.onAppBackgrounded();
    clock.advanceWallOnly(600);
    await c.onAppResumed();
    expect(c.pendingChoreography, isNull);
    expect(c.state.departureEpochMs, isNull);
  });

  test('recovers an unresolved attack after process termination', () async {
    final clock = FakeClock(wallEpochMs: 500000);
    // Persisted state: was in a session, left, then the app was killed.
    final persisted = ColonyState.newColony(0).copyWith(
      sessionActive: true,
      attackPending: true,
      workerCount: 10,
      departureEpochMs: 500000,
    );
    clock.setWallEpochMs(500000 + 180000); // returned 3 minutes later
    final c = await _make(clock, state: persisted);
    expect(c.needsSessionResume, true);
    expect(c.hasUnresolvedDeparture, true);
    expect(c.phase, LifecyclePhase.backgroundDepartureRecorded);
    await c.resumeOnLaunchIfNeeded();
    expect(c.pendingChoreography, isNotNull);
    expect(c.state.workerCount, 5); // 10 - 5 termites
  });

  test('rapid leave/return several times accumulates termite fraction',
      () async {
    final clock = FakeClock(wallEpochMs: 1000000);
    final c = await _make(clock);
    await c.startSession();
    await c.debugSetPopulation(5);
    // Two 20s exits: first yields 0 termites, together they cross 1.
    await c.onAppBackgrounded();
    clock.advanceWallOnly(20);
    await c.onAppResumed();
    expect(c.pendingChoreography, isNull);
    expect(c.state.termiteProgress, closeTo(20 / 36, 1e-6));

    await c.onAppBackgrounded();
    clock.advanceWallOnly(20);
    await c.onAppResumed();
    expect(c.pendingChoreography, isNotNull); // 1 termite now
    expect(c.state.workerCount, 4);
  });

  test('new colony resets colony state but keeps high scores', () async {
    final clock = FakeClock(wallEpochMs: 1000000);
    final c = await _make(clock);
    await c.startSession();
    await c.debugSetPopulation(40);
    await c.endSessionIntentional();
    final hs = c.highScores.largestPopulation;
    expect(hs, greaterThanOrEqualTo(40));
    await c.startNewColony();
    expect(c.state.workerCount, 0);
    expect(c.state.excavationStep, 0);
    expect(c.highScores.largestPopulation, hs); // preserved
  });
}
