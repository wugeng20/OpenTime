import 'package:material_ui/material_ui.dart';

/// Neutral black / white design tokens for the active brightness.
///
/// Cards use a white (or graphite, in dark mode) fill with a cool hairline.
/// Semantic colours are reserved for status, so a healthy clock stays
/// monochrome while failures and stale data are easy to spot.
@immutable
class OTPalette extends ThemeExtension<OTPalette> {
  const OTPalette({
    required this.canvas,
    required this.paper,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.line,
    required this.lineSoft,
    required this.chip,
    required this.inverse,
    required this.onInverse,
    required this.inverseMuted,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.shadow,
  });

  final Color canvas;
  final Color paper;
  final Color ink;
  final Color muted;
  final Color faint;
  final Color line;
  final Color lineSoft;
  final Color chip;
  final Color inverse;
  final Color onInverse;
  final Color inverseMuted;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Color shadow;

  static const OTPalette light = OTPalette(
    canvas: Color(0xFFFFFFFF),
    paper: Color(0xFFFFFFFF),
    ink: Color(0xFF0E1116),
    muted: Color(0xFF5F6875),
    faint: Color(0xFF8F99A8),
    line: Color(0xFFD6DCE4),
    lineSoft: Color(0xFFE8ECF1),
    chip: Color(0xFFF2F4F7),
    inverse: Color(0xFF0D0F13),
    onInverse: Color(0xFFFFFFFF),
    inverseMuted: Color(0xFFADB5C1),
    success: Color(0xFF147D4B),
    warning: Color(0xFFB86906),
    danger: Color(0xFFC83F3F),
    info: Color(0xFF2563EB),
    shadow: Color(0x14000000),
  );

  static const OTPalette dark = OTPalette(
    canvas: Color(0xFF0B0D11),
    paper: Color(0xFF12161D),
    ink: Color(0xFFF3F6FA),
    muted: Color(0xFFA0AABA),
    faint: Color(0xFF6C7788),
    line: Color(0xFF303946),
    lineSoft: Color(0xFF202732),
    chip: Color(0xFF1B222D),
    inverse: Color(0xFFF3F6FA),
    onInverse: Color(0xFF0B0D11),
    inverseMuted: Color(0xFF566170),
    success: Color(0xFF5AD39C),
    warning: Color(0xFFF2B35B),
    danger: Color(0xFFFF7A7A),
    info: Color(0xFF7DABFF),
    shadow: Color(0x66000000),
  );

  static OTPalette of(BuildContext context) =>
      Theme.of(context).extension<OTPalette>() ?? light;

