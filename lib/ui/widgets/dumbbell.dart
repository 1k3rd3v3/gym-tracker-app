// Mancuernas interactivas: en lugar de escribir números, eliges la mancuerna arrastrando o tocando el «rack».
// · DumbbellDial: una mancuerna grande cuyos discos crecen con el peso. Arrastra a los lados o usa − y +.
// · Rack: todas tus mancuernas en fila (de la más ligera a la más pesada); toca una para elegirla.
// · IncrementPicker: el salto entre mancuernas, enseñado como una escalera de mancuernas.
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../app_scope.dart';
import '../theme.dart';
import 'glass.dart';

/// Dibujo de una mancuerna (vista lateral): mango, collarines y discos que crecen con el peso.
class DumbbellPainter extends CustomPainter {
  final double kg, maxKg; final Color ink, edge; final bool selected;
  DumbbellPainter(this.kg, this.maxKg, this.ink, this.edge, {this.selected = false});
  @override
  void paint(Canvas canvas, Size s) {
    final f = (kg / math.max(1, maxKg)).clamp(0.0, 1.0);
    final cy = s.height / 2, w = s.width;
    final handleH = s.height * 0.14;
    final plates = 1 + (f * 3.2).floor(); // 1–4 discos por lado
    final plateW = w * 0.075, gap = w * 0.012;
    final metal = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(ink, Colors.white, 0.35)!, ink, Color.lerp(ink, Colors.black, 0.45)!]);
    // Mango con moleteado.
    final hr = Rect.fromCenter(center: Offset(w / 2, cy), width: w * 0.5, height: handleH);
    canvas.drawRRect(RRect.fromRectAndRadius(hr, Radius.circular(handleH / 2)), Paint()..shader = metal.createShader(hr));
    final knurl = Paint()..color = edge.withValues(alpha: 0.35)..strokeWidth = 1;
    for (var x = hr.left + w * 0.06; x < hr.right - w * 0.06; x += 4) { canvas.drawLine(Offset(x, hr.top + 2), Offset(x + 2, hr.bottom - 2), knurl); }
    for (final side in [-1, 1]) {
      var x = w / 2 + side * w * 0.25;
      // Collarín.
      final cr = Rect.fromCenter(center: Offset(x + side * w * 0.015, cy), width: w * 0.03, height: handleH * 1.9);
      canvas.drawRRect(RRect.fromRectAndRadius(cr, const Radius.circular(3)), Paint()..shader = metal.createShader(cr));
      x += side * w * 0.03;
      for (var i = 0; i < plates; i++) {
        final h = s.height * (0.5 + 0.48 * math.min(1, f * 1.15 + 0.1) - i * 0.09);
        final r = Rect.fromLTWH(side > 0 ? x : x - plateW, cy - h / 2, plateW, h);
        canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(plateW * 0.35)), Paint()..shader = metal.createShader(r));
        canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(plateW * 0.35)), Paint()..color = edge.withValues(alpha: 0.5)..style = PaintingStyle.stroke..strokeWidth = 1);
        x += side * (plateW + gap);
      }
    }
  }
  @override
  bool shouldRepaint(covariant DumbbellPainter o) => o.kg != kg || o.maxKg != maxKg || o.ink != ink || o.selected != selected;
}

class DumbbellView extends StatelessWidget {
  final double kg, maxKg; final double width, height;
  const DumbbellView(this.kg, {super.key, this.maxKg = 50, this.width = 240, this.height = 110});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return TweenAnimationBuilder<double>(tween: Tween(end: kg), duration: const Duration(milliseconds: 260), curve: Curves.easeOutBack,
      builder: (c, v, _) => CustomPaint(size: Size(width, height), painter: DumbbellPainter(v, maxKg, p.ink, p.edge)));
  }
}

/// Selector de peso con una mancuerna grande. Arrastra horizontalmente (cada ~16 px es un escalón) o usa − / +.
class DumbbellDial extends StatefulWidget {
  final List<double> values; final double value; final ValueChanged<double> onChanged; final String? caption; final double maxKg;
  const DumbbellDial({super.key, required this.values, required this.value, required this.onChanged, this.caption, this.maxKg = 50});
  @override
  State<DumbbellDial> createState() => _DumbbellDialState();
}

