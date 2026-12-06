// Hoy: punto medio entre la versión anterior y la referencia. Saludo, tarjeta «Hoy» con el título discontinuo y
// los ejercicios del día (series × reps · peso), diario rápido, recomendaciones, constancia, carga de la semana
// y progreso (press y peso), con gráficas limpias de borde a borde.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/models.dart';
import '../../science/splits.dart';
import '../../science/training.dart';
import '../../state/app_state.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/glass.dart';
import '../../science/progress.dart';
import '../widgets/body_map.dart';
import '../widgets/tracking.dart';
import 'progress_page.dart';
import 'shell.dart';

String greeting() { final h = DateTime.now().hour; return h < 6 ? 'Buenas noches' : h < 13 ? 'Buenos días' : h < 21 ? 'Buenas tardes' : 'Buenas noches'; }

class TodayPage extends StatelessWidget {
  final ValueChanged<int> onTab;
  const TodayPage({super.key, required this.onTab});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final p = s.profile!; final pal = context.pal; final now = DateTime.now(); final hoy = todayKey();
    final done = s.done; final weekStart = mondayKey(hoy);
    final last30 = done.where((w) => daysBetween(w.day, hoy) < 30).length;
    final streak = weekStreak(done, splitById(p.split).everyOtherDay ? 3 : p.days.length);
    final bench = benchProjection(s.flat, p);
    final weeks = [for (var i = 7; i >= 0; i--) addDays(weekStart, -7 * i)];
    final volW = [for (final w in weeks) done.where((x) => mondayKey(x.day) == w).fold(0.0, (a, x) => a + x.volume)];
    final reps7 = [for (var i = 0; i < 7; i++) done.where((w) => w.day == addDays(weekStart, i)).fold(0, (a, w) => a + w.reps).toDouble()];
    final repsPrev = done.where((w) => mondayKey(w.day) == addDays(weekStart, -7) && daysBetween(addDays(weekStart, -7), w.day) <= now.weekday - 1).fold(0, (a, w) => a + w.reps);
    final repsNow = reps7.fold(0.0, (a, b) => a + b);
    final trained = {for (final w in done) w.day};
    final grid = [for (var i = 29; i >= 0; i--) DateTime(now.year, now.month, now.day).subtract(Duration(days: i))];
    final wt = weightTrend(s.body);
    final ins = s.todayInsights;
    final hidden = s.todayHidden; final heat = muscleHeat(s.flat, p.level); final rec = recovering(s.flat);
    final sections = <String, List<Widget>>{
      'racha': [const SizedBox(height: 12), const StreakCard()],
      'diario': [
      if (s.todayCheckin == null) ...[const SizedBox(height: 12), const CheckinCard()],
      ],
      'para_ti': [
      if (ins.isNotEmpty) ...[
        const SectionTitle('Para ti'),
        Glass(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: Column(children: [for (var i = 0; i < ins.length && i < 3; i++) ...[
          if (i > 0) Divider(height: 1, color: pal.track),
          Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 34, height: 34, decoration: BoxDecoration(color: ins[i].warn ? pal.accent.withValues(alpha: 0.15) : pal.track, borderRadius: BorderRadius.circular(11)), child: Icon(ins[i].warn ? Icons.error_outline_rounded : Icons.lightbulb_outline_rounded, size: 18, color: ins[i].warn ? pal.accent : pal.text)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(ins[i].title, style: T.b(context, 14.5)), const SizedBox(height: 2), Text(ins[i].detail, style: T.muted(context, 12.5))])),
          ])),
        ]])),
      ],
      ],
      'mapa': [
        const SectionTitle('Músculos esta semana'),
        Glass(onTap: () => onTab(1), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          BodyMap(heat: heat, height: 200),
          const SizedBox(height: 8),
          Text(rec.isEmpty ? 'Más intenso = más series respecto a tu objetivo semanal. En rojo, por encima del máximo.' : 'Recuperando (entrenados en 48 h): ${rec.join(', ').toLowerCase()}.', style: T.muted(context, 12)),
        ])),
      ],
      'constancia': [
      const SectionTitle('Constancia'),
      Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardHead(Icons.calendar_month_rounded, 'Últimos 30 días', trailing: Text(streak > 0 ? 'racha $streak ${streak == 1 ? 'semana' : 'semanas'}' : '', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: streak >= 4 ? pal.accent : pal.muted))),
        const SizedBox(height: 8),
        ValueUnit('$last30', last30 == 1 ? 'entreno' : 'entrenos', size: 30),
        const SizedBox(height: 12),
        ConsistencyGrid(days: grid, trained: trained, plannedWeekdays: p.days.toSet(), everyOther: splitById(p.split).everyOtherDay),
      ])),
      ],
      'volumen': [
      const SectionTitle('Carga y recuperación'),
      Glass(padding: EdgeInsets.zero, onTap: () => onTab(1), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 6), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const CardHead(Icons.stacked_line_chart_rounded, 'Volumen', sub: 'Tendencia 8 semanas · kg × reps'),
          const SizedBox(height: 8),
          ValueUnit(volW.last >= 10000 ? '${n1(volW.last / 1000)}k' : thousands(volW.last), 'kg esta semana', size: 30),
        ])),
        MiniArea(values: volW, height: 92),
      ])),
      ],
      'semana': [const SizedBox(height: 12),
      Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CardHead(Icons.bar_chart_rounded, 'Esta semana', sub: 'Repeticiones por día', trailing: repsPrev > 0 ? Text('${repsNow >= repsPrev ? '+' : '−'}${((repsNow - repsPrev).abs() / repsPrev * 100).round()} %', style: T.b(context, 13)) : null),
        const SizedBox(height: 8),
        ValueUnit(thousands(repsNow), 'reps', size: 30),
        const SizedBox(height: 10),
        DayBars(values: reps7, labels: const ['L', 'M', 'X', 'J', 'V', 'S', 'D'], highlight: now.weekday - 1),
      ])),
      ],
      'progreso': [
      const SectionTitle('Progreso'),
      IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Glass(onTap: () => onTab(1), padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('PRESS BANCA', style: T.label(context)), const SizedBox(height: 10),
          Row(children: [
            Donut(bench.current == null ? 0 : bench.current! / (bench.goal ?? 100), size: 58),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: ValueUnit(bench.current == null ? '—' : n1(bench.current!), 'kg', size: 24)),
              Text('de ${(bench.goal ?? 100).round()} con barra', style: T.muted(context, 11.5)),
            ])),
          ]),
          const Spacer(), const SizedBox(height: 8),
          Text(bench.ratePerWeek == null ? 'Registra tu press' : '${bench.ratePerWeek! >= 0 ? '+' : '−'}${n1(bench.ratePerWeek!.abs(), 2)} kg/sem', style: T.b(context, 13)),
        ]))),
        const SizedBox(width: 12),
        Expanded(child: Glass(onTap: () => logWeight(context), padding: EdgeInsets.zero, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(14, 14, 14, 0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('PESO', style: T.label(context)), const SizedBox(height: 8),
            ValueUnit(wt.isEmpty ? '—' : n1(wt.last.$3), 'kg', size: 24),
          ])),
          const Spacer(),
          if (wt.length >= 2) MiniArea(values: [for (final w in wt.length > 20 ? wt.sublist(wt.length - 20) : wt) w.$3], goal: p.goalWeightKg, height: 46) else Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 0), child: Text('Toca para anotar', style: T.muted(context, 12))),
          Padding(padding: const EdgeInsets.fromLTRB(14, 6, 14, 12), child: Text(p.goalWeightKg == null || wt.isEmpty ? 'Sin objetivo' : (p.goalWeightKg! - wt.last.$3).abs() < 0.3 ? 'En tu objetivo' : '${n1((p.goalWeightKg! - wt.last.$3).abs())} kg por ${p.goalWeightKg! > wt.last.$3 ? 'ganar' : 'perder'}', style: T.muted(context, 12))),
        ]))),
      ])),
      ],
    };
    return PageBody(children: [
      PageHeader(greeting(), sub: cap(dayLong(now)), trailing: Press(onTap: () { p.theme = pal.dark ? 'light' : 'dark'; s.saveProfile(p); }, semantics: 'Cambiar tema',
        child: Container(width: 46, height: 46, decoration: BoxDecoration(color: pal.track, borderRadius: BorderRadius.circular(15), border: Border.all(color: pal.edge)), child: Icon(pal.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 21)))),
      const SizedBox(height: 8),
      _hero(context, s),
      for (final id in s.todayOrder) if (!hidden.contains(id)) ...?sections[id],
      const SizedBox(height: 18),
      Center(child: TextButton.icon(onPressed: () => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => TodayWidgetsSheet(order: s.todayOrder, hidden: hidden, onSave: s.setTodayWidgets)), icon: const Icon(Icons.tune_rounded, size: 18), label: const Text('Personalizar Hoy'))),
    ]);
  }

  Widget _hero(BuildContext context, AppState s) {
    final active = s.active; final trains = s.trainsToday; final meso = s.meso; final ready = s.ready; final next = s.nextRoutine;
    final title = active?.name ?? next?.name ?? 'Sin rutina';
    final label = active != null ? 'EN CURSO' : trains ? 'HOY' : 'PRÓXIMO ENTRENO';
    final rows = <(String, String, bool)>[];
    if (active != null) {
      for (final ex in active.exercises) { final l = active.sets.where((x) => x.exercise == ex && !x.warmup); rows.add((ex, '${l.where((x) => x.done).length}/${l.length} series', false)); }
    } else if (next != null) {
      for (final re in next.exercises) {
        final rx = s.prescriptionFor(re); final up = rx.kg != null && rx.last != null && rx.kg! > rx.last!.kg;
        rows.add((re.exercise, '${rx.sets} × ${rx.target}${rx.kg != null ? ' · ${kgs(rx.kg!)} kg' : ''}', up));
      }
    }
    final minutes = next == null ? 0 : (meso.deload ? next.minutes * 0.6 : next.minutes).round();
    return Glass(hero: true, padding: EdgeInsets.zero, child: Stack(children: [
      Positioned(right: -90, top: -110, child: IgnorePointer(child: Container(width: 280, height: 280, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 30))))),
      Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: T.label(context).copyWith(color: Colors.white60)),
        const SizedBox(height: 10),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: DashedTitle(title)),
        const SizedBox(height: 10),
        Text(active != null ? '${dur(active.minutes)} · ${active.doneSets.length} series hechas' : [for (final r in s.routines) r.name].join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 14)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (active == null && next != null) Pill('~$minutes min', icon: Icons.schedule_rounded, onHero: true),
          if (active == null && next != null) Pill('${next.exercises.length} ejercicios', icon: Icons.format_list_bulleted_rounded, onHero: true),
          if (meso.deload) const Pill('Descarga', icon: Icons.spa_outlined, accent: true) else Pill(meso.label, onHero: true),
          if (ready.mult != 1 || s.todayCheckin != null) Pill(ready.mult < 1 ? ready.label : ready.mult > 1 ? ready.label : 'Disposición normal', icon: Icons.bolt_rounded, onHero: ready.mult >= 1, accent: ready.mult < 1),
        ]),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4), decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(18)),
            child: Column(children: [for (var i = 0; i < rows.length; i++) Container(
              padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: Color(0x14FFFFFF)))),
              child: Row(children: [
                Expanded(child: Text(rows[i].$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 14.5))),
                const SizedBox(width: 10),
                Text(rows[i].$2, style: TextStyle(color: rows[i].$3 ? const Color(0xFFFFB0A8) : Colors.white, fontWeight: FontWeight.w800, fontSize: 14.5, fontFeatures: const [FontFeature.tabularFigures()])),
              ]))])),
          if (rows.any((r) => r.$3)) Padding(padding: const EdgeInsets.only(top: 8), child: Text('En rojo, las cargas que suben respecto a la última vez.', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 11.5))),
        ],
        const SizedBox(height: 16),
        Press(onTap: () => openTraining(context), semantics: active != null ? 'Continuar entreno' : 'Empezar entreno', child: Container(height: 56, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(19)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(width: 28, height: 28, decoration: BoxDecoration(color: const Color(0xFF0B0B0C), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 20)),
            const SizedBox(width: 12),
            Text(active != null ? 'Continuar entreno' : trains ? 'Empezar entreno' : 'Entrenar igualmente', style: const TextStyle(color: Color(0xFF0B0B0C), fontWeight: FontWeight.w800, fontSize: 16.5)),
          ]))),
      ])),
    ]));
  }
}

