import 'package:flutter/material.dart';

import '../app/colony_scope.dart';
import '../app/theme.dart';
import '../app/widgets/pixel_widgets.dart';
import '../core/config/balance.dart';

/// Debug-only developer controls (spec §23). Reached only from the home screen
/// under `kDebugMode`, so it is never present in a release build's UI.
class DebugPanel extends StatelessWidget {
  const DebugPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ColonyScope.of(context);
    final s = c.state;

    Widget btn(String label, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(onPressed: onTap, child: Text(label)),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text('DEBUG'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.parchment,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PixelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('phase: ${c.phase.name}',
                      style: const TextStyle(color: AppColors.parchment)),
                  Text('workers: ${s.workerCount}  produced: ${s.totalWorkersProduced}',
                      style: const TextStyle(color: AppColors.parchment)),
                  Text('cave step: ${s.excavationStep}  (${s.cavePercent.round()}%)',
                      style: const TextStyle(color: AppColors.parchment)),
                  Text('workerProg: ${s.workerProgress.toStringAsFixed(3)}',
                      style: const TextStyle(color: AppColors.parchment)),
                  Text('termiteProg: ${s.termiteProgress.toStringAsFixed(3)}',
                      style: const TextStyle(color: AppColors.parchment)),
                  Text('queenAlive: ${s.queenAlive}  sessionActive: ${s.sessionActive}',
                      style: const TextStyle(color: AppColors.parchment)),
                  Text('departure: ${s.departureEpochMs}',
                      style: const TextStyle(color: AppColors.parchment)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            btn('Advance active focus +3 min', () => c.debugAdvanceActiveTime(180)),
            btn('Advance active focus +30 min', () => c.debugAdvanceActiveTime(1800)),
            btn('Advance active focus +5 h (full)',
                () => c.debugAdvanceActiveTime(Balance.targetFullColonySeconds.toDouble())),
            const Divider(color: AppColors.soil),
            btn('Simulate absence 3 min', () => c.debugSimulateAbsence(180)),
            btn('Simulate absence 24 min (max wave)',
                () => c.debugSimulateAbsence(Balance.termiteCapSeconds.toDouble())),
            const Divider(color: AppColors.soil),
            btn('Set population 50', () => c.debugSetPopulation(50)),
            btn('Set population 100', () => c.debugSetPopulation(100)),
            btn('Set cave step 70', () => c.debugSetCaveStep(70)),
            btn('Set cave step 100', () => c.debugSetCaveStep(100)),
            const Divider(color: AppColors.soil),
            btn('Destroy colony', () => c.debugDestroyColony()),
            btn('Start new colony', () => c.startNewColony()),
            btn('Reset all data', () => c.resetAllData()),
          ],
        ),
      ),
    );
  }
}
