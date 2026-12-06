// Componentes de cristal: fondo con luces, tarjeta de cristal, pastillas, respuesta al pulsar y título discontinuo.
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../theme.dart';

/// Fondo liso con un degradado vertical casi imperceptible (sin luces ni desenfoques).
class GlassBackground extends StatelessWidget {
  final Widget child;
  const GlassBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(p.bg, p.dark ? Colors.white : Colors.black, p.dark ? 0.025 : 0.01)!, p.bg], stops: const [0, 0.45])), child: child);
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

/// Tarjeta: superficie opaca con línea fina. `hero` = tarjeta principal con un degradado gris muy suave.
class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final bool hero;
  final String? semantics;
  final bool blur; // se conserva por compatibilidad; ya no hay desenfoque
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 18, this.onTap, this.hero = false, this.semantics, this.blur = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final body = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: hero ? null : p.surface,
        gradient: hero ? LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.glassHi, p.glassLo]) : null,
        border: Border.all(color: hero ? (p.dark ? const Color(0xFF2C2C30) : const Color(0xFF2A2A2D)) : p.edge),
      ),
      clipBehavior: Clip.antiAlias,
      child: DefaultTextStyle.merge(style: TextStyle(color: hero ? const Color(0xFFF2F2F3) : p.text), child: child),
    );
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
    final bg = selected ? p.ink : accent ? p.track : onHero ? Colors.white.withValues(alpha: 0.08) : Colors.transparent;
    final fg = selected ? p.onInk : onHero ? const Color(0xFFE6E6E8) : p.text;
    final border = selected ? p.ink : onHero ? Colors.white.withValues(alpha: 0.12) : p.edge;
    final w = AnimatedContainer(duration: const Duration(milliseconds: 160), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), constraints: const BoxConstraints(minHeight: 34),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999), border: Border.all(color: border)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Icon(icon, size: 15, color: fg), const SizedBox(width: 6)], Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 13))]));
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
    final bg = danger ? Colors.transparent : light ? Colors.white : secondary ? p.track : p.ink;
    final fg = danger ? p.text : light ? const Color(0xFF0B0B0C) : secondary ? p.text : p.onInk;
    return Opacity(opacity: onTap == null ? 0.4 : 1, child: Press(onTap: onTap, semantics: text, child: Container(
      height: small ? 42 : 52, padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(small ? 12 : 14), border: danger ? Border.all(color: p.edge) : null),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Icon(icon, color: fg, size: small ? 17 : 19), const SizedBox(width: 8)], Flexible(child: Text(text, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: small ? 14 : 15.5)))]),
    )));
  }
}

/// Título con borde discontinuo (como la tarjeta «Hoy» de la referencia).
class DashedTitle extends StatelessWidget {
  final String text;
  final Color color;
  const DashedTitle(this.text, {super.key, this.color = Colors.white});
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _DashPainter(color.withValues(alpha: 0.4)), child: Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: Text(text, style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -1.2, color: color, height: 1.1))));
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
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(2, 26, 2, 10), child: Row(children: [Expanded(child: Semantics(header: true, child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: context.pal.text)))), ?trailing]));
}

/// Entrada escalonada (aparece subiendo) para listas y paneles.
class Rise extends StatelessWidget {
  final Widget child;
  final int index;
  const Rise({super.key, required this.child, this.index = 0});
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return child;
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: Duration(milliseconds: 260 + 25 * math.min(index, 8)), curve: Curves.easeOutCubic,
      builder: (context, t, ch) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 8 * (1 - t)), child: ch)), child: child);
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
