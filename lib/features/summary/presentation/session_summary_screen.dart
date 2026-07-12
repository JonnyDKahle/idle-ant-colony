import 'package:flutter/material.dart';

import '../../../app/colony_scope.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/pixel_widgets.dart';
import '../../../core/config/balance.dart';
import '../../../core/utils/format.dart';
import '../../focus_session/presentation/focus_screen.dart';
import '../../high_scores/domain/high_scores.dart';
import '../domain/summary.dart';

/// Polished summary after an intentional session end (spec §3.3).
class SessionSummaryScreen extends StatelessWidget {
  const SessionSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ColonyScope.of(context);
    final SessionSummary s =
        controller.lastSummary ?? SessionSummary.fromState(controller.state);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 6),
              const PixelHeading('SESSION COMPLETE'),
              const SizedBox(height: 12),
              const PixelImage('assets/images/illustrations/summary.png',
                  height: 96),
              const SizedBox(height: 12),
              if (s.newHighScore) _celebration(s.beatenRecords),
              Expanded(
                child: SingleChildScrollView(
                  child: PixelPanel(
                    child: Column(
                      children: [
                        StatRow('Focus duration', Format.duration(s.focusSeconds),
                            highlight: true),
                        StatRow('Eggs laid', '${s.eggsLaid}'),
                        StatRow('Ants hatched', '${s.antsHatched}'),
                        StatRow('Cave dug (steps)', '${s.excavationSteps}'),
                        StatRow('Attacks survived', '${s.attacksSurvived}'),
                        StatRow('Workers lost', '${s.workersLost}'),
                        StatRow('Colony population',
                            '${s.currentPopulation} / ${Balance.maxWorkers}'),
                        StatRow('Cave completion', Format.percent(s.cavePercent)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => popToHome(context),
                  child: const Text('RETURN TO COLONY'),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _celebration(Set<HighScoreRecord> beaten) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.accent, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, color: AppColors.accent, size: 18),
                const SizedBox(width: 8),
                Text('NEW HIGH SCORE!',
                    style: TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1)),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            beaten.map(highScoreLabel).join(' · '),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.parchmentDim, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

String highScoreLabel(HighScoreRecord r) {
  switch (r) {
    case HighScoreRecord.population:
      return 'Largest population';
    case HighScoreRecord.uninterruptedFocus:
      return 'Longest unbroken focus';
    case HighScoreRecord.cavePercent:
      return 'Deepest cave';
    case HighScoreRecord.totalFocusSession:
      return 'Longest session';
    case HighScoreRecord.termiteWave:
      return 'Biggest wave survived';
  }
}
