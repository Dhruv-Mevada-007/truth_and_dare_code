import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../models/game_models.dart';
import '../providers/game_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/ambient_background.dart';
import '../widgets/gradient_button.dart';
import '../widgets/player_circle_layout.dart';
import '../widgets/spinning_bottle.dart';
import 'question_library_screen.dart';
import 'turn_result_screen.dart';
import 'home_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  // GlobalKey gives us direct access to SpinningBottleState.triggerSpin(),
  // called AFTER the backend returns the target player so the angle is known.
  final _bottleKey = GlobalKey<SpinningBottleState>();

  Future<void> _handleSpin(GameProvider provider) async {
    // Step 1: ask backend to randomly pick a player. Button stays disabled
    // via provider.isSpinning during this network call.
    await provider.spinBottle();
    if (!mounted) return;

    final turn = provider.currentTurn;
    final session = provider.session;
    if (turn == null || session == null) return;

    // Step 2: now we know exactly who was picked → compute the correct angle.
    final index = session.players.indexWhere((p) => p.id == turn.target.id);
    final angle = PlayerCircleLayout.angleForIndex(index, session.players.length);

    // Step 3: start animation landing precisely on that player's position.
    // provider.isAnimating keeps the button locked for the animation duration.
    provider.setAnimating(true);
    _bottleKey.currentState?.triggerSpin(angle);
  }

  void _onSpinAnimationComplete(GameProvider provider) {
    provider.setAnimating(false);
    if (provider.currentTurn == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const TurnResultScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GameProvider>();
    final session = provider.session;

    if (session == null) {
      return AmbientBackground(
        child: Center(
          child: GradientButton(
            label: 'Back to Home',
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const HomeScreen()),
            ),
          ),
        ),
      );
    }

    final busy = provider.isSpinning || provider.isAnimating;
    final circleSize = MediaQuery.of(context).size.width * 0.82;

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text('Round ${session.currentRound}'),
          actions: [
            IconButton(
              icon: const Icon(FontAwesomeIcons.bookOpen, size: 18),
              tooltip: 'Question library',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const QuestionLibraryScreen()),
              ),
            ),
            IconButton(
              icon: const Icon(FontAwesomeIcons.doorOpen, size: 18),
              tooltip: 'End game',
              onPressed: () => _confirmEndGame(context, provider),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: _ModeBadge(mode: session.mode),
              ),
              Expanded(
                child: Center(
                  child: PlayerCircleLayout(
                    diameter: circleSize,
                    players: session.players,
                    // Highlight the picked player only after the animation settles.
                    highlightedPlayerId: busy ? null : provider.currentTurn?.target.id,
                    center: SpinningBottle(
                      key: _bottleKey,
                      size: circleSize * 0.32,
                      onSpinComplete: () => _onSpinAnimationComplete(provider),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                child: Column(
                  children: [
                    if (provider.sessionError != null) ...[
                      Text(
                        provider.sessionError!,
                        style: const TextStyle(color: AppColors.danger, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                    ],
                    GradientButton(
                      label: busy ? 'Spinning...' : 'Spin the Bottle',
                      icon: FontAwesomeIcons.wineBottle,
                      width: double.infinity,
                      isLoading: provider.isSpinning,
                      onPressed: busy ? null : () => _handleSpin(provider),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmEndGame(BuildContext context, GameProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgSurfaceRaised,
        title: const Text('End this game?'),
        content: const Text('Your session and round history will be cleared.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              provider.endSession();
              Navigator.pop(ctx);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const HomeScreen()),
              );
            },
            child: const Text('End Game', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
  }
}

class _ModeBadge extends StatelessWidget {
  final GameMode mode;
  const _ModeBadge({required this.mode});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              mode == GameMode.group ? FontAwesomeIcons.userGroup : FontAwesomeIcons.userPlus,
              size: 12,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Text(mode.label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}
