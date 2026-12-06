// Componentes de cristal: fondo con luces, tarjeta de cristal, pastillas, respuesta al pulsar y título discontinuo.
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../theme.dart';

/// Fondo con orbes de luz difuminados que se mueven muy despacio (lo que hace que el cristal «se note»).
class GlassBackground extends StatefulWidget {
  final Widget child;
  const GlassBackground({super.key, required this.child});
  @override
  State<GlassBackground> createState() => _GlassBackgroundState();
}

class _GlassBackgroundState extends State<GlassBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat(reverse: true);
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce) _c.stop();
    Widget orb(Color c, double size) => ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: 70, sigmaY: 70), child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c, c.withValues(alpha: 0)]))));
    return Stack(children: [
      Positioned.fill(child: ColoredBox(color: p.bg)),
      Positioned.fill(child: AnimatedBuilder(animation: _c, builder: (context, _) {
        final t = Curves.easeInOut.transform(_c.value); final s = MediaQuery.of(context).size; final m = math.max(s.width, s.height);
        return Stack(children: [
          Positioned(left: -0.25 * m + 0.06 * m * t, top: -0.25 * m + 0.05 * m * t, child: orb(p.orb1, 0.75 * m)),
          Positioned(right: -0.3 * m + 0.05 * m * t, bottom: -0.3 * m - 0.04 * m * t, child: orb(p.orb3, 0.7 * m)),
          Positioned(right: -0.1 * m - 0.04 * m * t, top: 0.15 * s.height, child: orb(p.orb2, 0.5 * m)),
        ]);
      })),
      Positioned.fill(child: widget.child),
    ]);
  }
}

/// Escala al pulsar (respuesta táctil inmediata) + háptica ligera.
class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  final String? semantics;
  const Press({super.key, required this.child, this.onTap, this.onLongPress, this.scale = 0.97, this.semantics});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null && widget.onLongPress == null) return widget.child;
    final reduce = MediaQuery.of(context).disableAnimations;
    return Semantics(button: true, label: widget.semantics, child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true), onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: () { HapticFeedback.selectionClick(); widget.onTap?.call(); },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(scale: _down && !reduce ? widget.scale : 1, duration: const Duration(milliseconds: 120), curve: Curves.easeOut, child: widget.child),
    ));
  }
}

/// Tarjeta de cristal: degradado de luz, borde especular, desenfoque del fondo y sombra profunda.
class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final bool hero;
  final String? semantics;
  final bool blur;
  /// Por defecto, superficie plana y tranquila; `hero` o `blur` activan el cristal (desenfoque + brillo).
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 22, this.onTap, this.hero = false, this.semantics, this.blur = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final grad = hero
        ? (p.dark ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0x33FFFFFF), Color(0x0FFFFFFF)]) : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF34343A), Color(0xFF0A0A0B)]))
        : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: blur ? [p.glassHi, p.glassLo] : [p.surface, p.surface]);
    final glassy = hero || blur;
    Widget body = Container(
      padding: padding,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), gradient: grad, border: Border.all(color: hero ? const Color(0x24FFFFFF) : p.edge)),
      foregroundDecoration: glassy ? BoxDecoration(borderRadius: BorderRadius.circular(radius), border: GradientBoxBorder(radius: radius, color: p.spec)) : null,
      child: DefaultTextStyle.merge(style: TextStyle(color: hero ? Colors.white : p.text), child: child),
    );
    body = ClipRRect(borderRadius: BorderRadius.circular(radius), child: glassy ? BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22), child: body) : body);
    if (glassy) body = DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: p.dark ? 0.4 : 0.1), blurRadius: 36, offset: const Offset(0, 16), spreadRadius: -18)]), child: body);
    return onTap == null ? Semantics(container: true, label: semantics, child: body) : Press(onTap: onTap, semantics: semantics, scale: 0.985, child: body);
  }
}

