import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/core/config/balance.dart';
import 'package:idle_ant_colony/features/colony/data/cave_layout.dart';

Map<String, dynamic> _sampleLayout(int cellCount) {
  return {
    'sceneW': 200,
    'sceneH': 432,
    'surfaceY': 72,
    'cellSize': 12,
    'queenAnchor': [90, 156],
    'entranceHole': [100, 72],
    'entranceInside': [100, 90],
    'cells': List.generate(
        cellCount, (i) => {'x': (i % 16) * 12, 'y': 80 + i, 'w': 12, 'h': 12}),
    'decorations': [
      {'type': 'mushroom', 'x': 40, 'y': 120}
    ],
    'waypoints': {
      'queen': [90, 156],
      'junction': [96, 156],
    },
    'edges': [
      ['queen', 'junction']
    ],
  };
}

void main() {
  group('CaveLayout', () {
    test('parses cells, decorations, waypoints and edges', () {
      final layout = CaveLayout.fromJson(_sampleLayout(100));
      expect(layout.cells.length, 100);
      expect(layout.decorations.length, 1);
      expect(layout.waypoints.containsKey('queen'), true);
      expect(layout.edges.first, ['queen', 'junction']);
      expect(layout.aspect, closeTo(200 / 432, 1e-6));
    });

    test('reveals cells proportionally to excavation step', () {
      final layout = CaveLayout.fromJson(_sampleLayout(100));
      expect(layout.revealedCellCount(0), 0);
      expect(layout.revealedCellCount(50), 50);
      expect(layout.revealedCellCount(Balance.excavationSteps), 100);
      expect(layout.revealedCells(25).length, 25);
    });

    test('handles a cell count that differs from the step count', () {
      final layout = CaveLayout.fromJson(_sampleLayout(150));
      expect(layout.revealedCellCount(0), 0);
      expect(layout.revealedCellCount(100), 150); // fully revealed at max step
      expect(layout.revealedCellCount(50), 75); // proportional
    });

    test('activeWall returns the last revealed cell centre', () {
      final layout = CaveLayout.fromJson(_sampleLayout(100));
      final wall = layout.activeWall(10);
      expect(wall, layout.cells[9].center);
    });
  });
}
