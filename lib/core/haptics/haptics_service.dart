import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Thin wrapper over [HapticFeedback], gated by the user's haptics setting
/// (spec §15). Subtle by design.
class HapticsService {
  bool enabled;

  HapticsService({this.enabled = true});

  Future<void> _guard(Future<void> Function() f) async {
    if (!enabled) return;
    try {
      await f();
    } catch (e) {
      if (kDebugMode) debugPrint('[Haptics] $e');
    }
  }

  Future<void> sessionStart() => _guard(HapticFeedback.mediumImpact);
  Future<void> holdComplete() => _guard(HapticFeedback.selectionClick);
  Future<void> termiteArrival() => _guard(HapticFeedback.heavyImpact);
  Future<void> newHighScore() => _guard(HapticFeedback.lightImpact);
  Future<void> colonyDestroyed() => _guard(HapticFeedback.heavyImpact);
}
