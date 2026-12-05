// Elegir la división del entrenamiento con sus pros, contras, para quién es y qué dice la evidencia.
// Se recomienda una según tu nivel y los días que puedes entrenar.
import 'package:material_ui/material_ui.dart';
import '../../data/models.dart';
import '../../science/splits.dart';
import '../../science/training.dart';
import '../theme.dart';
import '../widgets/glass.dart';

/// Recomendación: la que mejor encaja con tu nivel y tus días disponibles.
String recommendedSplit(Level l, int daysPerWeek) {
  if (daysPerWeek <= 2) return 'fb2';
  if (daysPerWeek == 3) return l == Level.novato ? 'fb3' : 'fbeod';
  if (daysPerWeek == 4) return l == Level.novato ? 'fb3' : 'ul4';
  if (daysPerWeek == 5) return 'ulppl5';
  return l == Level.avanzado ? 'ppl6' : 'ulppl5';
}

class SplitList extends StatelessWidget {
  final String selected; final ValueChanged<SplitTemplate> onSelect; final Level level; final int days;
  const SplitList({super.key, required this.selected, required this.onSelect, required this.level, required this.days});
  @override
  Widget build(BuildContext context) {
    final rec = recommendedSplit(level, days);
    return Column(children: [for (var i = 0; i < splits.length; i++) Padding(padding: const EdgeInsets.only(bottom: 12), child: Rise(index: i, child: SplitCard(t: splits[i], selected: splits[i].id == selected, recommended: splits[i].id == rec, level: level, onTap: () => onSelect(splits[i]))))]);
  }
}

class SplitCard extends StatefulWidget {
  final SplitTemplate t; final bool selected, recommended; final VoidCallback onTap; final Level level;
  const SplitCard({super.key, required this.t, required this.selected, required this.recommended, required this.onTap, required this.level});
  @override
  State<SplitCard> createState() => _SplitCardState();
}
class _SplitCardState extends State<SplitCard> {
  bool open = false;
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final t = widget.t; final rx = levelRx[widget.level]!;
    return Glass(onTap: widget.onTap, semantics: t.name, padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AnimatedContainer(duration: const Duration(milliseconds: 180), width: 24, height: 24, margin: const EdgeInsets.only(top: 2, right: 12), decoration: BoxDecoration(shape: BoxShape.circle, color: widget.selected ? p.ink : Colors.transparent, border: Border.all(color: widget.selected ? p.ink : p.muted, width: 2)), child: widget.selected ? Icon(Icons.check_rounded, size: 16, color: p.onInk) : null),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.name, style: T.b(context, 16.5)), const SizedBox(height: 3), Text(t.short, style: T.muted(context)),
        ])),
        if (widget.recommended) Container(margin: const EdgeInsets.only(left: 8), padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5), decoration: BoxDecoration(color: p.accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(99)), child: Text('Para ti', style: TextStyle(color: p.accent, fontWeight: FontWeight.w800, fontSize: 12))),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [Pill(t.daysLabel, icon: Icons.calendar_today_rounded), Pill(t.freq, icon: Icons.repeat_rounded), Pill(t.sessionMin, icon: Icons.timer_outlined)]),
      const SizedBox(height: 12),
      Text('Ideal para: ${t.bestFor}', style: T.body(context).copyWith(fontSize: 13.5)),
      AnimatedCrossFade(duration: const Duration(milliseconds: 220), crossFadeState: open ? CrossFadeState.showSecond : CrossFadeState.showFirst, firstChild: const SizedBox(width: double.infinity),
        secondChild: Padding(padding: const EdgeInsets.only(top: 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final x in t.pros) _li(context, Icons.add_circle_outline_rounded, x, p.text),
          const SizedBox(height: 4),
          for (final x in t.cons) _li(context, Icons.remove_circle_outline_rounded, x, p.accent),
          const SizedBox(height: 10),
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: p.track, borderRadius: BorderRadius.circular(14)), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(Icons.science_outlined, size: 18, color: p.muted), const SizedBox(width: 8), Expanded(child: Text(t.evidence, style: T.muted(context, 12.5)))])),
          const SizedBox(height: 10),
          Text('Días: ${t.days.map((d) => d.name).join(' · ')}', style: T.muted(context, 12.5)),
          const SizedBox(height: 6),
          Text('Con tu nivel (${widget.level.label.toLowerCase()}): ${rx.why}', style: T.muted(context, 12.5)),
        ]))),
      Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => setState(() => open = !open), icon: Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded), label: Text(open ? 'Menos' : 'Pros, contras y evidencia'))),
    ]));
  }
  Widget _li(BuildContext c, IconData i, String t, Color col) => Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(i, size: 17, color: col), const SizedBox(width: 8), Expanded(child: Text(t, style: T.body(c).copyWith(fontSize: 13.5)))]));
}

/// Página para cambiar la división más adelante (regenera las rutinas).
class SplitPickerPage extends StatefulWidget {
  final String current; final Level level; final int days;
  const SplitPickerPage({super.key, required this.current, required this.level, required this.days});
  @override
  State<SplitPickerPage> createState() => _SplitPickerPageState();
}
class _SplitPickerPageState extends State<SplitPickerPage> {
  late String sel = widget.current;
  @override
  Widget build(BuildContext context) => Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(8, 4, 16, 0), child: Row(children: [IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Volver'), Expanded(child: Text('División del entrenamiento', style: T.h2(context)))])),
    Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
      Text('Con el mismo volumen semanal, la división cambia poco el resultado (Schoenfeld 2019). Elige la que puedas cumplir y disfrutes.', style: T.muted(context, 13.5)),
      const SizedBox(height: 14),
      SplitList(selected: sel, level: widget.level, days: widget.days, onSelect: (t) => setState(() => sel = t.id)),
    ])),
    Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: SizedBox(width: double.infinity, child: Btn(sel == widget.current ? 'Mantener' : 'Usar esta división', icon: Icons.check_rounded, onTap: () => Navigator.pop(context, sel == widget.current ? null : splitById(sel))))),
  ]))));
}

String splitSummary(SplitTemplate t, Profile p) => '${t.name} · ${t.everyOtherDay ? 'días alternos' : '${p.days.length} días'} · ${sessionsPerWeek(p).toStringAsFixed(sessionsPerWeek(p) % 1 == 0 ? 0 : 1).replaceAll('.', ',')} sesiones/semana';
