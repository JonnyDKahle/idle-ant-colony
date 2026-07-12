import 'package:flutter/material.dart';

import '../core/lifecycle/lifecycle_controller.dart';
import '../features/colony/data/cave_layout.dart';
import '../features/colony/presentation/home_screen.dart';
import '../features/colony/simulation/colony_controller.dart';
import '../features/focus_session/presentation/focus_screen.dart';
import '../features/game/components/sprite_factory.dart';
import 'colony_scope.dart';
import 'theme.dart';

/// Root application widget. Owns the [LifecycleController] and provides the
/// [ColonyController] to the tree via [ColonyScope].
class App extends StatefulWidget {
  const App({
    super.key,
    required this.controller,
    required this.layout,
    required this.factory,
  });

  final ColonyController controller;
  final CaveLayout layout;
  final SpriteFactory factory;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final LifecycleController _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = LifecycleController(widget.controller)..attach();
  }

  @override
  void dispose() {
    _lifecycle.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColonyScope(
      controller: widget.controller,
      layout: widget.layout,
      factory: widget.factory,
      child: MaterialApp(
        title: 'Ant Colony',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        home: widget.controller.needsSessionResume
            ? const FocusScreen()
            : const HomeScreen(),
      ),
    );
  }
}
