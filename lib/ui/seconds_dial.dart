import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'style.dart';

/// The seconds are the moving part of a clock, so they get their own little
/// instrument: a 60-tick track with a bright trail and a tabular numeral in
/// the middle. It deliberately uses discrete steps (one rebuild per second)
/// instead of a continuous spring so the readout is easy to compare against a
/// watch or a BIOS clock.
class SecondsDial extends StatelessWidget {
  const SecondsDial({
    super.key,
    required this.second,
    required this.foreground,
    required this.dim,
    this.diameter = 64,
    this.fontSize = 25,
  });

  final int second;
  final Color foreground;
  final Color dim;
  final double diameter;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final int value = second % 60;
    return SizedBox(
      width: diameter,
      height: diameter,
      child: CustomPaint(
        painter: _SecondsDialPainter(
          second: value,
          foreground: foreground,
          dim: dim,
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  value.toString().padLeft(2, '0'),
                  style: OT.text(
                    size: fontSize,
                    weight: FontWeight.w600,
                    color: foreground,
                    numeric: true,
                    height: 0.95,
                    letterSpacing: -fontSize * 0.05,
                  ),
                ),
                SizedBox(height: diameter * 0.025),
                Text(
                  'SEC',
                  style: OT.text(
                    size: math.max(7.0, fontSize * 0.31),
                    weight: FontWeight.w600,
                    color: dim,
                    letterSpacing: 1.15,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondsDialPainter extends CustomPainter {
  const _SecondsDialPainter({
    required this.second,
    required this.foreground,
    required this.dim,
  });

  final int second;
  final Color foreground;
  final Color dim;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double outer = math.min(size.width, size.height) / 2 - 1.3;
    const int tickCount = 60;
    final Paint base = Paint()..strokeCap = StrokeCap.round;

    for (int i = 0; i < tickCount; i++) {
      final bool major = i % 5 == 0;
      final bool active = i <= second;
      final double angle = -math.pi / 2 + i * 2 * math.pi / tickCount;
      final double inner = outer - (major ? 7.2 : 3.8) * size.width / 64;
      final Offset from =
          center + Offset(math.cos(angle), math.sin(angle)) * inner;
      final Offset to =
          center + Offset(math.cos(angle), math.sin(angle)) * outer;
      base
        ..color = active ? foreground : dim
        ..strokeWidth = (major ? 1.65 : 1.0) * size.width / 64;
      canvas.drawLine(from, to, base);
    }

    // A small cap at the live tick makes the current second pop without
    // turning the instrument into a stopwatch animation.
    final double headAngle = -math.pi / 2 + second * 2 * math.pi / tickCount;
    final Offset head =
        center +
        Offset(math.cos(headAngle), math.sin(headAngle)) * (outer - 1.2);
    canvas.drawCircle(
      head,
      1.55 * size.width / 64,
      Paint()..color = foreground,
    );
  }

  @override
  bool shouldRepaint(covariant _SecondsDialPainter oldDelegate) {
    return oldDelegate.second != second ||
        oldDelegate.foreground != foreground ||
        oldDelegate.dim != dim;
  }
}
