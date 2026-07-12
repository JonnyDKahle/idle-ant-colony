import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';

import '../colony/data/cave_layout.dart';
import '../colony/simulation/colony_controller.dart';
import '../../core/config/balance.dart';
import 'components/attack_director.dart';
import 'components/dirt_component.dart';
import 'components/effect_component.dart';
import 'components/queen_component.dart';
import 'components/sprite_factory.dart';
import 'components/worker_component.dart';

/// The colony scene (spec §4/§5/§12). Fixed camera, no scrolling. The game
/// only RENDERS the authoritative state owned by [ColonyController]; it holds
/// no game logic of its own beyond cosmetic choreography.
class AntColonyGame extends FlameGame {
  AntColonyGame._(this.controller, this.layout, this.factory, World world)
      : super(
          world: world,
          camera: CameraComponent.withFixedResolution(
            width: layout.sceneW,
            height: layout.sceneH,
            world: world,
          ),
        );

  factory AntColonyGame({
    required ColonyController controller,
    required CaveLayout layout,
    required SpriteFactory factory,
  }) =>
      AntColonyGame._(controller, layout, factory, World());

  final ColonyController controller;
  final CaveLayout layout;
  final SpriteFactory factory;

  late final QueenComponent _queen;
  final List<WorkerComponent> _workers = [];
  final math.Random _rng = math.Random(1337);

  int _lastWorkerCount = 0;
  int _lastStep = 0;
  bool _lastQueenAlive = true;
  AttackDirector? _director;

  @override
  Future<void> onLoad() async {
    camera.viewfinder.position = Vector2(layout.sceneW / 2, layout.sceneH / 2);

    // Base background (finished cave + surface + sky).
    world.add(
      SpriteComponent(
        sprite: Sprite(factory.image('backgrounds/background.png')),
        size: Vector2(layout.sceneW, layout.sceneH),
        position: Vector2.zero(),
        priority: 0,
      ),
    );

    // Dirt overlay that reveals the cave as excavation advances.
    world.add(
      DirtComponent(
        dirtImage: factory.image('backgrounds/dirt.png'),
        layout: layout,
        stepGetter: () => controller.state.excavationStep,
      ),
    );

    _queen = QueenComponent(
        factory, Vector2(layout.queenAnchor.dx, layout.queenAnchor.dy));
    world.add(_queen);

    _lastWorkerCount = controller.state.workerCount;
    _lastStep = controller.state.excavationStep;
    _lastQueenAlive = controller.state.queenAlive;
    if (!_lastQueenAlive) _queen.playDeath();

    // Seed the ambient population that already exists (e.g. resumed session).
    _syncPopulation(instant: true);
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Drive the foreground simulation (no-op unless actively focusing).
    controller.tickForeground(dt);

    final s = controller.state;

    // Start attack choreography when the controller publishes one.
    if (controller.pendingChoreography != null && _director == null) {
      _startAttack();
    }

    if (_director != null) return; // hold ambient behaviour during combat

    // Production visuals: react to logical changes.
    if (s.workerCount > _lastWorkerCount) {
      _queen.playLay();
      _spawnBirthEffect();
    }
    if (s.excavationStep > _lastStep) {
      _spawnDig();
    }
    if (_lastQueenAlive && !s.queenAlive) {
      _queen.playDeath();
    }
    _lastWorkerCount = s.workerCount;
    _lastStep = s.excavationStep;
    _lastQueenAlive = s.queenAlive;

    _syncPopulation();
  }

  // --- Ambient population ---------------------------------------------------
  void _syncPopulation({bool instant = false}) {
    final desired = math.min(controller.state.workerCount, Balance.maxVisibleWorkers);
    while (_workers.length < desired) {
      final w = WorkerComponent(
        factory: factory,
        layout: layout,
        rng: _rng,
        position: Vector2(layout.queenAnchor.dx, layout.queenAnchor.dy),
      );
      _workers.add(w);
      world.add(w);
    }
    while (_workers.length > desired) {
      final w = _workers.removeLast();
      if (w.isMounted) w.removeFromParent();
    }
  }

  void _spawnBirthEffect() {
    world.add(EffectComponent(
      animation: factory.eggHatch(),
      position: Vector2(layout.queenAnchor.dx - 8, layout.queenAnchor.dy + 4),
      size: 8,
    ));
  }

  void _spawnDig() {
    final wall = layout.activeWall(controller.state.excavationStep);
    world.add(EffectComponent(
      animation: factory.dust(),
      position: Vector2(wall.dx, wall.dy),
      size: 10,
    ));
  }

  void _addImpact(Vector2 at, bool combat) {
    world.add(EffectComponent(
      animation: combat ? factory.impact() : factory.dust(),
      position: at,
      size: 12,
    ));
  }

  // --- Attack ---------------------------------------------------------------
  void _startAttack() {
    // Freeze ambient wanderers while the fight plays out.
    for (final w in _workers) {
      w.autonomous = false;
    }
    final chore = controller.pendingChoreography!;
    final director = AttackDirector(
      factory: factory,
      layout: layout,
      queen: _queen,
      chore: chore,
      rng: _rng,
      onImpact: _addImpact,
      onComplete: _onAttackComplete,
    );
    _director = director;
    world.add(director);
  }

  void _onAttackComplete() {
    _director = null;
    // Reconcile the visible population with the surviving logical population.
    final s = controller.state;
    _lastWorkerCount = s.workerCount;
    _lastQueenAlive = s.queenAlive;
    _syncPopulation(instant: true);
    for (final w in _workers) {
      w.autonomous = s.queenAlive; // resume wandering only if colony survives
    }
    controller.completeAttackChoreography();
  }
}
