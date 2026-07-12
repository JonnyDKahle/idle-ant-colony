import 'package:flutter/material.dart';

import '../../../app/colony_scope.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/pixel_widgets.dart';

/// Settings (spec §26). Never shown during an active focus session.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ColonyScope.of(context);
    final s = controller.settings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SETTINGS'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.parchment,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PixelPanel(
              child: Column(
                children: [
                  _toggle(context, 'Sound effects', s.soundEffects,
                      (v) => controller.updateSettings(s.copyWith(soundEffects: v))),
                  const Divider(color: AppColors.soil, height: 1),
                  _toggle(context, 'Ambient sound', s.ambience,
                      (v) => controller.updateSettings(s.copyWith(ambience: v))),
                  const Divider(color: AppColors.soil, height: 1),
                  _toggle(context, 'Haptics', s.haptics,
                      (v) => controller.updateSettings(s.copyWith(haptics: v))),
                ],
              ),
            ),
            const SizedBox(height: 20),
            PixelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ABOUT',
                      style: TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1)),
                  const SizedBox(height: 8),
                  const Text(
                    'Ant Colony is a passive focus game. Keep the app open '
                    'and your colony grows; leave, and termites attack based '
                    'on how long you were gone. Stay focused.',
                    style: TextStyle(
                        color: AppColors.parchmentDim, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 8),
                  const Text('Version 1.0.0',
                      style: TextStyle(
                          color: AppColors.parchmentDim, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () => _confirmReset(context, controller),
              child: const Text('RESET ALL DATA'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggle(BuildContext context, String label, bool value,
      ValueChanged<bool> onChanged) {
    // Wrap in a transparent Material so the ListTile has a Material ancestor
    // that is not hidden by the surrounding coloured panel.
    return Material(
      type: MaterialType.transparency,
      child: SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(label,
            style: const TextStyle(color: AppColors.parchment, fontSize: 15)),
        value: value,
        activeThumbColor: AppColors.accent,
        onChanged: onChanged,
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context, controller) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.panel,
        title: const Text('Reset all data?',
            style: TextStyle(color: AppColors.parchment)),
        content: const Text(
          'This permanently deletes your colony, high scores and settings. '
          'This cannot be undone.',
          style: TextStyle(color: AppColors.parchmentDim),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.parchment)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await controller.resetAllData();
      if (context.mounted) Navigator.of(context).pop();
    }
  }
}
