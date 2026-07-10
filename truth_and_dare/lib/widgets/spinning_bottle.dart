import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// The signature element of the app: a glassy bottle that spins fast and
/// settles, with a soft spotlight glow sweeping underneath it that lands
/// on the chosen player. Wraps an [AnimationController] so the parent can
/// trigger [spinTo] with a target angle once the backend has decided who
/// the bottle should land on.
class SpinningBottle extends StatefulWidget {
  final double size;
  final VoidCallback? onSpinComplete;
  final bool isSpinning;
  final double targetAngle; // radians, where the bottle should stop

  const SpinningBottle({
    super.key,
    required this.size,
    required this.isSpinning,
    required this.targetAngle,
    this.onSpinComplete,
  });

  @override
  State<SpinningBottle> createState() => SpinningBottleState();
}

class SpinningBottleState extends State<SpinningBottle> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  double _startAngle = 0;
  double _endAngle = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
  }

  @override
  void didUpdateWidget(SpinningBottle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSpinning && !oldWidget.isSpinning) {
      _runSpin();
    }
  }

  void _runSpin() {
    _startAngle = _endAngle;
    // Spin at least 4 full rotations, then land precisely on the target.
    final extraSpins = 4 + Random().nextInt(2);
    _endAngle = _startAngle + (extraSpins * 2 * pi) + widget.targetAngle - (_startAngle % (2 * pi));
    _controller.reset();
    _controller
        .animateTo(1, curve: Curves.easeOutCubic)
        .whenComplete(() => widget.onSpinComplete?.call());
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final angle = _startAngle + (_endAngle - _startAngle) * _controller.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            // Ambient glow spotlight beneath the bottle, rotates with it.
            Transform.rotate(
              angle: angle,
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
              angle: angle,
              child: _BottleGraphic(size: widget.size),
            ),
          ],
        );
      },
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
      child: CustomPaint(
        painter: _BottlePainter(),
      ),
    );
  }
}

class _BottlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    // The bottle points "up" by default (toward 12 o'clock = the player
    // at angle 0 in the surrounding circle), lying along the vertical axis.
    final bodyTop = h * 0.06;
    final bodyBottom = h * 0.58;
    final neckTop = h * -0.04;

    final glassGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.dareStart.withValues(alpha: 0.95),
        AppColors.dareEnd.withValues(alpha: 0.95),
      ],
    );

    final bodyPath = Path()
      ..moveTo(cx - w * 0.07, neckTop)
      ..lineTo(cx + w * 0.07, neckTop)
      ..lineTo(cx + w * 0.07, bodyTop)
      ..quadraticBezierTo(cx + w * 0.22, bodyTop + h * 0.05, cx + w * 0.22, bodyTop + h * 0.18)
      ..lineTo(cx + w * 0.22, bodyBottom - h * 0.06)
      ..quadraticBezierTo(cx + w * 0.22, bodyBottom, cx, bodyBottom)
      ..quadraticBezierTo(cx - w * 0.22, bodyBottom, cx - w * 0.22, bodyBottom - h * 0.06)
      ..lineTo(cx - w * 0.22, bodyTop + h * 0.18)
      ..quadraticBezierTo(cx - w * 0.22, bodyTop + h * 0.05, cx - w * 0.07, bodyTop)
      ..close();

    final paint = Paint()
      ..shader = glassGradient.createShader(Rect.fromLTWH(0, neckTop, w, bodyBottom - neckTop));
    canvas.drawPath(bodyPath, paint);

    // Glass highlight streak
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = w * 0.025
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - w * 0.1, bodyTop + h * 0.1),
      Offset(cx - w * 0.1, bodyBottom - h * 0.12),
      highlightPaint,
    );

    // Cork / cap at the neck
    final capPaint = Paint()..color = const Color(0xFFD4A373);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - w * 0.075, neckTop - h * 0.05, w * 0.15, h * 0.09),
        Radius.circular(w * 0.02),
      ),
      capPaint,
    );

    // Pointer tip glow at the neck end (this is the "business end")
    final tipPaint = Paint()
      ..color = AppColors.dareEnd
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(Offset(cx, neckTop - h * 0.04), w * 0.045, tipPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
