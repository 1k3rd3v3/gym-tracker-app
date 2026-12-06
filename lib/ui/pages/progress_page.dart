// Progreso: resumen (radar muscular, volumen y carga interna), fuerza por ejercicio (1RM estimado, meseta y
// objetivo de press), cuerpo (peso con tendencia y objetivo) e historial (lista, detalle, editar y borrar).
import 'package:material_ui/material_ui.dart';
import '../../data/library.dart';
import '../../data/models.dart';
import '../../science/training.dart';
import '../../state/app_state.dart';
import '../../science/progress.dart';
import '../widgets/body_map.dart';
import '../widgets/tracking.dart';
import 'library_page.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/glass.dart';
import 'shell.dart';
import 'workout_page.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});
  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  int tab = 0; String? ex;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    const tabs = ['Resumen', 'Fuerza', 'Cuerpo', 'Historial'];
    return PageBody(children: [
      const PageHeader('Análisis'),
      const SizedBox(height: 8),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (var i = 0; i < tabs.length; i++) Padding(padding: const EdgeInsets.only(right: 8), child: Pill(tabs[i], selected: tab == i, onTap: () => setState(() => tab = i)))])),
      const SizedBox(height: 4),
      AnimatedSwitcher(duration: const Duration(milliseconds: 220), child: KeyedSubtree(key: ValueKey(tab), child: switch (tab) { 0 => _summary(context, s), 1 => _strength(context, s), 2 => _body(context, s), _ => const HistoryList() })),
    ]);
  }

  Widget _summary(BuildContext context, AppState s) {
    final p = s.profile!; final flat = s.flat; final hoy = todayKey();
    final rad = radar(flat, p.level); final planned = plannedSets(s.routines, sessionsPerWeek(p)); final (_, target, _) = volumeRange(p.level);
    final weeks = loadWeeks(s.workouts, n: 8);
    final m4 = muscleSets(flat, addDays(hoy, -27), hoy);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle('Mapa muscular', trailing: Text('últimos 7 días', style: T.muted(context, 12))),
      Glass(child: Column(children: [
        BodyMap(heat: muscleHeat(flat, p.level), height: 230, onTap: (m) => Navigator.push(context, MaterialPageRoute(builder: (_) => ExerciseLibraryPage(initialGroup: m)))),
        const SizedBox(height: 6),
        Text('Toca un músculo para ver sus mejores ejercicios.', style: T.muted(context, 12)),
      ])),
      SectionTitle('Equilibrio muscular', trailing: Text('últimas 4 semanas', style: T.muted(context, 12))),
      Glass(child: Column(children: [
        MuscleRadar(groups: radarGroups, done: [for (final g in radarGroups) rad[g]!], planned: [for (final g in radarGroups) planned[g]! / target]),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [_legend(context, context.pal.ink, 'Hecho'), const SizedBox(width: 14), _legend(context, context.pal.ice, 'Planificado'), const SizedBox(width: 14), _legend(context, context.pal.muted, 'Objetivo (100 %)')]),
        const SizedBox(height: 8),
        Text('Series efectivas por semana respecto a tu objetivo (~${target.round()}). Un músculo por debajo del anillo crece más despacio.', textAlign: TextAlign.center, style: T.muted(context, 12)),
      ])),
      SectionTitle('Series por músculo (4 semanas)'),
      Glass(child: Column(children: [for (final g in radarGroups) VolumeRangeBar(label: g, value: m4[g]! / 4, lo: volumeRange(p.level).$1, hi: volumeRange(p.level).$3, max: volumeRange(p.level).$3 * 1.4)])),
      SectionTitle('Carga interna semanal (sRPE)'),
      Glass(padding: const EdgeInsets.fromLTRB(8, 18, 16, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Bars(values: [for (final w in weeks) w.total], labels: [for (final w in weeks) dayShort(parseDay(w.start)).split(' ').first], fmt: (v) => '${v.round()} UA'),
        Padding(padding: const EdgeInsets.fromLTRB(8, 10, 0, 0), child: Text('${loadReading(weeks)} Monotonía esta semana: ${n1(weeks.last.monotony.clamp(0, 9.99))}.', style: T.muted(context, 12.5))),
      ])),
    ]);
  }
  Widget _legend(BuildContext c, Color col, String t) => Row(children: [Container(width: 10, height: 10, decoration: BoxDecoration(color: col, shape: BoxShape.circle)), const SizedBox(width: 5), Text(t, style: T.muted(c, 11.5))]);

  Widget _strength(BuildContext context, AppState s) {
    final p = s.profile!; final flat = s.flat;
    final names = <String>{for (final o in flat) o.exercise}.toList()..sort((a, b) => flat.where((x) => x.exercise == b).length - flat.where((x) => x.exercise == a).length);
    final bench = benchProjection(flat, p);
    final sel = ex != null && names.contains(ex) ? ex! : (names.isEmpty ? null : names.first);
    final k = sel == null ? null : strength(sel, flat); final pl = sel == null ? null : plateau(sel, flat);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle('Objetivo de press'),
      Glass(hero: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(bench.current == null ? '—' : '${bench.current!.round()}', style: const TextStyle(color: Colors.white, fontSize: 52, fontWeight: FontWeight.w800, letterSpacing: -2, height: 1)),
          Padding(padding: const EdgeInsets.only(bottom: 6, left: 6), child: Text('/ ${(bench.goal ?? 100).round()} kg en barra', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 10),
        ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: bench.current == null ? 0 : (bench.current! / (bench.goal ?? 100)).clamp(0.0, 1.0), minHeight: 10, backgroundColor: Colors.white12, color: Colors.white)),
        const SizedBox(height: 10),
        Text(bench.current == null ? 'Registra el press de banca plano con mancuernas para ver tu proyección.' : bench.eta == null ? 'Sin tendencia suficiente para estimar la fecha.' : bench.current! >= (bench.goal ?? 100) ? '¡Objetivo alcanzado!' : 'Al ritmo actual: ${dayShort(parseDay(bench.eta!))} ${parseDay(bench.eta!).year} (+${n1(bench.ratePerWeek ?? 0)} kg/semana).', style: const TextStyle(color: Colors.white70)),
      ])),
      if (bench.history.length >= 2) ...[const SizedBox(height: 12), Glass(padding: const EdgeInsets.fromLTRB(8, 18, 16, 10), child: TrendChart(x: [for (final h in bench.history) parseDay(h.$1)], raw: [for (final h in bench.history) h.$2], trend: [for (final h in bench.history) h.$2], goal: bench.goal, fmt: (v) => '${v.round()}', goalLabel: 'Objetivo ${(bench.goal ?? 100).round()} kg'))],
      SectionTitle('Fuerza por ejercicio'),
      if (names.isEmpty) Glass(child: Text('Aún no hay series registradas.', style: T.muted(context))) else ...[
        SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, children: [for (final n in names) Padding(padding: const EdgeInsets.only(right: 8), child: Pill(n.length > 28 ? '${n.substring(0, 26)}…' : n, selected: n == sel, onTap: () => setState(() => ex = n)))])),
        const SizedBox(height: 10),
        Glass(padding: const EdgeInsets.fromLTRB(8, 16, 16, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(left: 8), child: Row(children: [
            Expanded(child: Text('1RM estimado: ${k == null ? '—' : '${n1(k.level)} kg'}', style: T.b(context))),
            if (k != null) Text('${k.weeklyPct >= 0 ? '+' : ''}${n1(k.weeklyPct, 2)} %/sem', style: T.muted(context, 12.5)),
          ])),
          const SizedBox(height: 10),
          if (k != null) TrendChart(x: [for (final x in k.series) parseDay(x.day)], raw: [for (final x in k.series) x.z], trend: [for (final x in k.series) x.level], fmt: (v) => n1(v, 0)),
          Padding(padding: const EdgeInsets.fromLTRB(8, 8, 0, 0), child: Text('Puntos: tu mejor serie de cada día. Línea: estimación filtrada (Kalman), que separa el progreso real del ruido diario.', style: T.muted(context, 12))),
        ])),
        if (pl != null) Padding(padding: const EdgeInsets.only(top: 12), child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(pl.status == 'sube' ? Icons.trending_up_rounded : pl.status == 'datos' ? Icons.hourglass_empty_rounded : Icons.trending_flat_rounded, color: pl.status == 'baja' ? context.pal.accent : null), const SizedBox(width: 10), Expanded(child: Text(pl.text, style: T.b(context)))]),
          for (final t in pl.tips) Padding(padding: const EdgeInsets.only(top: 6, left: 34), child: Text('• $t', style: T.muted(context))),
        ]))),
      ],
    ]);
  }

  Widget _body(BuildContext context, AppState s) {
    final p = s.profile!; final body = s.body; final wt = weightTrend(body); final rate = weightRate(wt, p.goal);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle('Peso corporal', trailing: TextButton.icon(onPressed: () => logWeight(context), icon: const Icon(Icons.add_rounded, size: 18), label: const Text('Anotar'))),
      Glass(padding: const EdgeInsets.fromLTRB(8, 18, 16, 10), child: TrendChart(x: [for (final w in wt) parseDay(w.$1)], raw: [for (final w in wt) w.$2], trend: [for (final w in wt) w.$3], goal: p.goalWeightKg, fmt: (v) => n1(v), goalLabel: p.goalWeightKg == null ? null : 'Objetivo ${n1(p.goalWeightKg!)} kg')),
      if (rate != null) Padding(padding: const EdgeInsets.only(top: 12), child: Glass(child: Row(children: [const Icon(Icons.speed_rounded), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${rate.$1 >= 0 ? '+' : '−'}${n1(rate.$1.abs(), 2)} kg por semana', style: T.b(context)), Text(rate.$2, style: T.muted(context))]))]))),
      SectionTitle('Registros'),
      if (body.isEmpty) Glass(child: Text('Sin registros todavía.', style: T.muted(context))),
      for (final b in body.reversed.take(30)) Padding(padding: const EdgeInsets.only(bottom: 8), child: Dismissible(key: ValueKey(b.date), direction: DismissDirection.endToStart, onDismissed: (_) => AppScope.read(context).deleteBody(b.date),
        background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 18), child: Icon(Icons.delete_outline_rounded, color: context.pal.accent)),
        child: Glass(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), onTap: () => logWeight(context, b), child: Row(children: [Expanded(child: Text(cap(dayLong(parseDay(b.date))), style: T.body(context))), Text(b.weightKg == null ? '—' : '${n1(b.weightKg!)} kg', style: T.b(context)), if (b.waistCm != null) Text('  · ${n1(b.waistCm!)} cm', style: T.muted(context))])))),
    ]);
  }
}

