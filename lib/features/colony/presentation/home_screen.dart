import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../app/colony_scope.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/colony_preview.dart';
import '../../../app/widgets/pixel_widgets.dart';
import '../../../core/config/balance.dart';
import '../../high_scores/presentation/high_scores_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../../debug/debug_panel.dart';
import '../../focus_session/presentation/focus_screen.dart';

/// Home / colony overview (spec §3.1). Subtle, minimal, dark. Does NOT start
/// production merely because the app opened.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ColonyScope.of(context);
    final layout = ColonyScope.layoutOf(context);
    final factory = ColonyScope.factoryOf(context);
    final s = controller.state;
    final destroyed = s.isDestroyed;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 4),
              const PixelHeading('ANT COLONY'),
              const SizedBox(height: 2),
              Text(
                destroyed ? 'the colony has fallen' : 'a quiet place to focus',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.parchmentDim, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Center(
                  child: ColonyPreview(
                    layout: layout,
                    factory: factory,
                    excavationStep: s.excavationStep,
                    workerCount: s.workerCount,
                    queenAlive: s.queenAlive,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _summaryChips(s.workerCount, s.cavePercent),
              const SizedBox(height: 16),
              if (destroyed)
                ElevatedButton(
                  onPressed: () => controller.startNewColony(),
                  child: const Text('START NEW COLONY'),
                )
              else
                ElevatedButton(
                  onPressed: () async {
                    await controller.startSession();
                    if (context.mounted) {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const FocusScreen()),
                      );
                    }
                  },
                  child: const Text('START FOCUS SESSION'),
                ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _iconButton(context, Icons.emoji_events_outlined,
                      'High Scores', () {
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const HighScoresScreen()));
                  }),
                  _iconButton(context, Icons.settings_outlined, 'Settings', () {
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const SettingsScreen()));
                  }),
                  if (kDebugMode)
                    _iconButton(context, Icons.bug_report_outlined, 'Debug', () {
                      Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const DebugPanel()));
                    }),
                ],
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryChips(int workers, double cavePercent) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _chip('$workers / ${Balance.maxWorkers}', 'workers'),
        const SizedBox(width: 12),
        _chip('${cavePercent.round()}%', 'cave'),
      ],
    );
  }

  Widget _chip(String value, String label) {
    return PixelPanel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(
                  color: AppColors.parchmentDim, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _iconButton(
      BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return Semantics(
      button: true,
      label: label,
      child: IconButton(
        iconSize: 28,
        color: AppColors.parchment,
        icon: Icon(icon),
        tooltip: label,
        onPressed: onTap,
      ),
    );
  }
}
