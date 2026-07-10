import 'dart:math';
import 'package:flutter/material.dart';
import '../models/player.dart';
import 'player_avatar.dart';

/// Arranges players evenly around a circle (as if sitting around a table
/// passing the phone), with the bottle rendered separately in the center
/// by the parent. Returns the angle (radians, 0 = top/12 o'clock, clockwise)
/// for a given player index via [angleForIndex], so the bottle widget can
/// be told exactly where to point.
class PlayerCircleLayout extends StatelessWidget {
  final List<Player> players;
  final double diameter;
  final Widget center;
  final String? highlightedPlayerId;

  const PlayerCircleLayout({
    super.key,
    required this.players,
    required this.diameter,
    required this.center,
    this.highlightedPlayerId,
  });

  static double angleForIndex(int index, int total) {
    if (total == 0) return 0;
    return (2 * pi * index / total);
  }

  @override
  Widget build(BuildContext context) {
    final radius = diameter / 2;
    const avatarSize = 64.0;

    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Faint guide ring
          Container(
            width: diameter - avatarSize,
            height: diameter - avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1),
            ),
          ),
          center,
          for (var i = 0; i < players.length; i++)
            _positionedAvatar(
              context,
              players[i],
              angleForIndex(i, players.length),
              radius - avatarSize / 2,
              avatarSize,
            ),
        ],
      ),
    );
  }

  Widget _positionedAvatar(
    BuildContext context,
    Player player,
    double angle,
    double r,
    double avatarSize,
  ) {
    // angle = 0 means top (12 o'clock); positive angle rotates clockwise.
    final dx = r * sin(angle);
    final dy = -r * cos(angle);

    return Transform.translate(
      offset: Offset(dx, dy),
      child: PlayerAvatar(
        player: player,
        size: avatarSize,
        isHighlighted: player.id == highlightedPlayerId,
        showName: true,
      ),
    );
  }
}
