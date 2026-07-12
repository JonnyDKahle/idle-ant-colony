import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flame/components.dart';

import '../../colony/data/cave_layout.dart';
import '../../colony/simulation/colony_controller.dart';
import 'queen_component.dart';
import 'sprite_factory.dart';
import 'termite_component.dart';
import 'worker_component.dart';

enum _Phase { march, clash, marchQueen, finishing, done }

/// Runs the deterministic, non-interactive combat choreography (spec §10).
///
/// The logical result was already applied + persisted by [ColonyController];
/// this only replays it visually and reports completion, so it can be
/// interrupted at any point without corrupting state (spec §21).
class AttackDirector extends Component {
  AttackDirector({
    required this.factory,
    required this.layout,
    required this.queen,
    required this.chore,
    required this.rng,
    required this.onImpact,
    required this.onComplete,
  });

  final SpriteFactory factory;
  final CaveLayout layout;
  final QueenComponent queen;
  final AttackChoreography chore;
  final math.Random rng;
  final void Function(Vector2 at, bool combat) onImpact;
  final void Function() onComplete;

  final List<TermiteComponent> _termites = [];
  final List<WorkerComponent> _defenders = [];

  _Phase _phase = _Phase.march;
  double _timer = 0;
  late Vector2 _battle;
  late Vector2 _queenPos;
  late Vector2 _entrance;
  late Vector2 _workerStart;

  Vector2 _v(Offset o) => Vector2(o.dx, o.dy);

  @override
  Future<void> onLoad() async {
    _entrance = _v(layout.entranceHole);
    _battle = _v(layout.waypoints['junction'] ?? layout.queenAnchor);
    _queenPos = _v(layout.queenAnchor);
    _workerStart = _v(layout.waypoints['great'] ??
        layout.waypoints['mid'] ??
        layout.queenAnchor);

    final pairs = chore.workerLosses; // == min(workers, termites)
    for (var i = 0; i < chore.termiteCount; i++) {
      final t = TermiteComponent(
        factory: factory,
        position: _entrance + Vector2((rng.nextDouble() - 0.5) * 20, 0),
      );
      _termites.add(t);
      add(t);
    }
    for (var i = 0; i < pairs; i++) {
      final w = WorkerComponent(
        factory: factory,
        layout: layout,
        rng: rng,
        position: _workerStart + Vector2((rng.nextDouble() - 0.5) * 30, 0),
        autonomous: false,
      );
      _defenders.add(w);
      add(w);
    }
  }

  Vector2 _slot(int i, int count, Vector2 center, double yOffset) {
    final spread = math.min(count * 6.0, 120.0);
    final gap = count > 1 ? spread / (count - 1) : 0;
    final x = center.x - spread / 2 + gap * i;
    return Vector2(x, center.y + yOffset);
  }

  @override
  void update(double dt) {
    super.update(dt);
    switch (_phase) {
      case _Phase.march:
        _updateMarch(dt);
        break;
      case _Phase.clash:
        _updateClash(dt);
        break;
      case _Phase.marchQueen:
        _updateMarchQueen(dt);
        break;
      case _Phase.finishing:
        _timer -= dt;
        if (_timer <= 0) _finish();
        break;
      case _Phase.done:
        break;
    }
  }

  void _updateMarch(double dt) {
    var allArrived = true;
    for (var i = 0; i < _termites.length; i++) {
      final arrived = _termites[i]
          .driveTo(_slot(i, _termites.length, _battle, -8), dt, speed: 22);
      allArrived = allArrived && arrived;
    }
    for (var i = 0; i < _defenders.length; i++) {
      final arrived = _defenders[i]
          .driveTo(_slot(i, _defenders.length, _battle, 8), dt, speed: 22);
      allArrived = allArrived && arrived;
    }
    if (allArrived) {
      _phase = _Phase.clash;
      _timer = 0.7;
      for (final t in _termites) {
        t.setFight();
      }
      for (final w in _defenders) {
        w.setFight();
      }
    }
  }

  void _updateClash(double dt) {
    _timer -= dt;
    // brief flashes at the battle line
    if (rng.nextDouble() < dt * 6 && _defenders.isNotEmpty) {
      onImpact(_battle + Vector2((rng.nextDouble() - 0.5) * 60, 0), true);
    }
    if (_timer > 0) return;

    // Kill each paired worker+termite.
    final pairs = chore.workerLosses;
    for (var i = 0; i < pairs; i++) {
      onImpact(_defenders[i].position.clone(), true);
      _defenders[i].die();
      _termites[i].die();
    }
    // Surviving termites continue to the queen; survivors already removed.
    final survivors = _termites.sublist(pairs);
    if (chore.survivingTermites > 0 && survivors.isNotEmpty) {
      _phase = _Phase.marchQueen;
    } else {
      _phase = _Phase.finishing;
      _timer = 0.6;
    }
  }

  void _updateMarchQueen(double dt) {
    final pairs = chore.workerLosses;
    final survivors = _termites.sublist(pairs);
    var allArrived = true;
    for (var i = 0; i < survivors.length; i++) {
      final t = survivors[i];
      if (t.isMounted) {
        final arrived = t.driveTo(
            _queenPos + Vector2((rng.nextDouble() - 0.5) * 8, 6), dt,
            speed: 20);
        allArrived = allArrived && arrived;
      }
    }
    if (allArrived) {
      queen.playDeath();
      onImpact(_queenPos, true);
      _phase = _Phase.finishing;
      _timer = 1.0;
    }
  }

  void _finish() {
    _phase = _Phase.done;
    for (final t in _termites) {
      if (t.isMounted) t.removeFromParent();
    }
    for (final w in _defenders) {
      if (w.isMounted) w.removeFromParent();
    }
    onComplete();
    removeFromParent();
  }
}
