// Tema: monocromo con el rojo solo para avisos y récords, cristal esmerilado sobre un fondo con luces suaves.
// Oscuro como la referencia (por defecto) y claro. Tipografía del sistema (SF en Apple, Roboto en Android).
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

class Palette extends ThemeExtension<Palette> {
  final Color bg, text, muted, dim, ink, onInk, accent, ice, track, glassHi, glassLo, edge, spec, orb1, orb2, orb3;
  final bool dark;
  const Palette({required this.bg, required this.text, required this.muted, required this.dim, required this.ink, required this.onInk, required this.accent, required this.ice, required this.track, required this.glassHi, required this.glassLo, required this.edge, required this.spec, required this.orb1, required this.orb2, required this.orb3, required this.dark});

  static const darkP = Palette(
    bg: Color(0xFF060607), text: Color(0xFFF4F4F5), muted: Color(0xFFA6A6AE), dim: Color(0xFF8E8E97), ink: Color(0xFFF2F2F3), onInk: Color(0xFF0B0B0C),
    accent: Color(0xFFFF453A), ice: Color(0xFF64D2FF), track: Color(0x17FFFFFF), glassHi: Color(0x1CFFFFFF), glassLo: Color(0x08FFFFFF), edge: Color(0x17FFFFFF), spec: Color(0x29FFFFFF),
    orb1: Color(0x24FFFFFF), orb2: Color(0x12FFFFFF), orb3: Color(0x2BFF453A), dark: true);
  static const lightP = Palette(
    bg: Color(0xFFECECEE), text: Color(0xFF0B0B0C), muted: Color(0xFF55555C), dim: Color(0xFF6B6B73), ink: Color(0xFF111113), onInk: Color(0xFFFFFFFF),
    accent: Color(0xFFD70015), ice: Color(0xFF0A84FF), track: Color(0x12000000), glassHi: Color(0xCCFFFFFF), glassLo: Color(0x66FFFFFF), edge: Color(0xA6FFFFFF), spec: Color(0xF2FFFFFF),
    orb1: Color(0x2B000000), orb2: Color(0xFFFFFFFF), orb3: Color(0x1CD70015), dark: false);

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
  final base = ThemeData(brightness: b, useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: p.ink, brightness: b, primary: p.ink, onPrimary: p.onInk, error: p.accent, surface: p.bg));
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    extensions: [p],
    textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(), TargetPlatform.iOS: CupertinoPageTransitionsBuilder(), TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(), TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    }),
    sliderTheme: SliderThemeData(activeTrackColor: p.ink, inactiveTrackColor: p.track, thumbColor: p.ink, overlayColor: p.ink.withValues(alpha: 0.12), trackHeight: 6),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: p.ink, contentTextStyle: TextStyle(color: p.onInk, fontWeight: FontWeight.w600), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: b == Brightness.dark ? const Color(0xFF131315) : const Color(0xFFF7F7F8), showDragHandle: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
    dialogTheme: DialogThemeData(backgroundColor: b == Brightness.dark ? const Color(0xFF19191C) : Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: p.track, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
  );
}

/// Estilos de texto habituales.
class T {
  static TextStyle h1(BuildContext c) => TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -1, color: c.pal.text, height: 1.1);
  static TextStyle h2(BuildContext c) => TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -0.5, color: c.pal.text);
  static TextStyle big(BuildContext c, [double s = 30]) => TextStyle(fontSize: s, fontWeight: FontWeight.w800, letterSpacing: -1.1, color: c.pal.text, fontFeatures: const [FontFeature.tabularFigures()], height: 1.05);
  static TextStyle label(BuildContext c) => TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.9, color: c.pal.muted);
  static TextStyle body(BuildContext c) => TextStyle(fontSize: 14.5, color: c.pal.text, height: 1.4);
  static TextStyle muted(BuildContext c, [double s = 13]) => TextStyle(fontSize: s, color: c.pal.muted, height: 1.4);
  static TextStyle b(BuildContext c, [double s = 15]) => TextStyle(fontSize: s, fontWeight: FontWeight.w700, color: c.pal.text);
}