Future<void> logWeight(BuildContext context, [BodyLog? existing]) async {
  final s = AppScope.read(context); final last = s.body.isEmpty ? (s.profile?.weightKg ?? 75) : (s.body.last.weightKg ?? 75);
  var kg = existing?.weightKg ?? last; var waist = existing?.waistCm; final date = existing?.date ?? todayKey();
  final ok = await showModalBottomSheet<bool>(context: context, builder: (c) => StatefulBuilder(builder: (c, set) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Peso · ${dayShort(parseDay(date))}', style: T.h2(c)), const SizedBox(height: 10),
    Row(mainAxisAlignment: MainAxisAlignment.center, children: [IconButton.filledTonal(onPressed: () => set(() => kg = ((kg - 0.1) * 10).round() / 10), icon: const Icon(Icons.remove_rounded)), SizedBox(width: 160, child: Text('${n1(kg)} kg', textAlign: TextAlign.center, style: T.big(c, 40))), IconButton.filledTonal(onPressed: () => set(() => kg = ((kg + 0.1) * 10).round() / 10), icon: const Icon(Icons.add_rounded))]),
    Slider(value: kg.clamp(35, 180), min: 35, max: 180, onChanged: (v) => set(() => kg = (v * 10).round() / 10)),
    Row(children: [Expanded(child: Text('Cintura (opcional)', style: T.b(c))), Text(waist == null ? '—' : '${n1(waist!)} cm', style: T.b(c))]),
    Slider(value: (waist ?? 85).clamp(50, 150), min: 50, max: 150, onChanged: (v) => set(() => waist = (v * 2).round() / 2)),
    Text('Pésate en ayunas, después del baño. La tendencia importa más que el número de un día.', style: T.muted(c, 12.5)),
    const SizedBox(height: 12), SizedBox(width: double.infinity, child: Btn('Guardar', onTap: () => Navigator.pop(c, true))),
  ])))));
  if (ok == true) await s.saveBody(BodyLog(date: date, weightKg: kg, waistCm: waist));
}

