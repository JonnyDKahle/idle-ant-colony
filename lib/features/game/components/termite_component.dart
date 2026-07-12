import 'package:flame/components.dart';

import 'sprite_factory.dart';

enum TermiteAnim { walk, fight, death }

/// Invading termite. Always driven manually by the [AttackDirector]
/// (spec §10 — deterministic, no player interaction).
class TermiteComponent extends SpriteAnimationGroupComponent<TermiteAnim> {
  TermiteComponent({
    required SpriteFactory factory,
    required Vector2 position,
  })  : _factory = factory,
        super(
          position: position,
          size: Vector2.all(12),
          anchor: Anchor.center,
          priority: 30,
        );

  final SpriteFactory _factory;

  @override
  Future<void> onLoad() async {
    animations = {
      TermiteAnim.walk: _factory.termiteWalk(),
      TermiteAnim.fight: _factory.termiteFight(),
      TermiteAnim.death: _factory.termiteDeath(),
    };
    current = TermiteAnim.walk;
  }

  /// Move toward [p]; returns true when close. Faces movement direction.
  bool driveTo(Vector2 p, double dt, {double speed = 18}) {
    final delta = p - position;
    if (delta.length < 1.5) return true;
    position.add(delta.normalized() * (speed * dt));
    if (delta.x.abs() > 0.01) scale.x = delta.x < 0 ? -1 : 1;
    return false;
  }

  void setFight() => current = TermiteAnim.fight;

  void die({void Function()? onDone}) {
    current = TermiteAnim.death;
    final t = animationTicker;
    if (t != null) {
      t.reset();
      t.onComplete = () {
        removeFromParent();
        onDone?.call();
      };
    } else {
      removeFromParent();
      onDone?.call();
    }
  }
}