class _DumbbellDialState extends State<DumbbellDial> {
  double _acc = 0;
  int get _i { final l = widget.values; var best = 0; for (var i = 0; i < l.length; i++) { if ((l[i] - widget.value).abs() < (l[best] - widget.value).abs()) best = i; } return best; }
  void _step(int d) {
    final j = (_i + d).clamp(0, widget.values.length - 1);
    if (widget.values[j] != widget.value) { HapticFeedback.selectionClick(); widget.onChanged(widget.values[j]); }
  }
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget btn(IconData i, int d, String l) => Press(onTap: () => _step(d), semantics: l, child: Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, color: p.track), child: Icon(i, color: p.text)));
    return Semantics(slider: true, value: '${kgs(widget.value)} kg', increasedValue: 'más peso', decreasedValue: 'menos peso', onIncrease: () => _step(1), onDecrease: () => _step(-1),
      child: GestureDetector(
        onHorizontalDragUpdate: (d) { _acc += d.delta.dx; while (_acc.abs() >= 16) { _step(_acc.sign.toInt()); _acc -= 16 * _acc.sign; } },
        onHorizontalDragEnd: (_) => _acc = 0,
        child: Column(children: [
          Row(children: [
            btn(Icons.remove_rounded, -1, 'Menos peso'),
            Expanded(child: Column(children: [
              AnimatedSwitcher(duration: const Duration(milliseconds: 180), transitionBuilder: (c, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: 0.85, end: 1.0).animate(a), child: c)),
                child: Row(key: ValueKey(widget.value), mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  Text(kgs(widget.value), style: T.big(context, 54)), const SizedBox(width: 4), Text('kg', style: T.b(context, 18).copyWith(color: p.muted)),
                ])),
              LayoutBuilder(builder: (c, cs) => DumbbellView(widget.value, maxKg: widget.maxKg, width: math.min(cs.maxWidth, 260), height: 96)),
            ])),
            btn(Icons.add_rounded, 1, 'Más peso'),
          ]),
          if (widget.caption != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(widget.caption!, textAlign: TextAlign.center, style: T.muted(context, 12.5))),
          const SizedBox(height: 12),
          Rack(values: widget.values, selected: widget.value, onTap: (v) { HapticFeedback.selectionClick(); widget.onChanged(v); }, maxKg: widget.maxKg),
        ]),
      ));
  }
}

/// Fila de mancuernas (como un rack): la altura crece con el peso; la elegida, resaltada.
class Rack extends StatefulWidget {
  final List<double> values; final double selected; final ValueChanged<double>? onTap; final double maxKg; final double? from;
  const Rack({super.key, required this.values, required this.selected, this.onTap, this.maxKg = 50, this.from});
  @override
  State<Rack> createState() => _RackState();
}
class _RackState extends State<Rack> {
  final _sc = ScrollController();
  static const _w = 34.0;
  @override
  void didUpdateWidget(covariant Rack old) { super.didUpdateWidget(old); if (old.selected != widget.selected) WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo()); }
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(jump: true)); }
  void _scrollTo({bool jump = false}) {
    if (!_sc.hasClients) return; final i = widget.values.indexOf(widget.selected); if (i < 0) return;
    final target = (i * _w - _sc.position.viewportDimension / 2 + _w / 2).clamp(0.0, _sc.position.maxScrollExtent);
    jump ? _sc.jumpTo(target) : _sc.animateTo(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }
  @override
  void dispose() { _sc.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SizedBox(height: 74, child: ListView.builder(controller: _sc, scrollDirection: Axis.horizontal, itemCount: widget.values.length, itemExtent: _w, itemBuilder: (c, i) {
      final v = widget.values[i]; final sel = v == widget.selected; final inRange = widget.from == null || v >= widget.from!;
      final h = 14 + 34 * (v / math.max(1, widget.maxKg)).clamp(0.0, 1.0);
      return Press(onTap: widget.onTap == null ? null : () => widget.onTap!(v), semantics: '${kgs(v)} kg', child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        AnimatedContainer(duration: const Duration(milliseconds: 180), width: sel ? 14 : 10, height: h, decoration: BoxDecoration(color: sel ? p.ink : inRange ? p.muted.withValues(alpha: 0.45) : p.track, borderRadius: BorderRadius.circular(4))),
        Container(width: 3, height: 6, color: sel ? p.ink : p.track),
        const SizedBox(height: 4),
        Text(kgs(v), style: TextStyle(fontSize: 10.5, fontWeight: sel ? FontWeight.w800 : FontWeight.w600, color: sel ? p.text : p.dim)),
      ]));
    }));
  }
}

