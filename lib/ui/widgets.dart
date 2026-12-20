import 'package:material_ui/material_ui.dart';

import '../core/app_controller.dart';
import 'style.dart';

/// A compact circular icon button used in page headers.
class OTRoundIconButton extends StatelessWidget {
  const OTRoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.filled = false,
    this.size = 38,
    this.iconSize = 19,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool filled;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final Color foreground = filled ? context.ot.onInverse : context.ot.ink;
    final Widget button = Semantics(
      button: true,
      enabled: onTap != null,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: MouseRegion(
          cursor: onTap == null
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: filled ? context.ot.ink : context.ot.paper,
                shape: BoxShape.circle,
                border: filled ? null : Border.all(color: context.ot.line),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: iconSize,
                color: onTap == null ? context.ot.faint : foreground,
              ),
            ),
          ),
        ),
      ),
    );
    return button;
  }
}

/// Primary (ink) or hairline outline pill button.
class OTPillButton extends StatelessWidget {
  const OTPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.filled = true,
    this.expanded = false,
    this.dense = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool filled;
  final bool expanded;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final Color foreground = filled
        ? context.ot.onInverse
        : (onPressed == null ? context.ot.faint : context.ot.ink);
    final Widget labelWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: OT.text(
        size: dense ? 12.5 : 13.5,
        weight: FontWeight.w600,
        color: foreground,
        height: 1.15,
      ),
    );
    final Widget content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 12 : 16,
        vertical: dense ? 7 : 10,
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: dense ? 14 : 16, color: foreground),
            const SizedBox(width: 6),
          ],
          if (expanded)
            Expanded(child: Center(child: labelWidget))
          else
            labelWidget,
        ],
      ),
    );

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: MouseRegion(
        cursor: onPressed == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Container(
            width: expanded ? double.infinity : null,
            decoration: BoxDecoration(
              color: filled
                  ? (onPressed == null ? context.ot.faint : context.ot.ink)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              border: filled ? null : Border.all(color: context.ot.line),
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

IconData weatherIconFor(int? code) {
  if (code == null) return Icons.wb_cloudy_outlined;
  if (code == 0 || code == 1) return Icons.wb_sunny_outlined;
  if (code == 2) return Icons.cloud_outlined;
  if (code == 3) return Icons.cloud_rounded;
  if (code == 45 || code == 48) return Icons.cloud_outlined;
  if (code >= 51 && code <= 57) return Icons.grain_rounded;
  if (code >= 61 && code <= 67) return Icons.water_drop_outlined;
  if (code >= 71 && code <= 77) return Icons.ac_unit_rounded;
  if (code >= 80 && code <= 82) return Icons.water_drop_outlined;
  if (code == 85 || code == 86) return Icons.ac_unit_rounded;
  if (code >= 95) return Icons.flash_on_rounded;
  return Icons.wb_cloudy_outlined;
}

class WeatherGlyph extends StatelessWidget {
  const WeatherGlyph({super.key, this.weatherCode, this.size = 36});

  final int? weatherCode;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color accent = weatherAccentFor(weatherCode, context.ot);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        weatherIconFor(weatherCode),
        size: size * 0.48,
        color: accent,
      ),
    );
  }
}

/// A small semantic accent for a weather glyph. The interface stays monochrome;
/// colour only communicates meaning (sun, precipitation, snow, storm).
Color weatherAccentFor(int? code, OTPalette ot) {
  if (code == null) return ot.muted;
  if (code <= 1) return ot.warning;
  if (code == 95 || code == 96 || code == 99) return ot.warning;
  if ((code >= 51 && code <= 67) ||
      (code >= 71 && code <= 77) ||
      (code >= 80 && code <= 86)) {
    return ot.info;
  }
  return ot.muted;
}

class SyncBadge extends StatelessWidget {
  const SyncBadge({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final bool calibrated = controller.report != null;
    final String label = controller.syncing
        ? '校准中…'
        : calibrated
        ? '已校准'
        : '未校准';
    final OTPalette ot = context.ot;
    final Color tone = controller.syncing
        ? ot.info
        : calibrated
        ? ot.success
        : ot.muted;
    return Semantics(
      label: '网络时间状态：$label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: tone.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: OT.text(
                size: 12.5,
                weight: FontWeight.w600,
                color: tone,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
