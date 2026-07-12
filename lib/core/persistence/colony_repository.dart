import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/colony/domain/colony_state.dart';
import '../../features/high_scores/domain/high_scores.dart';
import '../../features/settings/domain/settings.dart';

/// Local persistence (spec §16). Backed by [SharedPreferences] — the state is
/// small and scalar-ish, so a full database is unnecessary. All reads are
/// defensive: corrupted JSON never crashes the app, it recovers to a valid
/// state and (in debug) logs the problem.
class ColonyRepository {
  ColonyRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _kColony = 'colony_state_v1';
  static const _kHighScores = 'high_scores_v1';
  static const _kSettings = 'settings_v1';

  static Future<ColonyRepository> open() async {
    final prefs = await SharedPreferences.getInstance();
    return ColonyRepository(prefs);
  }

  // --- Colony --------------------------------------------------------------
  ColonyState? loadColony({required int nowEpochMs}) {
    final raw = _prefs.getString(_kColony);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return ColonyState.fromJson(map, nowEpochMs: nowEpochMs);
    } catch (e, st) {
      _log('Corrupt colony state, discarding', e, st);
      // Corruption: drop the colony but keep settings/high scores intact.
      _prefs.remove(_kColony);
      return null;
    }
  }

  Future<void> saveColony(ColonyState state) async {
    try {
      await _prefs.setString(_kColony, jsonEncode(state.toJson()));
    } catch (e, st) {
      _log('Failed to save colony state', e, st);
    }
  }

  Future<void> clearColony() => _prefs.remove(_kColony).then((_) {});

  // --- High scores ---------------------------------------------------------
  HighScores loadHighScores() {
    final raw = _prefs.getString(_kHighScores);
    if (raw == null) return const HighScores();
    try {
      return HighScores.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e, st) {
      _log('Corrupt high scores, resetting', e, st);
      return const HighScores();
    }
  }

  Future<void> saveHighScores(HighScores scores) async {
    try {
      await _prefs.setString(_kHighScores, jsonEncode(scores.toJson()));
    } catch (e, st) {
      _log('Failed to save high scores', e, st);
    }
  }

  // --- Settings ------------------------------------------------------------
  Settings loadSettings() {
    final raw = _prefs.getString(_kSettings);
    if (raw == null) return const Settings();
    try {
      return Settings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e, st) {
      _log('Corrupt settings, resetting', e, st);
      return const Settings();
    }
  }

  Future<void> saveSettings(Settings settings) async {
    try {
      await _prefs.setString(_kSettings, jsonEncode(settings.toJson()));
    } catch (e, st) {
      _log('Failed to save settings', e, st);
    }
  }

  /// Wipe everything (Settings → Reset all data, spec §26).
  Future<void> resetAll() async {
    await _prefs.remove(_kColony);
    await _prefs.remove(_kHighScores);
    await _prefs.remove(_kSettings);
  }

  void _log(String msg, Object e, StackTrace st) {
    if (kDebugMode) {
      debugPrint('[ColonyRepository] $msg: $e\n$st');
    }
  }
}
