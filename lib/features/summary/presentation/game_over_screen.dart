import 'package:flutter/material.dart';

import '../../../app/colony_scope.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/pixel_widgets.dart';
import '../../../core/utils/format.dart';
import '../../focus_session/presentation/focus_screen.dart';
import '../domain/summary.dart';
import 'session_summary_screen.dart' show highScoreLabel;

/// Game-over screen shown when the colony is destroyed (spec §11).
class GameOverScreen extends StatelessWidget {
  const GameOverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ColonyScope.of(context);
    final GameOverSummary? s = controller.lastGameOver;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 6),
              const PixelHeading('COLONY LOST', color: AppColors.danger),
              const SizedBox(height: 6),
              const Text(
                'The termites reached the queen.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.parchmentDim, fontSize: 13),
              ),
              const SizedBox(height: 12),
              const PixelImage('assets/images/illustrations/game_over.png',
                  height: 100),
              const SizedBox(height: 14),
              if (s != null && s.newHighScore)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Record set: ${s.beatenRecords.map(highScoreLabel).join(' · ')}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: AppColors.accent, fontSize: 12),
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  child: PixelPanel(
                    child: Column(
                      children: [
                        StatRow('Final termite wave', '${s?.finalWave ?? 0}',
                            highlight: true),
                        StatRow(
                            'Max population reached', '${s?.maxPopulation ?? 0}'),
                        StatRow('Total focus invested',
                            Format.duration(s?.totalFocusSeconds ?? 0)),
                        StatRow('Cave completion',
                            Format.percent(s?.cavePercent ?? 0)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    await controller.startNewColony();
                    if (context.mounted) popToHome(context);
                  },
                  child: const Text('START NEW COLONY'),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}
