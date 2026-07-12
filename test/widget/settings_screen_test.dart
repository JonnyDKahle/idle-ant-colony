import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/app/colony_scope.dart';
import 'package:idle_ant_colony/core/audio/audio_service.dart';
import 'package:idle_ant_colony/core/clock/clock.dart';
import 'package:idle_ant_colony/core/haptics/haptics_service.dart';
import 'package:idle_ant_colony/core/keep_awake/keep_awake_service.dart';
import 'package:idle_ant_colony/core/persistence/colony_repository.dart';
import 'package:idle_ant_colony/features/colony/data/cave_layout.dart';
import 'package:idle_ant_colony/features/colony/simulation/colony_controller.dart';
import 'package:idle_ant_colony/features/game/components/sprite_factory.dart';
import 'package:idle_ant_colony/features/settings/presentation/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

CaveLayout _dummyLayout() => CaveLayout.fromJson({
      'sceneW': 200,
      'sceneH': 432,
      'surfaceY': 72,
      'cellSize': 12,
      'queenAnchor': [90, 156],
      'entranceHole': [100, 72],
      'entranceInside': [100, 90],
      'cells': [
        {'x': 0, 'y': 80, 'w': 12, 'h': 12}
      ],
      'decorations': <dynamic>[],
      'waypoints': {
        'queen': [90, 156]
      },
      'edges': <dynamic>[],
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('settings toggles persist to the controller', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repo = await ColonyRepository.open();
    final controller = await ColonyController.boot(
      repo: repo,
      clock: const SystemClock(),
      audio: AudioService(disabled: true),
      haptics: HapticsService(enabled: false),
      keepAwake: KeepAwakeService(),
    );

    await tester.pumpWidget(ColonyScope(
      controller: controller,
      layout: _dummyLayout(),
      factory: SpriteFactory(),
      child: const MaterialApp(home: SettingsScreen()),
    ));

    expect(controller.settings.soundEffects, true);
    // Toggle sound effects off.
    await tester.tap(find.text('Sound effects'));
    await tester.pumpAndSettle();
    expect(controller.settings.soundEffects, false);

    // Reset-all shows a confirmation dialog.
    await tester.tap(find.text('RESET ALL DATA'));
    await tester.pumpAndSettle();
    expect(find.text('Reset all data?'), findsOneWidget);
  });
}
