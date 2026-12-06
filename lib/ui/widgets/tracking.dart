// Piezas de seguimiento y motivación: tarjeta de racha, calendario de calor, medallas y página de logros.
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../data/models.dart';
import '../../science/progress.dart';
import '../../science/splits.dart';
import '../../science/training.dart';
import '../app_scope.dart';
import '../theme.dart';
import 'charts.dart';
import 'glass.dart';

/// Racha: semanas cumpliendo el objetivo, días sin fallar, semana en curso y anillo del objetivo semanal.
class StreakCard extends StatelessWidget {
  const StreakCard({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final p = s.profile!; final pal = context.pal; final done = s.done; final hoy = todayKey();
    final weeks = weekStreak(done, p.goalPerWeek); final days = dayStreak(done, p); final now = thisWeek(done); final goal = splitById(p.split).everyOtherDay ? 3 : p.goalPerWeek;
    final mon = mondayKey(hoy); final trained = {for (final w in done) w.day};
    return Glass(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AchievementsPage())), child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(Icons.local_fire_department_rounded, size: 18, color: weeks > 0 ? pal.accent : pal.muted), const SizedBox(width: 6), Text('RACHA', style: T.label(context))]),
        const SizedBox(height: 8),
        ValueUnit('$weeks', weeks == 1 ? 'semana' : 'semanas', size: 30),
        const SizedBox(height: 2),
        Text('$days ${days == 1 ? 'día' : 'días'} sin fallar', style: T.muted(context, 12.5)),
        const SizedBox(height: 12),
        Row(children: [for (var i = 0; i < 7; i++) () {
          final d = addDays(mon, i); final did = trained.contains(d); final planned = p.days.contains(i + 1); final isToday = d == hoy;
          return Expanded(child: Column(children: [
            AnimatedContainer(duration: const Duration(milliseconds: 300), width: 22, height: 22, decoration: BoxDecoration(shape: BoxShape.circle, color: did ? pal.ink : Colors.transparent, border: Border.all(color: did ? pal.ink : planned ? pal.muted : pal.track, width: isToday ? 2 : 1.2)),
              child: did ? Icon(Icons.check_rounded, size: 14, color: pal.onInk) : null),
            const SizedBox(height: 4), Text(const ['L', 'M', 'X', 'J', 'V', 'S', 'D'][i], style: TextStyle(fontSize: 10.5, fontWeight: isToday ? FontWeight.w700 : FontWeight.w600, color: isToday ? pal.text : pal.dim)),
          ]));
        }()]),
      ])),
      const SizedBox(width: 14),
      Column(children: [Donut(goal == 0 ? 0 : now / goal, size: 74, label: '$now/$goal'), const SizedBox(height: 6), Text('esta semana', style: T.muted(context, 11.5))]),
    ]));
  }
}

/// Calendario de calor (como el de GitHub): cada casilla es un día; más volumen, más intensa.
class HeatCalendar extends StatelessWidget {
  final Map<String, double> volume; final int weeks;
  const HeatCalendar({super.key, required this.volume, this.weeks = 18});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final hoy = todayKey(); final start = addDays(mondayKey(hoy), -7 * (weeks - 1));
    final maxV = volume.values.fold(0.0, math.max);
    return LayoutBuilder(builder: (c, cs) {
      final cell = math.min(18.0, (cs.maxWidth - 18 - (weeks - 1) * 3) / weeks);
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [for (final l in const ['L', '', 'X', '', 'V', '', 'D']) SizedBox(height: cell + 3, width: 16, child: Text(l, style: TextStyle(fontSize: 9.5, color: p.dim)))]),
        for (var w = 0; w < weeks; w++) Padding(padding: const EdgeInsets.only(right: 3), child: Column(children: [for (var d = 0; d < 7; d++) () {
          final key = addDays(start, w * 7 + d); final v = volume[key] ?? 0; final future = key.compareTo(hoy) > 0;
          final t = maxV <= 0 || v <= 0 ? 0.0 : 0.3 + 0.7 * (v / maxV);
          return Tooltip(message: '${dayShort(parseDay(key))}${v > 0 ? ' · ${thousands(v)} kg' : ''}', child: Container(width: cell, height: cell, margin: const EdgeInsets.only(bottom: 3),
            decoration: BoxDecoration(color: future ? Colors.transparent : v <= 0 ? p.track : Color.lerp(p.track, p.ink, t), borderRadius: BorderRadius.circular(cell * 0.3), border: key == hoy ? Border.all(color: p.ink) : null)));
        }()])),
      ]);
    });
  }
}

