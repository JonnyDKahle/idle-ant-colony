/// Focus-session lifecycle state machine (spec §8).
///
/// Kept as a pure reducer so it can be exhaustively unit-tested without a
/// real app lifecycle. Side effects (persisting the departure timestamp,
/// spawning termites) are performed by the controller based on the phase.
enum LifecyclePhase {
  /// No active session (home/summary/settings/game-over).
  idle,

  /// Session active and app in the foreground; colony grows.
  foreground,

  /// Session active but app confirmed backgrounded; departure recorded,
  /// growth frozen.
  backgroundDepartureRecorded,

  /// App resumed with a recorded departure; a wave must be computed.
  pendingAttack,

  /// A wave is being resolved/animated.
  resolvingAttack,
}

enum LifecycleEvent {
  startSession,

  /// A CONFIRMED background transition (iOS paused/hidden). Transient
  /// `inactive` states are filtered out before reaching the reducer.
  appPaused,

  appResumed,

  /// The user completed the hold-to-end gesture.
  endSessionIntentional,

  /// [pendingAttack] produced zero termites — resume focus seamlessly.
  attackEmpty,

  /// [pendingAttack] produced a wave — begin the fight.
  attackBegan,

  /// The colony survived the resolved wave.
  attackSurvived,

  /// The colony was destroyed by the resolved wave.
  colonyDestroyed,
}

class Lifecycle {
  const Lifecycle._();

  /// Pure transition. Unknown (phase, event) pairs return the phase unchanged
  /// so stray duplicate callbacks are harmless.
  static LifecyclePhase reduce(LifecyclePhase phase, LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.startSession:
        return LifecyclePhase.foreground;

      case LifecycleEvent.endSessionIntentional:
        // Only meaningful while genuinely in the foreground.
        return phase == LifecyclePhase.foreground
            ? LifecyclePhase.idle
            : phase;

      case LifecycleEvent.appPaused:
        // Record departure exactly once; ignore duplicate pause/hidden.
        if (phase == LifecyclePhase.foreground) {
          return LifecyclePhase.backgroundDepartureRecorded;
        }
        return phase;

      case LifecycleEvent.appResumed:
        // Only a recorded departure turns into a pending attack. A resume
        // without a departure (transient) is a no-op.
        if (phase == LifecyclePhase.backgroundDepartureRecorded) {
          return LifecyclePhase.pendingAttack;
        }
        return phase;

      case LifecycleEvent.attackEmpty:
        return phase == LifecyclePhase.pendingAttack
            ? LifecyclePhase.foreground
            : phase;

      case LifecycleEvent.attackBegan:
        return phase == LifecyclePhase.pendingAttack
            ? LifecyclePhase.resolvingAttack
            : phase;

      case LifecycleEvent.attackSurvived:
        return phase == LifecyclePhase.resolvingAttack
            ? LifecyclePhase.foreground
            : phase;

      case LifecycleEvent.colonyDestroyed:
        return LifecyclePhase.idle;
    }
  }
}
