// Tema TechLift: monocromo plano, superficies opacas, líneas finas y degradados mínimos en lo principal.
// Oscuro (por defecto) y claro. Tipografía Plus Jakarta Sans.
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

class Palette extends ThemeExtension<Palette> {
  final Color bg, text, muted, dim, ink, onInk, accent, ice, track, glassHi, glassLo, edge, spec, orb1, orb2, orb3, surface;
  final bool dark;
  const Palette({required this.bg, required this.text, required this.muted, required this.dim, required this.ink, required this.onInk, required this.accent, required this.ice, required this.track, required this.glassHi, required this.glassLo, required this.edge, required this.spec, required this.orb1, required this.orb2, required this.orb3, required this.surface, required this.dark});

  // Monocromo plano: grises neutros, superficies opacas y líneas finas. Sin cristal ni color.
  static const darkP = Palette(
    bg: Color(0xFF0B0B0C), text: Color(0xFFF2F2F3), muted: Color(0xFF9A9AA1), dim: Color(0xFF6E6E75), ink: Color(0xFFF2F2F3), onInk: Color(0xFF0B0B0C),
    accent: Color(0xFFE6E6E8), ice: Color(0xFFB4B4BA), track: Color(0xFF1D1D20), glassHi: Color(0xFF1E1E21), glassLo: Color(0xFF141416), edge: Color(0xFF242427), spec: Color(0x00000000),
    orb1: Color(0x00000000), orb2: Color(0x00000000), orb3: Color(0x00000000), surface: Color(0xFF141416), dark: true);
  static const lightP = Palette(
    bg: Color(0xFFF4F4F5), text: Color(0xFF0F0F10), muted: Color(0xFF66666C), dim: Color(0xFF8A8A90), ink: Color(0xFF111113), onInk: Color(0xFFFFFFFF),
    accent: Color(0xFF1A1A1C), ice: Color(0xFF6E6E75), track: Color(0xFFEAEAEC), glassHi: Color(0xFF2A2A2D), glassLo: Color(0xFF111113), edge: Color(0xFFE1E1E4), spec: Color(0x00000000),
    orb1: Color(0x00000000), orb2: Color(0x00000000), orb3: Color(0x00000000), surface: Color(0xFFFFFFFF), dark: false);

  @override
  Palette copyWith() => this;
  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) => (other is Palette && t > 0.5) ? other : this;
}

extension PaletteX on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
}

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.darkP : Palette.lightP;
  final base = ThemeData(brightness: b, useMaterial3: true, fontFamily: 'Jakarta', colorScheme: ColorScheme.fromSeed(seedColor: p.ink, brightness: b, primary: p.ink, onPrimary: p.onInk, error: p.accent, surface: p.bg));
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    extensions: [p],
    textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
    splashFactory: InkRipple.splashFactory, highlightColor: Colors.transparent,
    dividerTheme: DividerThemeData(color: p.edge, thickness: 1, space: 1),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(), TargetPlatform.iOS: CupertinoPageTransitionsBuilder(), TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(), TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    }),
    sliderTheme: SliderThemeData(activeTrackColor: p.ink, inactiveTrackColor: p.track, thumbColor: p.ink, overlayColor: p.ink.withValues(alpha: 0.12), trackHeight: 6),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: p.ink, contentTextStyle: TextStyle(color: p.onInk, fontWeight: FontWeight.w600, fontFamily: 'Jakarta'), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), elevation: 0),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.surface, showDragHandle: true, elevation: 0, modalBarrierColor: Colors.black.withValues(alpha: 0.55), shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22)))),
    dialogTheme: DialogThemeData(backgroundColor: p.surface, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: p.edge))),
    popupMenuTheme: PopupMenuThemeData(color: p.surface, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: p.edge)), textStyle: TextStyle(color: p.text, fontFamily: 'Jakarta', fontWeight: FontWeight.w600)),
    switchTheme: SwitchThemeData(thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.onInk : p.muted), trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.ink : p.track), trackOutlineColor: WidgetStateProperty.all(Colors.transparent)),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.ink, linearTrackColor: p.track, circularTrackColor: p.track),
    textSelectionTheme: TextSelectionThemeData(cursorColor: p.ink, selectionColor: p.ink.withValues(alpha: 0.25), selectionHandleColor: p.ink),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: p.track, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13)),
  );
}

/// Estilos de texto habituales.
class T {
  static TextStyle h1(BuildContext c) => TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.9, color: c.pal.text, height: 1.1);
  static TextStyle h2(BuildContext c) => TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: c.pal.text);
  static TextStyle big(BuildContext c, [double s = 30]) => TextStyle(fontSize: s, fontWeight: FontWeight.w700, letterSpacing: -0.035 * s, color: c.pal.text, fontFeatures: const [FontFeature.tabularFigures()], height: 1.0);
  static TextStyle label(BuildContext c) => TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 0.1, color: c.pal.muted);
  static TextStyle body(BuildContext c) => TextStyle(fontSize: 14.5, color: c.pal.text, height: 1.4);
  static TextStyle muted(BuildContext c, [double s = 13]) => TextStyle(fontSize: s, color: c.pal.muted, height: 1.4);
  static TextStyle b(BuildContext c, [double s = 15]) => TextStyle(fontSize: s, fontWeight: FontWeight.w700, letterSpacing: -0.01 * s, color: c.pal.text);
}

/// Número grande con su unidad pequeña y apagada (como «191,9k kg» en la versión anterior).
class ValueUnit extends StatelessWidget {
  final String value, unit; final double size; final Color? color;
  const ValueUnit(this.value, this.unit, {super.key, this.size = 30, this.color});
  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(children: [
    TextSpan(text: value, style: T.big(context, size).copyWith(color: color)),
    if (unit.isNotEmpty) TextSpan(text: ' $unit', style: TextStyle(fontSize: size * 0.48, fontWeight: FontWeight.w700, letterSpacing: 0, color: context.pal.muted)),
  ]), maxLines: 1, overflow: TextOverflow.fade, softWrap: false);
}
