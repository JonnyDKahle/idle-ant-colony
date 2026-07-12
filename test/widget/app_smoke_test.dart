import 'package:flutter_test/flutter_test.dart';
import 'package:idle_ant_colony/app/app.dart';
import 'package:idle_ant_colony/core/audio/audio_service.dart';
import 'package:idle_ant_colony/core/clock/clock.dart';
import 'package:idle_ant_colony/core/haptics/haptics_service.dart';
import 'package:idle_ant_colony/core/keep_awake/keep_awake_service.dart';
import 'package:idle_ant_colony/core/persistence/colony_repository.dart';
import 'package:idle_ant_colony/features/colony/data/cave_layout.dart';
import 'package:idle_ant_colony/features/colony/simulation/colony_controller.dart';
import 'package:idle_ant_colony/features/game/components/sprite_factory.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// End-to-end wiring smoke test: boots the real controller, loads the real
/// bundled assets (background, sprites, cave layout) and renders the home
/// screen, proving the whole app assembles and the assets are packaged.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app boots to the colony home screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    late final SpriteFactory factory;
    late final CaveLayout layout;
    late final ColonyController controller;

    // Real asset decoding must run on the real event loop, not the test's
    // fake-async clock.
    await tester.runAsync(() async {
      final repo = await ColonyRepository.open();
      factory = SpriteFactory();
      await factory.loadAll();
      layout = await CaveLayout.load();
      controller = await ColonyController.boot(
        repo: repo,
        clock: const SystemClock(),
        audio: AudioService(disabled: true),
        haptics: HapticsService(enabled: false),
        keepAwake: KeepAwakeService(),
      );
    });

    await tester.pumpWidget(
      App(controller: controller, layout: layout, factory: factory),
    );
    await tester.pump();

    expect(find.text('ANT COLONY'), findsOneWidget);
    expect(find.text('START FOCUS SESSION'), findsOneWidget);
    // The bundled cave layout parsed into excavation cells.
    expect(layout.cells, isNotEmpty);
    // Sprite sheets decoded.
    expect(factory.image('backgrounds/background.png').width, 200);
  });
}
