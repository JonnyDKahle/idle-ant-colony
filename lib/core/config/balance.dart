/// Centralised balancing configuration.
///
/// Every tunable number for the simulation lives here so the game can be
/// re-balanced from one place (spec §29). Do not scatter these constants
/// through the codebase.
class Balance {
  const Balance._();

  // --- Worker production ---------------------------------------------------
  /// Seconds of active foreground focus required to produce one worker.
  static const int workerProductionSeconds = 180;

  /// Fractional worker progress gained per active foreground second.
  static const double workerProgressPerSecond = 1.0 / workerProductionSeconds;

  /// Hard cap on living workers.
  static const int maxWorkers = 100;

  // --- Cave excavation -----------------------------------------------------
  /// Number of ordered excavation steps to fully reveal the cave.
  static const int excavationSteps = 100;

  /// Target uninterrupted time to fully excavate the cave and reach the
  /// population cap: 100 workers * 180s = 18000s = 300 minutes = 5 hours.
  static const int targetFullColonySeconds =
      excavationSteps * workerProductionSeconds; // 18000

  // --- Termite attack ------------------------------------------------------
  /// Seconds of absence required to generate one termite.
  static const int termiteProductionSeconds = 36;

  /// Fractional termite progress gained per second of absence.
  static const double termiteProgressPerSecond = 1.0 / termiteProductionSeconds;

  /// Maximum number of termites in a single wave (2 hours of worker
  /// production == 40 workers). Reached after 40 * 36 = 1440s = 24 minutes.
  static const int maxTermiteWave = 40;

  /// Absence beyond this many seconds cannot increase the wave further.
  static const int termiteCapSeconds =
      maxTermiteWave * termiteProductionSeconds; // 1440

  // --- Interaction ---------------------------------------------------------
  /// Press-and-hold duration (seconds) to intentionally end a session.
  static const double endSessionHoldSeconds = 2.0;

  // --- Cosmetic animation timing (seconds) ---------------------------------
  static const double queenLaySeconds = 2.0;
  static const double eggIncubationSeconds = 12.0;
  static const double eggHatchSeconds = 1.5;
  static const double diggingSeconds = 6.0;

  // --- Safety limits -------------------------------------------------------
  /// Absolute ceiling on any single absence measurement (30 days) used to
  /// reject absurd values from device clock changes.
  static const int maxSaneAbsenceSeconds = 60 * 60 * 24 * 30;

  // --- Rendering -----------------------------------------------------------
  /// Maximum number of ambient worker sprites simulated at once. Beyond this
  /// the population is represented statistically, not per-sprite.
  static const int maxVisibleWorkers = 100;
}