/// Salto entre mancuernas: cada opción muestra la escalera de pesos que genera.
class IncrementPicker extends StatelessWidget {
  final double value; final ValueChanged<double> onChanged; final double start;
  const IncrementPicker({super.key, required this.value, required this.onChanged, this.start = 10});
  static const options = [1.0, 1.25, 2.0, 2.5, 5.0];
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Wrap(spacing: 10, runSpacing: 10, children: [for (final inc in options) () {
      final sel = inc == value; final steps = [for (var i = 0; i < 4; i++) start + inc * i];
      return Press(onTap: () { HapticFeedback.selectionClick(); onChanged(inc); }, semantics: 'Salto de ${kgs(inc)} kilos', child: AnimatedContainer(
        duration: const Duration(milliseconds: 180), width: 104, padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
        decoration: BoxDecoration(color: sel ? p.ink : p.track, borderRadius: BorderRadius.circular(18), border: Border.all(color: sel ? p.ink : p.edge)),
        child: Column(children: [
          SizedBox(height: 34, child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            for (var i = 0; i < 4; i++) Container(width: 9, height: 12 + i * 6.0 * (inc / 2.5).clamp(0.4, 2), decoration: BoxDecoration(color: (sel ? p.onInk : p.text).withValues(alpha: 0.45 + i * 0.15), borderRadius: BorderRadius.circular(3))),
          ])),
          const SizedBox(height: 6),
          Text('+${kgs(inc)} kg', style: TextStyle(fontWeight: FontWeight.w800, color: sel ? p.onInk : p.text)),
          Text(steps.map(kgs).join(' · '), maxLines: 1, overflow: TextOverflow.fade, softWrap: false, style: TextStyle(fontSize: 10.5, color: (sel ? p.onInk : p.muted).withValues(alpha: 0.85))),
        ]),
      ));
    }()]);
  }
}

/// Repeticiones como fichas (1–20): toca o arrastra.
class RepsPicker extends StatelessWidget {
  final int value; final ValueChanged<int> onChanged; final int max;
  const RepsPicker({super.key, required this.value, required this.onChanged, this.max = 20});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return LayoutBuilder(builder: (c, cs) {
      final w = cs.maxWidth / max;
      void at(double x) { final v = (x / w).floor().clamp(0, max - 1) + 1; if (v != value) { HapticFeedback.selectionClick(); onChanged(v); } }
      return Semantics(slider: true, value: '$value repeticiones', onIncrease: () => onChanged((value + 1).clamp(1, max)), onDecrease: () => onChanged((value - 1).clamp(1, max)),
        child: GestureDetector(onTapDown: (d) => at(d.localPosition.dx), onHorizontalDragUpdate: (d) => at(d.localPosition.dx),
          child: SizedBox(height: 58, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 1; i <= max; i++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 1.5), child: AnimatedContainer(duration: const Duration(milliseconds: 120), height: 14 + 40 * (i / max),
              decoration: BoxDecoration(color: i <= value ? p.ink : p.track, borderRadius: BorderRadius.circular(4))))),
          ]))));
    });
  }
}

/// Tarjeta para editar las mancuernas disponibles: salto, la más ligera y la más pesada.
class DumbbellSetup extends StatelessWidget {
  final double inc, min, max; final void Function(double inc, double min, double max) onChanged;
  const DumbbellSetup({super.key, required this.inc, required this.min, required this.max, required this.onChanged});
  List<double> _list(double from, double to) { final out = <double>[]; for (var k = from; k <= to + 1e-9; k += inc) { out.add((k * 100).round() / 100); } return out; }
  @override
  Widget build(BuildContext context) {
    final all = _list(inc, 80);
    double snap(double v) => all.reduce((a, b) => (a - v).abs() <= (b - v).abs() ? a : b);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Salto entre mancuernas', style: T.b(context)), const SizedBox(height: 4),
      Text('¿Cuánto sube cada par de tu rack o tus discos?', style: T.muted(context)), const SizedBox(height: 12),
      IncrementPicker(value: inc, onChanged: (v) { final mn = (v * (min / v).round()).clamp(v, 80.0); onChanged(v, mn.toDouble(), math.max(mn.toDouble(), (v * (max / v).round()).toDouble())); }),
      const SizedBox(height: 22),
      Text('Tu mancuerna más pesada', style: T.b(context)), const SizedBox(height: 8),
      DumbbellDial(values: all.where((v) => v >= min).toList(), value: snap(math.max(max, min)), maxKg: 60, caption: 'Arrastra la mancuerna o toca el rack', onChanged: (v) => onChanged(inc, min, v)),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('La más ligera', style: T.b(context)), Text('${kgs(min)} kg', style: T.muted(context))])),
        Pill('−', onTap: () => onChanged(inc, math.max(inc, snap(min - inc)), max)), const SizedBox(width: 8), Pill('+', onTap: () => onChanged(inc, math.min(max, snap(min + inc)), max)),
      ]),
      const SizedBox(height: 8),
      Glass(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10), child: Rack(values: _list(min, max), selected: max, maxKg: 60)),
      const SizedBox(height: 6),
      Text('${_list(min, max).length} pesos disponibles: las cargas se redondean siempre a una mancuerna que tienes.', style: T.muted(context, 12)),
    ]);
  }
}
