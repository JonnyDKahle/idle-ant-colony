import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flame/components.dart';

import '../../colony/data/cave_layout.dart';
import 'sprite_factory.dart';

enum WorkerAnim { idle, walk, carry, dig, fight, death }

/// An ant sprite. When [autonomous] it wanders the predefined waypoint graph
/// (spec §12 — no per-frame pathfinding, just waypoints + simple state).
/// During combat the [AttackDirector] drives it manually ([autonomous]=false).
class WorkerComponent extends SpriteAnimationGroupComponent<WorkerAnim> {
  WorkerComponent({
    required SpriteFactory factory,
    required CaveLayout layout,
    required math.Random rng,
    required Vector2 position,
    this.autonomous = true,
  })  : _factory = factory,
        _layout = layout,
        _rng = rng,
        super(
          position: position,
          size: Vector2.all(10),
          anchor: Anchor.center,
          priority: 25,
        );

  final SpriteFactory _factory;
  final CaveLayout _layout;
  final math.Random _rng;
  bool autonomous;

  static const double _speed = 14; // scene units / sec

  String? _targetNode;
  Vector2? _targetPos;
  double _pauseTimer = 0;
  bool _carrying = false;

  @override
  Future<void> onLoad() async {
    animations = {
      WorkerAnim.idle: _factory.workerIdle(),
      WorkerAnim.walk: _factory.workerWalk(),
      WorkerAnim.carry: _factory.workerCarry(),
      WorkerAnim.dig: _factory.workerDig(),
      WorkerAnim.fight: _factory.workerFight(),
      WorkerAnim.death: _factory.workerDeath(),
    };
    current = WorkerAnim.idle;
    _pickTarget();
  }

  void _pickTarget() {
    final keys = _layout.waypoints.keys.toList();
    if (keys.isEmpty) return;
    // Prefer a neighbour of the current node when known.
    List<String> candidates;
    if (_targetNode != null) {
      candidates = _layout.edges
          .where((e) => e.contains(_targetNode))
          .map((e) => e.first == _targetNode ? e.last : e.first)
          .toList();
    } else {
      candidates = keys;
    }
    if (candidates.isEmpty) candidates = keys;
    _targetNode = candidates[_rng.nextInt(candidates.length)];
    _targetPos = _vec(_layout.waypoints[_targetNode]!);
    _carrying = _rng.nextDouble() < 0.3;
    current = _carrying ? WorkerAnim.carry : WorkerAnim.walk;
  }

  Vector2 _vec(Offset o) => Vector2(o.dx, o.dy);

  @override
  void update(double dt) {
    super.update(dt);
    if (!autonomous) return;

    if (_pauseTimer > 0) {
      _pauseTimer -= dt;
      if (_pauseTimer <= 0) _pickTarget();
      return;
    }
    final target = _targetPos;
    if (target == null) {
      _pickTarget();
      return;
    }
    final delta = target - position;
    final dist = delta.length;
    if (dist < 1.5) {
      // Arrived: sometimes pause and idle, sometimes turn straight around.
      if (_rng.nextDouble() < 0.4) {
        _pauseTimer = 0.4 + _rng.nextDouble() * 1.6;
        current = WorkerAnim.idle;
      } else {
        _pickTarget();
      }
      return;
    }
    final step = delta.normalized() * (_speed * dt);
    position.add(step);
    _faceByDx(delta.x);
  }

  void _faceByDx(double dx) {
    if (dx.abs() < 0.01) return;
    scale.x = dx < 0 ? -1 : 1;
  }

  /// Move manually toward [p] this frame; returns true when close.
  bool driveTo(Vector2 p, double dt, {double speed = 20}) {
    final delta = p - position;
    if (delta.length < 1.5) return true;
    position.add(delta.normalized() * (speed * dt));
    _faceByDx(delta.x);
    return false;
  }

  void setFight() => current = WorkerAnim.fight;
  void setDig() => current = WorkerAnim.dig;

  void die({void Function()? onDone}) {
    autonomous = false;
    current = WorkerAnim.death;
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
