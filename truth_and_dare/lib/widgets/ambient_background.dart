import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Ambient backdrop: deep ink base with two soft, out-of-focus glow blobs
/// (violet top-left, amber bottom-right) to keep every screen feeling like
/// part of the same party-night world without being a flat black void.
class AmbientBackground extends StatelessWidget {
  final Widget child;
  const AmbientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.bgDeep),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            left: -100,
            child: _glow(AppColors.truthStart.withValues(alpha: 0.18), 320),
          ),
          Positioned(
            bottom: -140,
            right: -120,
            child: _glow(AppColors.dareStart.withValues(alpha: 0.14), 360),
          ),
          child,
        ],
      ),
    );
  }

  Widget _glow(Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    );
  }
}
