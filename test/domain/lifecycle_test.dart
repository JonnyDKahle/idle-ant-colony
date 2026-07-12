import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/core/lifecycle/lifecycle_state.dart';

void main() {
  group('Lifecycle.reduce', () {
    test('start -> foreground', () {
      expect(Lifecycle.reduce(LifecyclePhase.idle, LifecycleEvent.startSession),
          LifecyclePhase.foreground);
    });

    test('foreground + pause -> departure recorded', () {
      expect(
          Lifecycle.reduce(
              LifecyclePhase.foreground, LifecycleEvent.appPaused),
          LifecyclePhase.backgroundDepartureRecorded);
    });

    test('duplicate pause is ignored', () {
      expect(
        Lifecycle.reduce(LifecyclePhase.backgroundDepartureRecorded,
            LifecycleEvent.appPaused),
        LifecyclePhase.backgroundDepartureRecorded,
      );
    });

    test('resume from departure -> pending attack', () {
      expect(
        Lifecycle.reduce(LifecyclePhase.backgroundDepartureRecorded,
            LifecycleEvent.appResumed),
        LifecyclePhase.pendingAttack,
      );
    });

    test('resume without departure is a no-op', () {
      expect(
        Lifecycle.reduce(LifecyclePhase.foreground, LifecycleEvent.appResumed),
        LifecyclePhase.foreground,
      );
    });

    test('empty attack returns to foreground', () {
      expect(
        Lifecycle.reduce(
            LifecyclePhase.pendingAttack, LifecycleEvent.attackEmpty),
        LifecyclePhase.foreground,
      );
    });

    test('attack began -> resolving; survived -> foreground', () {
      final resolving = Lifecycle.reduce(
          LifecyclePhase.pendingAttack, LifecycleEvent.attackBegan);
      expect(resolving, LifecyclePhase.resolvingAttack);
      expect(Lifecycle.reduce(resolving, LifecycleEvent.attackSurvived),
          LifecyclePhase.foreground);
    });

    test('destroyed -> idle from any phase', () {
      expect(
        Lifecycle.reduce(
            LifecyclePhase.resolvingAttack, LifecycleEvent.colonyDestroyed),
        LifecyclePhase.idle,
      );
    });

    test('intentional end only valid while foreground', () {
      expect(
        Lifecycle.reduce(
            LifecyclePhase.foreground, LifecycleEvent.endSessionIntentional),
        LifecyclePhase.idle,
      );
      expect(
        Lifecycle.reduce(LifecyclePhase.backgroundDepartureRecorded,
            LifecycleEvent.endSessionIntentional),
        LifecyclePhase.backgroundDepartureRecorded,
      );
    });
  });
}