IconData achIcon(String k) => switch (k) { 'flame' => Icons.local_fire_department_rounded, 'ton' => Icons.fitness_center_rounded, 'trophy' => Icons.emoji_events_rounded, 'cam' => Icons.videocam_rounded,
  'heart' => Icons.favorite_rounded, 'sun' => Icons.wb_twilight_rounded, 'moon' => Icons.nightlight_round, 'target' => Icons.flag_rounded, _ => Icons.military_tech_rounded };

class Medal extends StatelessWidget {
  final Achievement a; final double size;
  const Medal(this.a, {super.key, this.size = 64});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final isNum = int.tryParse(a.icon) != null;
    return SizedBox(width: size, height: size, child: Stack(alignment: Alignment.center, children: [
      SizedBox(width: size, height: size, child: CircularProgressIndicator(value: a.progress, strokeWidth: 3.5, backgroundColor: p.track, color: a.done ? p.accent : p.muted)),
      Container(width: size - 14, height: size - 14, decoration: BoxDecoration(shape: BoxShape.circle, color: a.done ? p.ink : p.track),
        child: Center(child: isNum ? Text(a.icon, style: TextStyle(fontWeight: FontWeight.w700, fontSize: size * 0.24, color: a.done ? p.onInk : p.dim)) : Icon(achIcon(a.icon), size: size * 0.36, color: a.done ? p.onInk : p.dim))),
    ]));
  }
}

class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final p = s.profile!;
    final list = achievements(done: s.done, sets: s.flat, p: p, checkins: s.checkins, bench: benchProjection(s.flat, p));
    final got = list.where((a) => a.done).length;
    return Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(8, 4, 16, 0), child: Row(children: [IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Volver'), Expanded(child: Text('Racha y logros', style: T.h2(context)))])),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        const StreakCard(),
        const SectionTitle('Calendario'),
        Glass(child: HeatCalendar(volume: dailyVolume(s.done))),
        SectionTitle('Logros', trailing: Text('$got de ${list.length}', style: T.muted(context, 12.5))),
        GridView.count(crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.82, children: [
          for (final a in [...list.where((a) => a.done), ...list.where((a) => !a.done)]) Glass(padding: const EdgeInsets.all(10), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Medal(a, size: 58), const SizedBox(height: 8),
            Text(a.title, textAlign: TextAlign.center, maxLines: 2, style: T.b(context, 12.5)),
            Text(a.done ? a.detail : '${(a.progress * 100).round()} %', textAlign: TextAlign.center, maxLines: 2, style: T.muted(context, 10.5)),
          ])),
        ]),
      ])),
    ]))));
  }
}

/// Lista de tarjetas de Hoy que puedes reordenar, mostrar u ocultar.
const todayWidgetNames = {'racha': 'Racha y objetivo semanal', 'mapa': 'Mapa muscular de la semana', 'diario': '¿Cómo estás hoy?', 'para_ti': 'Recomendaciones', 'constancia': 'Constancia (30 días)', 'volumen': 'Volumen', 'semana': 'Repeticiones de la semana', 'progreso': 'Press y peso'};
const defaultTodayWidgets = ['racha', 'diario', 'para_ti', 'mapa', 'volumen', 'progreso', 'constancia', 'semana'];
/// Por defecto, Hoy enseña solo lo esencial; el resto se activa en «Personalizar Hoy».
const defaultTodayHidden = {'constancia', 'semana'};

class TodayWidgetsSheet extends StatefulWidget {
  final List<String> order; final Set<String> hidden; final void Function(List<String> order, Set<String> hidden) onSave;
  const TodayWidgetsSheet({super.key, required this.order, required this.hidden, required this.onSave});
  @override
  State<TodayWidgetsSheet> createState() => _TodayWidgetsSheetState();
}
class _TodayWidgetsSheetState extends State<TodayWidgetsSheet> {
  late final order = [...widget.order]; late final hidden = {...widget.hidden};
  @override
  Widget build(BuildContext context) => SafeArea(child: ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Row(children: [Expanded(child: Text('Personalizar Hoy', style: T.h2(context))), TextButton(onPressed: () { widget.onSave(order, hidden); Navigator.pop(context); }, child: const Text('Listo'))])),
    Flexible(child: ReorderableListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(8, 0, 8, 12), onReorderItem: (a, b) => setState(() { final x = order.removeAt(a); order.insert(b.clamp(0, order.length), x); }),
      children: [for (final id in order) ListTile(key: ValueKey(id), leading: const Icon(Icons.drag_indicator_rounded), title: Text(todayWidgetNames[id] ?? id), trailing: Switch(value: !hidden.contains(id), onChanged: (v) => setState(() => v ? hidden.remove(id) : hidden.add(id))))])),
  ])));
}
