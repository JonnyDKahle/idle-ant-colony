import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../../app/colony_scope.dart';
import '../../../app/theme.dart';
import '../../../core/config/balance.dart';
import '../../colony/simulation/colony_controller.dart';
import '../../colony/presentation/home_screen.dart';
import '../../game/ant_colony_game.dart';
import '../../summary/presentation/game_over_screen.dart';
import '../../summary/presentation/session_summary_screen.dart';

/// The full-screen colony (spec §3.2). No persistent UI. The only interaction
/// is a 2-second press-and-hold to intentionally end the session.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen>
    with SingleTickerProviderStateMixin {
  late final ColonyController _controller;
  AntColonyGame? _game;
  late final AnimationController _hold;
  Offset _holdAt = Offset.zero;
  bool _holding = false;
  bool _navigatedAway = false;

  @override
  void initState() {
    super.initState();
    _hold = AnimationController(
      vsync: this,
      duration: const Duration(
          milliseconds: (Balance.endSessionHoldSeconds * 1000) ~/ 1),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _endSession();
      });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _controller = ColonyScope.read(context);
      _controller.addListener(_onControllerChanged);
      _game = AntColonyGame(
        controller: _controller,
        layout: ColonyScope.layoutOf(context),
        factory: ColonyScope.factoryOf(context),
      );
      setState(() {});
      await _controller.resumeOnLaunchIfNeeded();
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _hold.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (_navigatedAway || !mounted) return;
    // Colony destroyed: route to game over once the choreography resolved.
    if (_controller.lastGameOver != null && !_controller.sessionActive) {
      _navigatedAway = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const GameOverScreen()),
      );
    }
  }

  Future<void> _endSession() async {
    if (_navigatedAway) return;
    _navigatedAway = true;
    await _controller.endSessionIntentional();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const SessionSummaryScreen()),
    );
  }

  void _startHold(Offset pos) {
    if (!_controller.sessionActive) return;
    setState(() {
      _holding = true;
      _holdAt = pos;
    });
    _hold.forward(from: 0);
  }

  void _cancelHold() {
    if (!_holding) return;
    setState(() => _holding = false);
    _hold.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Listener(
        onPointerDown: (e) => _startHold(e.localPosition),
        onPointerUp: (_) => _cancelHold(),
        onPointerCancel: (_) => _cancelHold(),
        behavior: HitTestBehavior.opaque,
        child: Stack(
          children: [
            if (game != null)
              Positioned.fill(child: GameWidget(game: game))
            else
              const ColoredBox(color: AppColors.background),
            if (_holding)
              Positioned(
                left: _holdAt.dx - 26,
                top: _holdAt.dy - 26,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _hold,
                    builder: (context, _) => Opacity(
                      opacity: 0.35 + 0.5 * _hold.value,
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: CircularProgressIndicator(
                          value: _hold.value,
                          strokeWidth: 3,
                          backgroundColor: Colors.black26,
                          valueColor: const AlwaysStoppedAnimation(
                              AppColors.parchment),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Small helper so other screens can pop back to the home root cleanly.
void popToHome(BuildContext context) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const HomeScreen()),
    (route) => false,
  );
}
