import 'package:flutter/widgets.dart';

import '../features/colony/data/cave_layout.dart';
import '../features/colony/simulation/colony_controller.dart';
import '../features/game/components/sprite_factory.dart';

/// Provides the [ColonyController] (and loaded [CaveLayout] + [SpriteFactory])
/// down the tree and rebuilds dependents when the controller notifies.
class ColonyScope extends InheritedNotifier<ColonyController> {
  const ColonyScope({
    super.key,
    required ColonyController controller,
    required this.layout,
    required this.factory,
    required super.child,
  }) : super(notifier: controller);

  final CaveLayout layout;
  final SpriteFactory factory;

  static ColonyController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<ColonyScope>();
    assert(scope != null, 'ColonyScope not found in context');
    return scope!.notifier!;
  }

  static CaveLayout layoutOf(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<ColonyScope>();
    assert(scope != null, 'ColonyScope not found in context');
    return scope!.layout;
  }

  static SpriteFactory factoryOf(BuildContext context) {
    final scope =
        context.getElementForInheritedWidgetOfExactType<ColonyScope>()?.widget
            as ColonyScope?;
    assert(scope != null, 'ColonyScope not found in context');
    return scope!.factory;
  }

  /// Read the controller without subscribing to rebuilds.
  static ColonyController read(BuildContext context) {
    final scope = context
        .getElementForInheritedWidgetOfExactType<ColonyScope>()
        ?.widget as ColonyScope?;
    assert(scope != null, 'ColonyScope not found in context');
    return scope!.notifier!;
  }

  @override
  bool updateShouldNotify(ColonyScope oldWidget) =>
      notifier != oldWidget.notifier ||
      layout != oldWidget.layout ||
      factory != oldWidget.factory;
}
