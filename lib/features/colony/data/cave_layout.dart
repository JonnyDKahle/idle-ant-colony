import 'dart:convert';
import 'dart:ui' show Offset, Rect;

import 'package:flutter/services.dart' show rootBundle;

import '../../../core/config/balance.dart';

/// One decorative object baked into the finished background.
class CaveDecoration {
  final String type;
  final Offset position;
  const CaveDecoration(this.type, this.position);
}

/// The predefined cave geometry, loaded from the generated
/// `assets/data/cave_layout.json` (spec §5). This is the single source of
/// truth shared with the asset generator, so the painted background lines up
/// exactly with the excavation cells.
class CaveLayout {
  final double sceneW;
  final double sceneH;
  final double surfaceY;
  final double cellSize;

  /// Ordered excavation cells. Revealed proportionally as the excavation
  /// step advances toward [Balance.excavationSteps].
  final List<Rect> cells;

  final Offset queenAnchor;
  final Offset entranceHole; // surface opening (termite spawn point)
  final Offset entranceInside; // just under the surface (entry target)

  final List<CaveDecoration> decorations;
  final Map<String, Offset> waypoints;
  final List<List<String>> edges;

  const CaveLayout({
    required this.sceneW,
    required this.sceneH,
    required this.surfaceY,
    required this.cellSize,
    required this.cells,
    required this.queenAnchor,
    required this.entranceHole,
    required this.entranceInside,
    required this.decorations,
    required this.waypoints,
    required this.edges,
  });

  double get aspect => sceneW / sceneH;

  /// Number of cells that should be visible at [step] (0..excavationSteps).
  /// Cells are revealed proportionally so any cell count maps cleanly onto
  /// the canonical 100 steps.
  int revealedCellCount(int step) {
    final s = step.clamp(0, Balance.excavationSteps);
    if (s >= Balance.excavationSteps) return cells.length;
    return (cells.length * s / Balance.excavationSteps).round();
  }

  /// The revealed cell rects at [step].
  List<Rect> revealedCells(int step) =>
      cells.sublist(0, revealedCellCount(step));

  /// Centre of the most-recently revealed cell — where the active digging
  /// happens (spec §5 "animation at the active excavation wall").
  Offset activeWall(int step) {
    final n = revealedCellCount(step);
    if (n == 0) return queenAnchor;
    final c = cells[(n - 1).clamp(0, cells.length - 1)];
    return c.center;
  }

  factory CaveLayout.fromJson(Map<String, dynamic> j) {
    Offset off(dynamic v) {
      final l = (v as List).cast<num>();
      return Offset(l[0].toDouble(), l[1].toDouble());
    }

    final cells = (j['cells'] as List).map((c) {
      final m = c as Map<String, dynamic>;
      return Rect.fromLTWH(
        (m['x'] as num).toDouble(),
        (m['y'] as num).toDouble(),
        (m['w'] as num).toDouble(),
        (m['h'] as num).toDouble(),
      );
    }).toList(growable: false);

    final decorations = (j['decorations'] as List).map((d) {
      final m = d as Map<String, dynamic>;
      return CaveDecoration(
        m['type'] as String,
        Offset((m['x'] as num).toDouble(), (m['y'] as num).toDouble()),
      );
    }).toList(growable: false);

    final waypoints = <String, Offset>{};
    (j['waypoints'] as Map<String, dynamic>).forEach((k, v) {
      waypoints[k] = off(v);
    });

    final edges = (j['edges'] as List)
        .map((e) => (e as List).map((s) => s as String).toList())
        .toList();

    return CaveLayout(
      sceneW: (j['sceneW'] as num).toDouble(),
      sceneH: (j['sceneH'] as num).toDouble(),
      surfaceY: (j['surfaceY'] as num).toDouble(),
      cellSize: (j['cellSize'] as num).toDouble(),
      cells: cells,
      queenAnchor: off(j['queenAnchor']),
      entranceHole: off(j['entranceHole']),
      entranceInside: off(j['entranceInside']),
      decorations: decorations,
      waypoints: waypoints,
      edges: edges,
    );
  }

  static CaveLayout parse(String jsonStr) =>
      CaveLayout.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>);

  /// Load the bundled layout asset.
  static Future<CaveLayout> load() async {
    final str = await rootBundle.loadString('assets/data/cave_layout.json');
    return parse(str);
  }
}
