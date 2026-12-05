// Hoy: qué toca, cómo estás y cómo vas (como la referencia: tarjeta «Hoy» con título discontinuo, mosaicos,
// rejilla de 30 días, área de volumen, barras de repeticiones y peso con objetivo).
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
import 'progress_page.dart';
import 'shell.dart';

class TodayPage extends StatelessWidget {
  final ValueChanged<int> onTab;
  const TodayPage({super.key, required this.onTab});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final p = s.profile!; final pal = context.pal; final now = DateTime.now(); final hoy = todayKey();
    final done = s.done; final next = s.nextRoutine; final meso = s.meso; final ready = s.ready;
    // Datos para mosaicos y gráficas.
    final last30 = done.where((w) => daysBetween(w.day, hoy) < 30).length;
    final weekStart = mondayKey(hoy);
    final weekVol = done.where((w) => w.day.compareTo(weekStart) >= 0).fold(0.0, (a, w) => a + w.volume);
    final streak = weekStreak(done, splitById(p.split).everyOtherDay ? 3 : p.days.length);
    final bench = benchProjection(s.flat, p);
    final weeks = [for (var i = 7; i >= 0; i--) addDays(weekStart, -7 * i)];
    final volW = [for (final w in weeks) done.where((x) => mondayKey(x.day) == w).fold(0.0, (a, x) => a + x.volume)];
    final days7 = [for (var i = 0; i < 7; i++) addDays(weekStart, i)];
    final reps7 = [for (final d in days7) done.where((w) => w.day == d).fold(0, (a, w) => a + w.reps).toDouble()];
    final trained = {for (final w in done) w.day};
    final grid = [for (var i = 29; i >= 0; i--) DateTime(now.year, now.month, now.day).subtract(Duration(days: i))];
    final wt = weightTrend(s.body);
    return PageBody(children: [
      PageHeader(p.name.isEmpty ? 'Hola' : 'Hola, ${p.name}', sub: cap(dayLong(now))),
      const SizedBox(height: 10),
      _hero(context, s, next, meso, ready),
      const SizedBox(height: 12),
      GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.55, children: [
        StatTile(label: 'Entrenos 30 días', value: '$last30', sub: '${done.length} en total', icon: Icons.event_available_rounded),
        StatTile(label: 'Volumen semana', value: '${thousands(weekVol)} kg', sub: 'kg × reps', icon: Icons.stacked_bar_chart_rounded),
        StatTile(label: 'Racha', value: '$streak ${streak == 1 ? 'semana' : 'semanas'}', sub: 'cumpliendo tus días', icon: Icons.local_fire_department_rounded, accent: streak >= 4),
        StatTile(label: 'Press (barra)', value: bench.current == null ? '—' : '${bench.current!.round()} kg', sub: bench.goal == null ? null : 'objetivo ${bench.goal!.round()} kg${bench.eta != null && bench.current! < bench.goal! ? ' · ${dayShort(parseDay(bench.eta!))}' : ''}', icon: Icons.flag_rounded, onTap: () => onTab(2)),
      ]),
      if (s.todayCheckin == null) ...[const SizedBox(height: 12), const CheckinCard()],
      for (final ins in s.todayInsights.take(3)) Padding(padding: const EdgeInsets.only(top: 12), child: Glass(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(ins.warn ? Icons.error_outline_rounded : Icons.lightbulb_outline_rounded, color: ins.warn ? pal.accent : pal.text), const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(ins.title, style: T.b(context)), const SizedBox(height: 3), Text(ins.detail, style: T.muted(context))])),
      ]))),
      SectionTitle('Últimos 30 días', trailing: Text('$last30 entrenos', style: T.muted(context, 12.5))),
      Glass(child: ConsistencyGrid(days: grid, trained: trained, plannedWeekdays: p.days.toSet(), everyOther: splitById(p.split).everyOtherDay)),
      SectionTitle('Volumen semanal', trailing: Text('8 semanas', style: T.muted(context, 12.5))),
      Glass(padding: const EdgeInsets.fromLTRB(8, 18, 16, 10), child: AreaChart(values: volW, labels: [for (final w in weeks) dayShort(parseDay(w)).split(' ').first], fmt: (v) => v >= 1000 ? '${n1(v / 1000)}k' : '${v.round()}')),
      SectionTitle('Repeticiones esta semana', trailing: Text('${reps7.fold(0.0, (a, b) => a + b).round()} reps', style: T.muted(context, 12.5))),
      Glass(padding: const EdgeInsets.fromLTRB(8, 18, 16, 10), child: Bars(values: reps7, labels: const ['L', 'M', 'X', 'J', 'V', 'S', 'D'], highlight: now.weekday - 1, fmt: (v) => '${v.round()} reps')),
      SectionTitle('Peso corporal', trailing: TextButton.icon(onPressed: () => logWeight(context), icon: const Icon(Icons.add_rounded, size: 18), label: const Text('Anotar'))),
      Glass(padding: const EdgeInsets.fromLTRB(8, 18, 16, 10), child: wt.length < 2
        ? Padding(padding: const EdgeInsets.all(12), child: Text('Anota tu peso 2–3 veces por semana, en ayunas. Te mostraré la tendencia (no el ruido del día a día) y si vas al ritmo de tu objetivo.', style: T.muted(context)))
        : TrendChart(x: [for (final w in wt) parseDay(w.$1)], raw: [for (final w in wt) w.$2], trend: [for (final w in wt) w.$3], goal: p.goalWeightKg, fmt: (v) => n1(v), goalLabel: p.goalWeightKg == null ? null : 'Objetivo ${n1(p.goalWeightKg!)} kg')),
    ]);
  }

  Widget _hero(BuildContext context, AppState s, Routine? next, MesoWeek meso, Readiness ready) {
    final active = s.active; final trains = s.trainsToday;
    return Glass(hero: true, padding: const EdgeInsets.fromLTRB(18, 18, 18, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const DashedTitle('Hoy'), const Spacer(), Pill(meso.label, onHero: true)]),
      const SizedBox(height: 14),
      if (active != null) ...[
        Text('Entreno en curso', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
        Text(active.name, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
        const SizedBox(height: 4), Text('${active.doneSets.length} series hechas · ${dur(active.minutes)}', style: const TextStyle(color: Colors.white70)),
      ] else if (next != null) ...[
        Text(trains ? 'Toca' : 'Hoy descansas · el próximo entreno', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
        Text(next.name, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
        const SizedBox(height: 4), Text('${next.exercises.length} ejercicios · ${meso.deload ? (next.totalSets / 2).round() : next.totalSets} series · ~${next.minutes} min', style: const TextStyle(color: Colors.white70)),
      ] else const Text('Crea una rutina en Plan para empezar.', style: TextStyle(color: Colors.white)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        Pill(ready.label, icon: Icons.bolt_rounded, onHero: true),
        if (meso.deload) const Pill('Mitad de series · +2 RIR', onHero: true),
      ]),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: Btn(active != null ? 'Continuar entreno' : trains ? 'Empezar' : 'Entrenar igualmente', icon: Icons.play_arrow_rounded, light: true, onTap: () => openTraining(context))),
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
  static const rows = [('sleep', 'Sueño', ['Fatal', 'Mal', 'Normal', 'Bien', 'Genial']), ('energy', 'Energía', ['Agotado', 'Baja', 'Normal', 'Alta', 'A tope']), ('soreness', 'Agujetas', ['Muchas', 'Bastantes', 'Algunas', 'Pocas', 'Ninguna']), ('joints', 'Articulaciones', ['Dolor', 'Molestias', 'Normal', 'Bien', 'Perfectas'])];
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text('¿Cómo estás hoy?', style: T.b(context, 16))), Text('10 s', style: T.muted(context, 12))]),
      const SizedBox(height: 4), Text('Ajusto la carga del día con tu respuesta.', style: T.muted(context, 12.5)),
      for (final (k, label, words) in rows) Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [
        SizedBox(width: 104, child: Text(label, style: T.b(context, 13.5))),
        Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var i = 1; i <= 5; i++) Tooltip(message: words[i - 1], child: Press(onTap: () { HapticFeedback.selectionClick(); setState(() => v[k] = i); }, semantics: '$label: ${words[i - 1]}',
          child: AnimatedContainer(duration: const Duration(milliseconds: 150), width: 36, height: 36, decoration: BoxDecoration(shape: BoxShape.circle, color: v[k] == i ? p.ink : p.track), alignment: Alignment.center,
            child: Text('$i', style: TextStyle(fontWeight: FontWeight.w800, color: v[k] == i ? p.onInk : p.muted)))))])),
      ])),
      const SizedBox(height: 14),
      SizedBox(width: double.infinity, child: Btn('Guardar', small: true, onTap: () => AppScope.read(context).saveCheckin(Checkin(date: todayKey(), sleep: v['sleep']!, energy: v['energy']!, soreness: v['soreness']!, joints: v['joints']!)))),
    ]));
  }
}
