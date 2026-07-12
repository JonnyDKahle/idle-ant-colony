import 'package:flame/components.dart';

import 'sprite_factory.dart';

enum QueenAnim { idle, lay, death }

/// The queen: idle in her chamber, plays a lay animation on each egg, and a
/// death animation when the colony falls (spec §13).
class QueenComponent extends SpriteAnimationGroupComponent<QueenAnim> {
  QueenComponent(this._factory, Vector2 position)
      : super(
          position: position,
          size: Vector2.all(22),
          anchor: Anchor.center,
          priority: 20,
        );

  final SpriteFactory _factory;

  @override
  Future<void> onLoad() async {
    animations = {
      QueenAnim.idle: _factory.queenIdle(),
      QueenAnim.lay: _factory.queenLay(),
      QueenAnim.death: _factory.queenDeath(),
    };
    current = QueenAnim.idle;
  }

  void playLay() {
    if (current == QueenAnim.death) return;
    current = QueenAnim.lay;
    final ticker = animationTicker;
    if (ticker != null) {
      ticker.reset();
      ticker.onComplete = () {
        if (current == QueenAnim.lay) current = QueenAnim.idle;
      };
    }
  }

  void playDeath() {
    current = QueenAnim.death;
  }
}
