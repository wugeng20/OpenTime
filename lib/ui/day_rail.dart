import 'package:material_ui/material_ui.dart';

import '../core/city_display.dart';
import 'style.dart';

/// A 24-hour local-day rail. The darkened run is night, the lighter run is
/// daytime, and the pin is the current local instant.
class DayRail extends StatelessWidget {
  const DayRail({super.key, required this.reading});

  final CityReading reading;

  @override
  Widget build(BuildContext context) {
    final OTPalette palette = context.ot;
    return Semantics(
      label:
          '${reading.city.nameZh} 当地 24 小时昼夜条，${reading.daylightLabel}，当前 ${reading.time.hour} 点 ${reading.time.minute} 分',
      child: ExcludeSemantics(
        child: Row(
          children: <Widget>[
            Text(
              '00',
              style: OT.text(size: 9.5, color: palette.faint, numeric: true),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: SizedBox(
                height: 18,
                child: CustomPaint(
                  painter: _DayRailPainter(
                    reading: reading,
                    palette: palette,
                    isDark: Theme.of(context).brightness == Brightness.dark,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '24h',
              style: OT.text(size: 9.5, color: palette.faint, numeric: true),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayRailPainter extends CustomPainter {
  _DayRailPainter({
    required this.reading,
    required this.palette,
    required this.isDark,
  });

  final CityReading reading;
  final OTPalette palette;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0) return;
    const double trackTop = 6.2;
    const double trackHeight = 5.2;
    final RRect track = RRect.fromLTRBAndCorners(
      0,
      trackTop,
      size.width,
      trackTop + trackHeight,
      topLeft: const Radius.circular(3),
      topRight: const Radius.circular(3),
      bottomLeft: const Radius.circular(3),
      bottomRight: const Radius.circular(3),
    );
    final Color night = isDark ? const Color(0xFF343C49) : palette.ink;
    final Color day = isDark
        ? const Color(0xFF7B8799)
        : const Color(0xFFB8C0CB);
    final Color pinFill = palette.paper;
    final Color ring = palette.ink;

    canvas.save();
    canvas.clipRRect(track);
    canvas.drawRect(
      Rect.fromLTRB(0, trackTop, size.width, trackTop + trackHeight),
      Paint()..color = night,
    );

    if (reading.solar.polarDay) {
      canvas.drawRect(
        Rect.fromLTRB(0, trackTop, size.width, trackTop + trackHeight),
        Paint()..color = day,
      );
    } else if (reading.sunriseMinute != null && reading.sunsetMinute != null) {
      final double start = reading.sunriseMinute! / 1440.0;
      final double end = reading.sunsetMinute! / 1440.0;
      if (end >= start) {
        canvas.drawRect(
          Rect.fromLTRB(
            start * size.width,
            trackTop,
            end * size.width,
            trackTop + trackHeight,
          ),
          Paint()..color = day,
        );
      } else {
        // A daylight period that crosses local midnight.
        canvas.drawRect(
          Rect.fromLTRB(0, trackTop, end * size.width, trackTop + trackHeight),
          Paint()..color = day,
        );
        canvas.drawRect(
          Rect.fromLTRB(
            start * size.width,
            trackTop,
            size.width,
            trackTop + trackHeight,
          ),
          Paint()..color = day,
        );
      }
    }
    canvas.restore();

    final double x = (reading.progress * size.width).clamp(
      4.0,
      size.width - 4.0,
    );
    canvas.drawLine(
      Offset(x, 1.6),
      Offset(x, size.height - 1.6),
      Paint()
        ..color = ring
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
    final Offset pin = Offset(x, trackTop + trackHeight / 2);
    canvas.drawCircle(pin, 4.0, Paint()..color = pinFill);
    canvas.drawCircle(
      pin,
      4.0,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = ring,
    );
  }

  @override
  bool shouldRepaint(covariant _DayRailPainter oldDelegate) {
    return oldDelegate.reading.progress != reading.progress ||
        oldDelegate.reading.sunriseMinute != reading.sunriseMinute ||
        oldDelegate.reading.sunsetMinute != reading.sunsetMinute ||
        oldDelegate.reading.solar.polarDay != reading.solar.polarDay ||
        oldDelegate.palette.ink != palette.ink ||
        oldDelegate.isDark != isDark;
  }
}