/// Diario de 10 segundos: sueño, energía, agujetas y articulaciones. Ajusta las cargas del día (±3–5 %).
class CheckinCard extends StatefulWidget {
  const CheckinCard({super.key});
  @override
  State<CheckinCard> createState() => _CheckinCardState();
}
class _CheckinCardState extends State<CheckinCard> {
  final v = {'sleep': 3, 'energy': 3, 'soreness': 3, 'joints': 3};
  bool open = false;
  static const rows = [('sleep', 'Sueño', ['Fatal', 'Mal', 'Normal', 'Bien', 'Genial']), ('energy', 'Energía', ['Agotado', 'Baja', 'Normal', 'Alta', 'A tope']), ('soreness', 'Agujetas', ['Muchas', 'Bastantes', 'Algunas', 'Pocas', 'Ninguna']), ('joints', 'Articulaciones', ['Dolor', 'Molestias', 'Normal', 'Bien', 'Perfectas'])];
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Glass(onTap: open ? null : () => setState(() => open = true), child: AnimatedSize(duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic, alignment: Alignment.topCenter, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 34, height: 34, decoration: BoxDecoration(color: p.track, borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.bedtime_outlined, size: 18)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('¿Cómo estás hoy?', style: T.b(context, 15)), Text('10 segundos · ajusto la carga del día', style: T.muted(context, 12.5))])),
        Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: p.dim),
      ]),
      if (open) ...[
        for (final (k, label, words) in rows) Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [
          SizedBox(width: 100, child: Text(label, style: T.b(context, 13.5))),
          Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var i = 1; i <= 5; i++) Tooltip(message: words[i - 1], child: Press(onTap: () { HapticFeedback.selectionClick(); setState(() => v[k] = i); }, semantics: '$label: ${words[i - 1]}',
            child: AnimatedContainer(duration: const Duration(milliseconds: 150), width: 34, height: 34, decoration: BoxDecoration(shape: BoxShape.circle, color: v[k] == i ? p.ink : p.track), alignment: Alignment.center,
              child: Text('$i', style: TextStyle(fontWeight: FontWeight.w800, color: v[k] == i ? p.onInk : p.muted)))))])),
        ])),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: Btn('Guardar', small: true, onTap: () => AppScope.read(context).saveCheckin(Checkin(date: todayKey(), sleep: v['sleep']!, energy: v['energy']!, soreness: v['soreness']!, joints: v['joints']!)))),
      ],
    ])));
  }
}