/// Historial de entrenos por mes, con detalle, edición y borrado.
class HistoryList extends StatelessWidget {
  const HistoryList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final done = s.done; final pal = context.pal;
    if (done.isEmpty) return Padding(padding: const EdgeInsets.only(top: 16), child: Glass(child: Text('Aún no hay entrenos. Cuando termines el primero aparecerá aquí, y podrás editarlo o borrarlo.', style: T.muted(context))));
    final out = <Widget>[
      SectionTitle('Calendario', trailing: TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AchievementsPage())), child: const Text('Logros'))),
      Glass(child: HeatCalendar(volume: dailyVolume(done))),
    ]; String? month;
    for (final w in done) {
      final m = monthYear(w.startedAt);
      if (m != month) { month = m; out.add(SectionTitle(m, trailing: Text('${done.where((x) => monthYear(x.startedAt) == m).length} entrenos', style: T.muted(context, 12)))); }
      final camSets = w.sets.where((x) => x.cam != null).length;
      out.add(Padding(padding: const EdgeInsets.only(bottom: 10), child: Glass(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutDetail(w: w))), child: Row(children: [
        Container(width: 50, height: 54, decoration: BoxDecoration(color: pal.track, borderRadius: BorderRadius.circular(14)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('${w.startedAt.day}', style: T.big(context, 20)), Text(dayShort(w.startedAt).split(' ').last.toUpperCase(), style: T.label(context).copyWith(fontSize: 9.5))])),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(w.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.b(context, 15.5)),
          const SizedBox(height: 2), Text('${dur(w.minutes)} · ${w.doneSets.length} series · ${thousands(w.volume)} kg${w.srpe != null ? ' · RPE ${n1(w.srpe!)}' : ''}', style: T.muted(context, 12.5)),
          if (camSets > 0) Text('$camSets series con cámara', style: T.muted(context, 12)),
        ])),
        const Icon(Icons.chevron_right_rounded),
      ]))));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out);
  }
}

