import 'package:flutter/material.dart';
import '../models/player.dart';
import '../theme/app_colors.dart';

/// Circular avatar for a player: colored ring, icon inside, optional glow
/// pulse when they're the highlighted/chosen player for the current turn.
class PlayerAvatar extends StatelessWidget {
  final Player player;
  final double size;
  final bool isHighlighted;
  final bool showName;
  final VoidCallback? onTap;

  const PlayerAvatar({
    super.key,
    required this.player,
    this.size = 56,
    this.isHighlighted = false,
    this.showName = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.bgSurfaceRaised,
        border: Border.all(
          color: player.color,
          width: isHighlighted ? 3 : 2,
        ),
        boxShadow: isHighlighted
            ? [
                BoxShadow(
                  color: player.color.withValues(alpha: 0.55),
                  blurRadius: 22,
                  spreadRadius: 2,
                ),
              ]
            : [],
      ),
      child: Icon(
        player.iconData,
        color: player.color,
        size: size * 0.42,
      ),
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        if (showName) ...[
          const SizedBox(height: 6),
          SizedBox(
            width: size + 24,
            child: Text(
              player.name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isHighlighted ? AppColors.textPrimary : AppColors.textMuted,
                    fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ),
        ],
      ],
    );

    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}