/// Borde especular: más brillo arriba a la izquierda, como una lámina de vidrio iluminada desde arriba.
class GradientBoxBorder extends BoxBorder {
  final double radius;
  final Color color;
  const GradientBoxBorder({required this.radius, required this.color});
  @override
  BorderSide get top => BorderSide.none;
  @override
  BorderSide get bottom => BorderSide.none;
  @override
  EdgeInsetsGeometry get dimensions => const EdgeInsets.all(1);
  @override
  bool get isUniform => true;
  @override
  ShapeBorder scale(double t) => this;
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection, BoxShape shape = BoxShape.rectangle, BorderRadius? borderRadius}) {
    final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1
      ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, color.withValues(alpha: 0.05), color.withValues(alpha: 0.0), color.withValues(alpha: 0.35)], stops: const [0, 0.35, 0.62, 1]).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(radius)), paint);
  }
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path()..addRRect(RRect.fromRectAndRadius(rect.deflate(1), Radius.circular(radius)));
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
}

/// Pastilla (chip) informativa o seleccionable.
class Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final bool selected, accent, onHero;
  final VoidCallback? onTap;
  const Pill(this.text, {super.key, this.icon, this.selected = false, this.accent = false, this.onHero = false, this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bg = selected ? p.ink : accent ? p.accent.withValues(alpha: 0.16) : onHero ? Colors.white.withValues(alpha: 0.12) : p.track;
    final fg = selected ? p.onInk : accent ? p.accent : onHero ? Colors.white : p.text;
    final w = AnimatedContainer(duration: const Duration(milliseconds: 180), padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8), constraints: const BoxConstraints(minHeight: 38),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)], Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 13.5))]));
    return onTap == null ? w : Press(onTap: onTap, semantics: text, child: Semantics(selected: selected, child: w));
  }
}

/// Botón principal (tinta) o secundario (cristal), de al menos 54 px de alto.
class Btn extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool secondary, light, danger, small;
  const Btn(this.text, {super.key, this.icon, this.onTap, this.secondary = false, this.light = false, this.danger = false, this.small = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final bg = danger ? p.accent : light ? Colors.white : secondary ? p.track : p.ink;
    final fg = danger ? Colors.white : light ? const Color(0xFF0B0B0C) : secondary ? p.text : p.onInk;
    return Opacity(opacity: onTap == null ? 0.45 : 1, child: Press(onTap: onTap, semantics: text, child: Container(
      height: small ? 44 : 56, padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(small ? 15 : 19), boxShadow: secondary ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 12), spreadRadius: -14)]),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Icon(icon, color: fg, size: small ? 18 : 20), const SizedBox(width: 9)], Flexible(child: Text(text, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: small ? 14 : 16)))]),
    )));
  }
}

/// Título con borde discontinuo (como la tarjeta «Hoy» de la referencia).
class DashedTitle extends StatelessWidget {
  final String text;
  final Color color;
  const DashedTitle(this.text, {super.key, this.color = Colors.white});
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _DashPainter(color.withValues(alpha: 0.4)), child: Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: Text(text, style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, letterSpacing: -1.6, color: color, height: 1.1))));
}

class _DashPainter extends CustomPainter {
  final Color c;
  _DashPainter(this.c);
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    final paint = Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = 1.5;
    for (final m in path.computeMetrics()) { double d = 0; while (d < m.length) { canvas.drawPath(m.extractPath(d, d + 7), paint); d += 12; } }
  }
  @override
  bool shouldRepaint(covariant _DashPainter old) => old.c != c;
}

/// Encabezado de sección en mayúsculas pequeñas.
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(4, 22, 4, 10), child: Row(children: [Expanded(child: Semantics(header: true, child: Text(text.toUpperCase(), style: T.label(context)))), ?trailing]));
}

/// Entrada escalonada (aparece subiendo) para listas y paneles.
class Rise extends StatelessWidget {
  final Widget child;
  final int index;
  const Rise({super.key, required this.child, this.index = 0});
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return child;
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: Duration(milliseconds: 380 + 40 * math.min(index, 10)), curve: Curves.easeOutCubic,
      builder: (context, t, ch) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 14 * (1 - t)), child: ch)), child: child);
  }
}

/// Número que cuenta hacia arriba al aparecer.
class CountUp extends StatelessWidget {
  final double value;
  final int decimals;
  final TextStyle style;
  final String suffix;
  const CountUp(this.value, {super.key, this.decimals = 0, required this.style, this.suffix = ''});
  @override
  Widget build(BuildContext context) {
    String f(double v) => (decimals == 0 ? v.round().toString() : v.toStringAsFixed(decimals)).replaceAll('.', ',') + suffix;
    if (MediaQuery.of(context).disableAnimations) return Text(f(value), style: style);
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: value), duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic, builder: (context, v, _) => Text(f(v), style: style));
  }
}
