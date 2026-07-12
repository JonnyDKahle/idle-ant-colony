import 'package:flutter/widgets.dart';

import '../../features/colony/simulation/colony_controller.dart';

/// Bridges [WidgetsBindingObserver] lifecycle callbacks onto the
/// [ColonyController] (spec §8).
///
/// Only CONFIRMED background states (`paused`, `hidden`, `detached`) count as
/// leaving the app; a transient `inactive` (control centre, a passing banner)
/// is ignored so it does not spuriously create termites. Duplicate callbacks
/// are harmless because the controller/state-machine guard against them.
class LifecycleController with WidgetsBindingObserver {
  LifecycleController(this.colony);

  final ColonyController colony;
  bool _attached = false;

  void attach() {
    if (_attached) return;
    _attached = true;
    WidgetsBinding.instance.addObserver(this);
  }

  void detach() {
    if (!_attached) return;
    _attached = false;
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        colony.onAppResumed();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        colony.onAppBackgrounded();
        break;
      case AppLifecycleState.inactive:
        // Transient — do not treat as a confirmed exit (spec §8).
        break;
    }
  }
}
