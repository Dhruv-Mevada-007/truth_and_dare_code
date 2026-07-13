import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// The signature element of the app: a glassy bottle that spins fast and
/// settles precisely on [targetAngle] (radians, 0 = top / 12 o'clock,
/// clockwise). Call [SpinningBottleState.triggerSpin] to start a spin —
/// the caller must have the final angle ready before calling it, so the
/// bottle always lands on exactly the right player.
class SpinningBottle extends StatefulWidget {
  final double size;
  final VoidCallback? onSpinComplete;

  const SpinningBottle({
    super.key,
    required this.size,
    this.onSpinComplete,
  });

  @override
  State<SpinningBottle> createState() => SpinningBottleState();
}

class SpinningBottleState extends State<SpinningBottle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  // Accumulated angle so each spin continues from where the last one stopped.
  double _currentAngle = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  /// Starts the spin animation ending precisely on [targetAngle].
  /// [targetAngle]: 0 = top / 12 o'clock, increases clockwise, in radians.
  /// Must be called AFTER the backend returns the target player so the
  /// angle is already known — the bottle will land on exactly that player.
  void triggerSpin(double targetAngle) {
    final extraSpins = 4 + Random().nextInt(3); // 4, 5, or 6 full rotations

    // Normalise current resting angle into [0, 2π) then compute the forward
    // delta to reach targetAngle, always going clockwise (never backwards).
    final currentNorm = _currentAngle % (2 * pi);
    final delta = (targetAngle - currentNorm + 2 * pi) % (2 * pi);
    final startAngle = _currentAngle;
    final endAngle = _currentAngle + extraSpins * 2 * pi + delta;

    _controller.reset();
    final anim = Tween<double>(begin: startAngle, end: endAngle)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    anim.addListener(() => setState(() => _currentAngle = anim.value));

    _controller.forward().whenComplete(() {
      _currentAngle = endAngle;
      widget.onSpinComplete?.call();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Ambient glow spotlight sweeps with the bottle neck.
        Transform.rotate(
          angle: _currentAngle,
          child: Container(
            width: widget.size * 1.35,
            height: widget.size * 0.42,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  AppColors.truthStart.withValues(alpha: 0.35),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Transform.rotate(
          angle: _currentAngle,
          child: _BottleGraphic(size: widget.size),
        ),
      ],
    );
  }
}

class _BottleGraphic extends StatelessWidget {
  final double size;
  const _BottleGraphic({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _BottlePainter()),
    );
  }
}

class _BottlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // The bottle neck (pointer tip) is drawn at the very TOP of the canvas.
    // Unrotated angle = 0 → neck points at 12 o'clock = player[0] seat.
    // Transform.rotate(angle) rotates clockwise to reach other players.
    // This must match PlayerCircleLayout._positionedAvatar which places
    // player[i] at angle = 2π*i/n clockwise from the top.
    const neckTip = 0.01;     // fraction of h — the pointer sits at the top
    const neckBase = 0.18;    // where the neck meets the body
    const bodyBottom = 0.64;

    final glassGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.dareStart.withValues(alpha: 0.95),
        AppColors.dareEnd.withValues(alpha: 0.95),
      ],
    );

    final shader = glassGradient.createShader(
      Rect.fromLTWH(0, h * neckTip, w, h * (bodyBottom - neckTip)),
    );

    // Neck
    final neckPath = Path()
      ..moveTo(cx - w * 0.065, h * (neckTip + 0.04))
      ..lineTo(cx + w * 0.065, h * (neckTip + 0.04))
      ..lineTo(cx + w * 0.065, h * neckBase)
      ..lineTo(cx - w * 0.065, h * neckBase)
      ..close();
    canvas.drawPath(neckPath, Paint()..shader = shader);

    // Body
    final bodyPath = Path()
      ..moveTo(cx - w * 0.065, h * neckBase)
      ..lineTo(cx + w * 0.065, h * neckBase)
      ..quadraticBezierTo(cx + w * 0.22, h * (neckBase + 0.06), cx + w * 0.22, h * (neckBase + 0.18))
      ..lineTo(cx + w * 0.22, h * (bodyBottom - 0.06))
      ..quadraticBezierTo(cx + w * 0.22, h * bodyBottom, cx, h * bodyBottom)
      ..quadraticBezierTo(cx - w * 0.22, h * bodyBottom, cx - w * 0.22, h * (bodyBottom - 0.06))
      ..lineTo(cx - w * 0.22, h * (neckBase + 0.18))
      ..quadraticBezierTo(cx - w * 0.22, h * (neckBase + 0.06), cx - w * 0.065, h * neckBase)
      ..close();
    canvas.drawPath(bodyPath, Paint()..shader = shader);

    // Highlight streak on the body
    canvas.drawLine(
      Offset(cx - w * 0.1, h * (neckBase + 0.06)),
      Offset(cx - w * 0.1, h * (bodyBottom - 0.1)),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..strokeWidth = w * 0.025
        ..strokeCap = StrokeCap.round,
    );

    // Cork
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.07, h * neckTip, w * 0.14, h * 0.055),
        Radius.circular(w * 0.018),
      ),
      Paint()..color = const Color(0xFFD4A373),
    );

    // Glowing tip — the "business end" at the very top
    canvas.drawCircle(
      Offset(cx, h * (neckTip + 0.02)),
      w * 0.05,
      Paint()
        ..color = AppColors.dareEnd
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    // Bright centre dot for visibility
    canvas.drawCircle(
      Offset(cx, h * (neckTip + 0.02)),
      w * 0.025,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
