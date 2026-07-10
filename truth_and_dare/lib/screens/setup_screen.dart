import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import '../models/game_models.dart';
import '../models/player.dart';
import '../providers/game_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/ambient_background.dart';
import '../widgets/gradient_button.dart';
import '../widgets/player_avatar.dart';
import 'game_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submitName(GameProvider provider) {
    if (_nameController.text.trim().isEmpty) return;
    provider.addPlayer(_nameController.text);
    _nameController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GameProvider>();

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Set Up Your Game')),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  children: [
                    _ModeSelector(provider: provider),
                    const SizedBox(height: 28),
                    Text('Players', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Add everyone playing tonight (min. 2)',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    _AddPlayerField(
                      controller: _nameController,
                      onSubmit: () => _submitName(provider),
                    ),
                    const SizedBox(height: 16),
                    ...provider.setupPlayers.map(
                      (p) => _PlayerTile(player: p, provider: provider),
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (provider.sessionError != null) ...[
                  Text(
                    provider.sessionError!,
                    style: const TextStyle(color: AppColors.danger, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                ],
                GradientButton(
                  label: provider.hasEnoughPlayers
                      ? 'Start Game · ${provider.setupPlayers.length} players'
                      : 'Add at least 2 players',
                  icon: FontAwesomeIcons.play,
                  width: double.infinity,
                  isLoading: provider.isCreatingSession,
                  onPressed: provider.hasEnoughPlayers
                      ? () async {
                          final success = await provider.startGame();
                          if (success && context.mounted) {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (_) => const GameScreen()),
                            );
                          }
                        }
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeSelector extends StatelessWidget {
  final GameProvider provider;
  const _ModeSelector({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: GameMode.values.map((mode) {
        final selected = provider.setupMode == mode;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: mode == GameMode.group ? 10 : 0),
            child: GestureDetector(
              onTap: () => provider.setMode(mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                decoration: BoxDecoration(
                  color: selected ? null : AppColors.bgSurface,
                  gradient: selected ? AppColors.truthGradient : null,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected ? Colors.transparent : AppColors.borderSubtle,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      mode == GameMode.group ? FontAwesomeIcons.userGroup : FontAwesomeIcons.userPlus,
                      color: Colors.white,
                      size: 22,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      mode.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      mode.description,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _AddPlayerField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSubmit;
  const _AddPlayerField({required this.controller, required this.onSubmit});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Enter a player name'),
            onSubmitted: (_) => onSubmit(),
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: AppColors.truthStart,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onSubmit,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Icon(FontAwesomeIcons.plus, color: Colors.white, size: 18),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlayerTile extends StatelessWidget {
  final Player player;
  final GameProvider provider;
  const _PlayerTile({required this.player, required this.provider});

  void _openCustomizer(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PlayerCustomizerSheet(player: player, provider: provider),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _openCustomizer(context),
            child: PlayerAvatar(player: player, size: 48, showName: false),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(player.name, style: Theme.of(context).textTheme.titleMedium),
          ),
          IconButton(
            onPressed: () => _openCustomizer(context),
            icon: const Icon(FontAwesomeIcons.penToSquare, size: 16, color: AppColors.textMuted),
          ),
          IconButton(
            onPressed: () => provider.removePlayer(player.id),
            icon: const Icon(FontAwesomeIcons.trash, size: 16, color: AppColors.danger),
          ),
        ],
      ),
    );
  }
}

class _PlayerCustomizerSheet extends StatelessWidget {
  final Player player;
  final GameProvider provider;
  const _PlayerCustomizerSheet({required this.player, required this.provider});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Customize ${player.name}', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 20),
          Text('Icon', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: playerIconKeys.map((iconKey) {
              final selected = player.icon == iconKey;
              return GestureDetector(
                onTap: () {
                  provider.updatePlayer(player.id, icon: iconKey);
                },
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? player.color.withValues(alpha: 0.2) : AppColors.bgSurfaceRaised,
                    border: Border.all(
                      color: selected ? player.color : AppColors.borderSubtle,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Icon(
                    playerIconMap[iconKey],
                    color: selected ? player.color : AppColors.textMuted,
                    size: 20,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Text('Color', style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: AppColors.playerPalette.map((color) {
              final selected = _sameColor(player.color, color);
              return GestureDetector(
                onTap: () => provider.updatePlayer(player.id, color: color),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    border: Border.all(
                      color: selected ? Colors.white : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Compares two opaque colors by RGB components. Avoids relying on
/// Color.value (deprecated) or Color.toARGB32() (only available on
/// newer Flutter SDKs), so this works across a broad range of versions.
bool _sameColor(Color a, Color b) {
  return a.r == b.r && a.g == b.g && a.b == b.b;
}
