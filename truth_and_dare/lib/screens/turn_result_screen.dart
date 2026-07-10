import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../models/game_models.dart';
import '../providers/game_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/ambient_background.dart';
import '../widgets/gradient_button.dart';
import '../widgets/player_avatar.dart';

class TurnResultScreen extends StatefulWidget {
  const TurnResultScreen({super.key});

  @override
  State<TurnResultScreen> createState() => _TurnResultScreenState();
}

class _TurnResultScreenState extends State<TurnResultScreen> {
  QuestionType? _chosenType;

  @override
  void initState() {
    super.initState();
    // Kick off AI suggestions right away so they're ready by the time the
    // player has picked Truth or Dare.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GameProvider>().fetchAiSuggestions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GameProvider>();
    final turn = provider.currentTurn;
    final session = provider.session;

    if (turn == null || session == null) {
      return const AmbientBackground(child: SizedBox.shrink());
    }

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('It\'s Your Turn')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            children: [
              _TurnHeader(turn: turn, mode: session.mode),
              const SizedBox(height: 28),
              if (_chosenType == null)
                _TypeChoice(onChosen: (type) => setState(() => _chosenType = type))
              else
                _SuggestionsPanel(
                  type: _chosenType!,
                  onChangeType: () => setState(() => _chosenType = null),
                ),
              const SizedBox(height: 28),
              GradientButton(
                label: 'Next Player',
                icon: FontAwesomeIcons.forward,
                gradient: AppColors.dareGradient,
                width: double.infinity,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TurnHeader extends StatelessWidget {
  final TurnResult turn;
  final GameMode mode;
  const _TurnHeader({required this.turn, required this.mode});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PlayerAvatar(player: turn.target, size: 100, isHighlighted: true, showName: false),
        const SizedBox(height: 16),
        Text(
          turn.target.name,
          style: Theme.of(context).textTheme.displayMedium,
        ),
        const SizedBox(height: 8),
        if (mode == GameMode.oneToOne && turn.asker != null)
          Text.rich(
            TextSpan(
              style: Theme.of(context).textTheme.bodyLarge,
              children: [
                TextSpan(text: turn.asker!.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                const TextSpan(text: ' gets to ask the question'),
              ],
            ),
            textAlign: TextAlign.center,
          )
        else
          Text(
            'The whole group asks together',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
      ],
    );
  }
}

class _TypeChoice extends StatelessWidget {
  final void Function(QuestionType) onChosen;
  const _TypeChoice({required this.onChosen});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ChoiceCard(
            label: 'Truth',
            icon: FontAwesomeIcons.commentDots,
            gradient: AppColors.truthGradient,
            onTap: () => onChosen(QuestionType.truth),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _ChoiceCard(
            label: 'Dare',
            icon: FontAwesomeIcons.boltLightning,
            gradient: AppColors.dareGradient,
            onTap: () => onChosen(QuestionType.dare),
          ),
        ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback onTap;
  const _ChoiceCard({
    required this.label,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 32),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 32),
              const SizedBox(height: 10),
              Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows AI-generated suggestions for the chosen type, with a clear
/// loading / unavailable / error state, plus a "show another" / static
/// fallback path so the game never stalls even if Mistral isn't reachable.
class _SuggestionsPanel extends StatelessWidget {
  final QuestionType type;
  final VoidCallback onChangeType;
  const _SuggestionsPanel({required this.type, required this.onChangeType});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GameProvider>();
    final gradient = type == QuestionType.truth ? AppColors.truthGradient : AppColors.dareGradient;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(gradient: gradient, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text('${type.label} ideas', style: Theme.of(context).textTheme.titleLarge),
              ],
            ),
            TextButton(onPressed: onChangeType, child: const Text('Switch')),
          ],
        ),
        const SizedBox(height: 14),
        _buildBody(context, provider, type),
      ],
    );
  }

  Widget _buildBody(BuildContext context, GameProvider provider, QuestionType type) {
    switch (provider.aiStatus) {
      case AiSuggestionStatus.loading:
        return const _LoadingCard();
      case AiSuggestionStatus.ready:
        final list = type == QuestionType.truth
            ? provider.aiSuggestions?.truths ?? []
            : provider.aiSuggestions?.dares ?? [];
        if (list.isEmpty) {
          return _FallbackNotice(
            message: "AI didn't return any ${type.label.toLowerCase()} ideas this round.",
          );
        }
        return Column(
          children: list.map((text) => _SuggestionCard(text: text, badge: 'AI')).toList(),
        );
      case AiSuggestionStatus.unavailable:
        return const _FallbackNotice(
          message:
              'AI suggestions need a Mistral API key on the server. Browse the question library below for now.',
          icon: FontAwesomeIcons.plugCircleXmark,
        );
      case AiSuggestionStatus.error:
        return _FallbackNotice(
          message: provider.aiErrorMessage ?? 'AI suggestions failed to load.',
          icon: FontAwesomeIcons.triangleExclamation,
          onRetry: () => provider.fetchAiSuggestions(),
        );
      case AiSuggestionStatus.idle:
        return const SizedBox.shrink();
    }
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.truthStart),
          ),
          const SizedBox(height: 14),
          Text('Thinking up something good...', style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final String text;
  final String badge;
  const _SuggestionCard({required this.text, required this.badge});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              gradient: AppColors.truthGradient,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FallbackNotice extends StatelessWidget {
  final String message;
  final IconData icon;
  final VoidCallback? onRetry;
  const _FallbackNotice({
    required this.message,
    this.icon = FontAwesomeIcons.circleInfo,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.warning),
              const SizedBox(width: 10),
              Expanded(
                child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
              ),
            ],
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ],
      ),
    );
  }
}
