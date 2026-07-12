import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

import '../../colony/data/cave_layout.dart';

/// Opaque dirt foreground (spec §5). Covers the underground and is clipped so
/// that already-excavated cells punch holes revealing the finished cave
/// background beneath. The clip path is cached and only rebuilt when the
/// excavation step changes, so this is cheap per frame.
class DirtComponent extends PositionComponent {
  DirtComponent({
    required this.dirtImage,
    required this.layout,
    required this.stepGetter,
  }) : super(priority: 10);

  final ui.Image dirtImage;
  final CaveLayout layout;
  final int Function() stepGetter;

  int _cachedStep = -1;
  ui.Path? _clip;
  final Paint _paint = Paint()..filterQuality = FilterQuality.none;

  ui.Rect get _underground => ui.Rect.fromLTWH(
        0,
        layout.surfaceY,
        layout.sceneW,
        layout.sceneH - layout.surfaceY,
      );

  void _rebuild(int step) {
    final full = ui.Path()..addRect(_underground);
    final holes = ui.Path();
    for (final c in layout.revealedCells(step)) {
      holes.addRect(c);
    }
    _clip = ui.Path.combine(ui.PathOperation.difference, full, holes);
    _cachedStep = step;
  }

  @override
  void render(ui.Canvas canvas) {
    final step = stepGetter();
    if (step != _cachedStep || _clip == null) _rebuild(step);
    canvas.save();
    canvas.clipPath(_clip!);
    final src = ui.Rect.fromLTWH(
        0, 0, dirtImage.width.toDouble(), dirtImage.height.toDouble());
    canvas.drawImageRect(dirtImage, src, _underground, _paint);
    canvas.restore();
  }
}
