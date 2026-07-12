import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../features/colony/data/cave_layout.dart';
import '../../features/game/components/sprite_factory.dart';

/// A cheap, STATIC render of the colony in its saved state for the menu
/// screens (spec §3.1). Uses the same background/dirt images and cave layout
/// as the live scene, so the home screen matches the focus scene — but it
/// runs no simulation and never advances production.
class ColonyPreview extends StatelessWidget {
  const ColonyPreview({
    super.key,
    required this.layout,
    required this.factory,
    required this.excavationStep,
    required this.workerCount,
    required this.queenAlive,
  });

  final CaveLayout layout;
  final SpriteFactory factory;
  final int excavationStep;
  final int workerCount;
  final bool queenAlive;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: AspectRatio(
        aspectRatio: layout.aspect,
        child: CustomPaint(
          painter: _ColonyPreviewPainter(
            layout: layout,
            background: factory.image('backgrounds/background.png'),
            dirt: factory.image('backgrounds/dirt.png'),
            queenSheet: factory.image('sprites/queen_idle.png'),
            queenDeathSheet: factory.image('sprites/queen_death.png'),
            workerSheet: factory.image('sprites/worker_idle.png'),
            excavationStep: excavationStep,
            workerCount: workerCount,
            queenAlive: queenAlive,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _ColonyPreviewPainter extends CustomPainter {
  _ColonyPreviewPainter({
    required this.layout,
    required this.background,
    required this.dirt,
    required this.queenSheet,
    required this.queenDeathSheet,
    required this.workerSheet,
    required this.excavationStep,
    required this.workerCount,
    required this.queenAlive,
  });

  final CaveLayout layout;
  final ui.Image background;
  final ui.Image dirt;
  final ui.Image queenSheet;
  final ui.Image queenDeathSheet;
  final ui.Image workerSheet;
  final int excavationStep;
  final int workerCount;
  final bool queenAlive;

  final Paint _p = Paint()..filterQuality = FilterQuality.none;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / layout.sceneW;
    canvas.save();
    canvas.scale(scale);

    // Background
    canvas.drawImageRect(
      background,
      Rect.fromLTWH(
          0, 0, background.width.toDouble(), background.height.toDouble()),
      Rect.fromLTWH(0, 0, layout.sceneW, layout.sceneH),
      _p,
    );

    // Dirt overlay clipped to unexcavated region
    final underground = Rect.fromLTWH(
        0, layout.surfaceY, layout.sceneW, layout.sceneH - layout.surfaceY);
    final full = ui.Path()..addRect(underground);
    final holes = ui.Path();
    for (final c in layout.revealedCells(excavationStep)) {
      holes.addRect(c);
    }
    final clip = ui.Path.combine(ui.PathOperation.difference, full, holes);
    canvas.save();
    canvas.clipPath(clip);
    canvas.drawImageRect(
      dirt,
      Rect.fromLTWH(0, 0, dirt.width.toDouble(), dirt.height.toDouble()),
      underground,
      _p,
    );
    canvas.restore();

    // Queen
    final q = layout.queenAnchor;
    final sheet = queenAlive ? queenSheet : queenDeathSheet;
    canvas.drawImageRect(
      sheet,
      const Rect.fromLTWH(0, 0, 32, 32),
      Rect.fromCenter(center: Offset(q.dx, q.dy), width: 22, height: 22),
      _p,
    );

    // A handful of static workers scattered on revealed waypoints.
    if (queenAlive && workerCount > 0) {
      final nodes = layout.waypoints.values.toList();
      final n = workerCount.clamp(0, nodes.length * 2);
      for (var i = 0; i < n; i++) {
        final base = nodes[i % nodes.length];
        final jitterX = ((i * 37) % 14) - 7.0;
        final jitterY = ((i * 19) % 8) - 4.0;
        canvas.drawImageRect(
          workerSheet,
          const Rect.fromLTWH(0, 0, 16, 16),
          Rect.fromCenter(
              center: Offset(base.dx + jitterX, base.dy + jitterY),
              width: 10,
              height: 10),
          _p,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ColonyPreviewPainter old) =>
      old.excavationStep != excavationStep ||
      old.workerCount != workerCount ||
      old.queenAlive != queenAlive;
}
