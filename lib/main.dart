import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'core/audio/audio_service.dart';
import 'core/clock/clock.dart';
import 'core/haptics/haptics_service.dart';
import 'core/keep_awake/keep_awake_service.dart';
import 'core/persistence/colony_repository.dart';
import 'features/colony/data/cave_layout.dart';
import 'features/colony/simulation/colony_controller.dart';
import 'features/game/components/sprite_factory.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Portrait only (spec §2, §20).
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  const clock = SystemClock();
  final repo = await ColonyRepository.open();
  final settings = repo.loadSettings();

  final audio = AudioService(settings: settings);
  final haptics = HapticsService(enabled: settings.haptics);
  final keepAwake = KeepAwakeService();

  // Load bundled assets up front so both the menu preview and the live scene
  // share one cached image set.
  final factory = SpriteFactory();
  await factory.loadAll();
  final layout = await CaveLayout.load();

  final controller = await ColonyController.boot(
    repo: repo,
    clock: clock,
    audio: audio,
    haptics: haptics,
    keepAwake: keepAwake,
  );

  await audio.init();

  runApp(App(controller: controller, layout: layout, factory: factory));
}
