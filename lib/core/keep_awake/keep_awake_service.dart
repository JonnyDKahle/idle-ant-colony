import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen awake during a focus session (spec §9) and — critically —
/// guarantees the wakelock is released whenever the session is not active, so
/// it can never leak after a crash, background transition, or session end.
class KeepAwakeService {
  bool _enabled = false;

  Future<void> enable() async {
    if (_enabled) return;
    _enabled = true;
    await _apply(true);
  }

  Future<void> disable() async {
    if (!_enabled) return;
    _enabled = false;
    await _apply(false);
  }

  /// Called on every lifecycle change: the wakelock should only ever be held
  /// while a session is active AND the app is in the foreground.
  Future<void> reconcile({required bool shouldBeAwake}) async {
    if (shouldBeAwake) {
      await enable();
    } else {
      await disable();
    }
  }

  Future<void> _apply(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (e) {
      if (kDebugMode) debugPrint('[KeepAwake] $e');
    }
  }
}
