import 'dart:ui' show Image;

import 'package:flame/components.dart';
import 'package:flame/flame.dart';

/// Loads every generated sprite sheet once and builds [SpriteAnimation]s on
/// demand (spec §12/§13 — reusable sprite sheets, object pooling). Nearest
/// filtering keeps the pixel art crisp.
class SpriteFactory {
  final Map<String, Image> _images = {};

  Future<void> loadAll() async {
    const files = [
      'sprites/worker_idle.png',
      'sprites/worker_walk.png',
      'sprites/worker_carry.png',
      'sprites/worker_dig.png',
      'sprites/worker_fight.png',
      'sprites/worker_death.png',
      'sprites/termite_walk.png',
      'sprites/termite_fight.png',
      'sprites/termite_death.png',
      'sprites/queen_idle.png',
      'sprites/queen_lay.png',
      'sprites/queen_death.png',
      'sprites/egg_idle.png',
      'sprites/egg_hatch.png',
      'sprites/fx_dust.png',
      'sprites/fx_impact.png',
      'backgrounds/background.png',
      'backgrounds/dirt.png',
    ];
    for (final f in files) {
      _images[f] = await Flame.images.load(f);
    }
  }

  Image image(String name) => _images[name]!;

  SpriteAnimation _anim(
    String file,
    int frames,
    double stepTime,
    double frameW,
    double frameH, {
    bool loop = true,
  }) {
    return SpriteAnimation.fromFrameData(
      _images[file]!,
      SpriteAnimationData.sequenced(
        amount: frames,
        stepTime: stepTime,
        textureSize: Vector2(frameW, frameH),
        loop: loop,
      ),
    );
  }

  // --- Worker (16x16) ------------------------------------------------------
  SpriteAnimation workerIdle() => _anim('sprites/worker_idle.png', 2, 0.4, 16, 16);
  SpriteAnimation workerWalk() => _anim('sprites/worker_walk.png', 4, 0.12, 16, 16);
  SpriteAnimation workerCarry() => _anim('sprites/worker_carry.png', 4, 0.12, 16, 16);
  SpriteAnimation workerDig() => _anim('sprites/worker_dig.png', 4, 0.12, 16, 16);
  SpriteAnimation workerFight() => _anim('sprites/worker_fight.png', 3, 0.1, 16, 16);
  SpriteAnimation workerDeath() =>
      _anim('sprites/worker_death.png', 4, 0.12, 16, 16, loop: false);

  // --- Termite (16x16) -----------------------------------------------------
  SpriteAnimation termiteWalk() => _anim('sprites/termite_walk.png', 4, 0.14, 16, 16);
  SpriteAnimation termiteFight() => _anim('sprites/termite_fight.png', 3, 0.1, 16, 16);
  SpriteAnimation termiteDeath() =>
      _anim('sprites/termite_death.png', 4, 0.12, 16, 16, loop: false);

  // --- Queen (32x32) -------------------------------------------------------
  SpriteAnimation queenIdle() => _anim('sprites/queen_idle.png', 2, 0.6, 32, 32);
  SpriteAnimation queenLay() =>
      _anim('sprites/queen_lay.png', 4, 0.25, 32, 32, loop: false);
  SpriteAnimation queenDeath() =>
      _anim('sprites/queen_death.png', 3, 0.2, 32, 32, loop: false);

  // --- Egg (10x10) ---------------------------------------------------------
  SpriteAnimation eggIdle() => _anim('sprites/egg_idle.png', 2, 0.5, 10, 10);
  SpriteAnimation eggHatch() =>
      _anim('sprites/egg_hatch.png', 4, 0.18, 10, 10, loop: false);

  // --- Effects (12x12) -----------------------------------------------------
  SpriteAnimation dust() =>
      _anim('sprites/fx_dust.png', 4, 0.09, 12, 12, loop: false);
  SpriteAnimation impact() =>
      _anim('sprites/fx_impact.png', 4, 0.06, 12, 12, loop: false);
}