class WorkoutDetail extends StatelessWidget {
  final Workout w;
  const WorkoutDetail({super.key, required this.w});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final cur = s.workouts.where((x) => x.id == w.id).firstOrNull ?? w;
    return Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 0), child: Row(children: [
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Volver'),
        Expanded(child: Text(cur.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.h2(context))),
        IconButton(tooltip: 'Editar', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutPage(workout: cur, editing: true))), icon: const Icon(Icons.edit_outlined)),
        IconButton(tooltip: 'Borrar', onPressed: () async { if (await confirm(context, 'Borrar entreno', 'Se borrará de tu historial.')) { await s.deleteWorkout(cur); if (context.mounted) { Navigator.pop(context); toast(context, 'Entreno borrado'); } } }, icon: const Icon(Icons.delete_outline_rounded)),
      ])),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        Text('${cap(dayLong(cur.startedAt))} · ${hm(cur.startedAt)}', style: T.muted(context)), const SizedBox(height: 12),
        Row(children: [
          Expanded(child: StatTile(label: 'Duración', value: dur(cur.minutes))), const SizedBox(width: 10),
          Expanded(child: StatTile(label: 'Volumen', value: '${thousands(cur.volume)} kg')), const SizedBox(width: 10),
          Expanded(child: StatTile(label: 'Carga', value: sessionLoad(cur) == null ? '—' : '${sessionLoad(cur)!.round()} UA')),
        ]),
        if (cur.notes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Glass(child: Text(cur.notes, style: T.body(context)))),
        for (final ex in cur.exercises) Padding(padding: const EdgeInsets.only(top: 12), child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ex, style: T.b(context, 15.5)), Text(exerciseByName(ex)?.group ?? '', style: T.muted(context, 12)), const SizedBox(height: 8),
          for (final st in cur.sets.where((x) => x.exercise == ex)) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [
            SizedBox(width: 30, child: Text(st.warmup ? 'C' : '•', style: T.muted(context))),
            Expanded(child: Text('${kgs(st.kg)} kg × ${st.reps}${st.rir != null && !st.warmup ? ' · RIR ${st.rir!.round()}' : ''}', style: TextStyle(color: st.done ? context.pal.text : context.pal.dim, fontWeight: FontWeight.w600))),
            if (st.cam != null) Icon(Icons.videocam_outlined, size: 16, color: context.pal.muted),
          ])),
        ]))),
      ])),
    ]))));
  }
}
