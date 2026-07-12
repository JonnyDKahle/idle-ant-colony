import 'package:flame/components.dart';

/// A one-shot pixel effect (dust puff / combat impact) that removes itself
/// when its animation finishes (spec §10 — small impact effects, no gore).
class EffectComponent extends SpriteAnimationComponent {
  EffectComponent({
    required SpriteAnimation animation,
    required Vector2 position,
    double size = 10,
  }) : super(
          animation: animation,
          position: position,
          size: Vector2.all(size),
          anchor: Anchor.center,
          removeOnFinish: true,
          priority: 50,
        );
}
