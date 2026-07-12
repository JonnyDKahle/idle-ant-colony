import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

import '../../features/settings/domain/settings.dart';

/// Named sound effects (files live in assets/audio/, spec §15).
enum Sfx {
  eggLay('egg_lay.wav'),
  eggHatch('egg_hatch.wav'),
  walk('walk.wav'),
  dig('dig.wav'),
  dirt('dirt.wav'),
  termite('termite.wav'),
  combat('combat.wav'),
  destroy('destroy.wav'),
  highScore('highscore.wav');

  final String file;
  const Sfx(this.file);
}

/// Calm, low-volume, fully-offline audio (spec §15). Sound effects and
/// ambience are independently toggleable. Every call is guarded so audio
/// failures (e.g. in tests / on the simulator) never affect gameplay.
class AudioService {
  AudioService({Settings settings = const Settings(), this.disabled = false})
      : _settings = settings;

  /// When true (tests / headless) all audio is a no-op.
  final bool disabled;

  Settings _settings;
  bool _initialised = false;
  bool _ambiencePlaying = false;

  static const double _sfxVolume = 0.35;
  static const double _ambienceVolume = 0.25;

  Future<void> init() async {
    if (disabled || _initialised) return;
    _initialised = true;
    try {
      await FlameAudio.audioCache.loadAll([
        'ambience.wav',
        ...Sfx.values.map((s) => s.file),
      ]);
    } catch (e) {
      if (kDebugMode) debugPrint('[Audio] preload failed: $e');
    }
  }

  void updateSettings(Settings settings) {
    _settings = settings;
    if (!settings.ambience) {
      stopAmbience();
    }
  }

  Future<void> playSfx(Sfx sfx) async {
    if (disabled || !_settings.soundEffects) return;
    try {
      await FlameAudio.play(sfx.file, volume: _sfxVolume);
    } catch (e) {
      if (kDebugMode) debugPrint('[Audio] sfx ${sfx.file}: $e');
    }
  }

  Future<void> startAmbience() async {
    if (disabled || !_settings.ambience || _ambiencePlaying) return;
    _ambiencePlaying = true;
    try {
      await FlameAudio.bgm.play('ambience.wav', volume: _ambienceVolume);
    } catch (e) {
      _ambiencePlaying = false;
      if (kDebugMode) debugPrint('[Audio] ambience: $e');
    }
  }

  Future<void> stopAmbience() async {
    if (disabled || !_ambiencePlaying) return;
    _ambiencePlaying = false;
    try {
      await FlameAudio.bgm.stop();
    } catch (e) {
      if (kDebugMode) debugPrint('[Audio] ambience stop: $e');
    }
  }

  void dispose() {
    stopAmbience();
  }
}