  @override
  OTPalette copyWith({
    Color? canvas,
    Color? paper,
    Color? ink,
    Color? muted,
    Color? faint,
    Color? line,
    Color? lineSoft,
    Color? chip,
    Color? inverse,
    Color? onInverse,
    Color? inverseMuted,
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
    Color? shadow,
  }) {
    return OTPalette(
      canvas: canvas ?? this.canvas,
      paper: paper ?? this.paper,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      faint: faint ?? this.faint,
      line: line ?? this.line,
      lineSoft: lineSoft ?? this.lineSoft,
      chip: chip ?? this.chip,
      inverse: inverse ?? this.inverse,
      onInverse: onInverse ?? this.onInverse,
      inverseMuted: inverseMuted ?? this.inverseMuted,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  OTPalette lerp(covariant OTPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return OTPalette(
      canvas: mix(canvas, other.canvas),
      paper: mix(paper, other.paper),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      faint: mix(faint, other.faint),
      line: mix(line, other.line),
      lineSoft: mix(lineSoft, other.lineSoft),
      chip: mix(chip, other.chip),
      inverse: mix(inverse, other.inverse),
      onInverse: mix(onInverse, other.onInverse),
      inverseMuted: mix(inverseMuted, other.inverseMuted),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      danger: mix(danger, other.danger),
      info: mix(info, other.info),
      shadow: mix(shadow, other.shadow),
    );
  }
}

extension OTBuildContext on BuildContext {
  OTPalette get ot => OTPalette.of(this);
}

/// Shared typography, geometry and the full-screen tokens. Full screen is
/// always a black OLED clock, independent of the in-app light/dark theme.
abstract final class OT {
  // Fixed full-screen tokens. Full screen is intentionally always pure dark.
  static const Color darkBg = Color(0xFF060709);
  static const Color darkPaper = Color(0xFF121316);
  static const Color darkLine = Color(0xFF2B2E35);
  static const Color darkMuted = Color(0xFF9299A5);
  static const Color darkFaint = Color(0xFF626A78);
  static const Color onDark = Color(0xFFF5F7FA);

  static const double compactBreakpoint = 900;
  static const double contentMax = 1220;
  static const double settingsMax = 920;

  // Floating bottom navigation geometry. The shell uses these values to
  // position the capsule; pages use [navClearance] only as bottom padding
  // inside their scroll views, so the capsule never carves out a band from
  // the page viewport.
  static const double navHeightCompact = 56;
  static const double navHeightWide = 50;
  static const double navBottomCompact = 8;
  static const double navBottomWide = 14;
  static const double navGap = 24;

  static double navHeight(bool wide) => wide ? navHeightWide : navHeightCompact;

  static double navBottom(bool wide) => wide ? navBottomWide : navBottomCompact;

  /// Space a scroll view should leave at the end so its last item can be
  /// scrolled fully above the floating capsule.
  static double navClearance(BuildContext context, {required bool wide}) {
    return navHeight(wide) +
        navBottom(wide) +
        MediaQuery.paddingOf(context).bottom +
        navGap;
  }

  /// The font is MiSans. Leave [color] null so text inherits the active theme
  /// (or the surrounding dark surface) instead of freezing a light-only ink.
  static TextStyle text({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    double? letterSpacing,
    bool numeric = false,
  }) {
    return TextStyle(
      fontFamily: 'MiSans',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: numeric
          ? const <FontFeature>[FontFeature.tabularFigures()]
          : null,
    );
  }

  static ThemeData themeData({Brightness brightness = Brightness.light}) {
    final bool isDark = brightness == Brightness.dark;
    final OTPalette p = isDark ? OTPalette.dark : OTPalette.light;
    final ColorScheme scheme = ColorScheme(
      brightness: brightness,
      primary: p.ink,
      onPrimary: p.onInverse,
      secondary: p.muted,
      onSecondary: p.onInverse,
      error: p.danger,
      onError: Colors.white,
      surface: p.canvas,
      onSurface: p.ink,
      outline: p.line,
      outlineVariant: p.lineSoft,
      shadow: p.shadow,
      surfaceContainerHighest: p.chip,
    );
    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: 'MiSans',
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.canvas,
      cardColor: p.paper,
      colorScheme: scheme,
      extensions: <ThemeExtension<dynamic>>[p],
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      dividerColor: p.lineSoft,
      disabledColor: p.faint,
      iconTheme: IconThemeData(color: p.ink),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.ink,
        selectionColor: p.ink.withValues(alpha: 0.16),
        selectionHandleColor: p.ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.paper,
        hintStyle: text(size: 14, color: p.faint),
        labelStyle: text(size: 12, color: p.muted),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.ink, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.danger, width: 1.4),
        ),
        errorStyle: text(size: 11.5, color: p.danger, height: 1.4),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.inverse,
        contentTextStyle: text(
          size: 13,
          color: p.onInverse,
          weight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.inverse,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: text(size: 12, color: p.onInverse),
        waitDuration: const Duration(milliseconds: 500),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thickness: WidgetStateProperty.resolveWith<double?>(
          (Set<WidgetState> states) =>
              states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.dragged)
              ? 5
              : 3,
        ),
        radius: const Radius.circular(99),
        thumbColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) => p.muted.withValues(
            alpha:
                states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.dragged)
                ? 0.74
                : 0.5,
          ),
        ),
        trackVisibility: const WidgetStatePropertyAll<bool>(false),
        crossAxisMargin: 2,
        mainAxisMargin: 4,
        minThumbLength: 36,
        interactive: true,
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: 'MiSans',
        bodyColor: p.ink,
        displayColor: p.ink,
      ),
      primaryTextTheme: base.primaryTextTheme.apply(
        fontFamily: 'MiSans',
        bodyColor: p.ink,
        displayColor: p.ink,
      ),
    );
  }
}

/// Reusable hairline-bordered card. Its colours come from the active theme.
class OTPlate extends StatelessWidget {
  const OTPlate({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 16,
    this.color,
    this.borderColor,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final OTPalette ot = context.ot;
    final BorderRadius borderRadius = BorderRadius.circular(radius);
    final Widget content = Padding(padding: padding, child: child);
    return Material(
      color: color ?? ot.paper,
      shape: RoundedRectangleBorder(
        borderRadius: borderRadius,
        side: BorderSide(color: borderColor ?? ot.lineSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : InkWell(
              onTap: onTap,
              borderRadius: borderRadius,
              child: Semantics(
                button: true,
                label: semanticLabel,
                child: content,
              ),
            ),
    );
  }
}
