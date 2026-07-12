import 'package:flutter/material.dart';

import '../../../app/colony_scope.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/pixel_widgets.dart';
import '../../../core/config/balance.dart';
import '../../../core/utils/format.dart';

/// All-time high scores (spec §3.3, §16).
class HighScoresScreen extends StatelessWidget {
  const HighScoresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hs = ColonyScope.of(context).highScores;

    return Scaffold(
      appBar: AppBar(
        title: const Text('HIGH SCORES'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.parchment,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const PixelImage('assets/images/illustrations/summary.png',
                  height: 84),
              const SizedBox(height: 16),
              PixelPanel(
                child: Column(
                  children: [
                    StatRow('Largest population',
                        '${hs.largestPopulation} / ${Balance.maxWorkers}',
                        highlight: true),
                    StatRow('Longest unbroken focus',
                        Format.duration(hs.longestUninterruptedFocusSeconds)),
                    StatRow('Deepest cave',
                        Format.percent(hs.highestCavePercent)),
                    StatRow('Longest session',
                        Format.duration(hs.longestTotalFocusSessionSeconds)),
                    StatRow('Biggest wave survived',
                        '${hs.largestTermiteWaveSurvived}'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
