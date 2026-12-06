// Plan: tu división, el bloque (mesociclo) con su descarga, el volumen semanal por músculo y tus rutinas
// (crear, editar, duplicar, reordenar, borrar y empezar), como en Hevy pero con la ciencia detrás.
import 'package:material_ui/material_ui.dart';
import '../../data/library.dart';
import '../../data/models.dart';
import '../../science/splits.dart';
import '../../science/training.dart';
import '../widgets/tracking.dart';
import 'library_page.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/glass.dart';
import 'routine_editor.dart';
import 'shell.dart';
import 'split_picker.dart';
import 'workout_page.dart';

class PlanPage extends StatelessWidget {
  const PlanPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final p = s.profile!; final t = splitById(p.split); final meso = s.meso; final pal = context.pal;
    final planned = plannedSets(s.routines, sessionsPerWeek(p)); final (lo, target, hi) = volumeRange(p.level);
    return PageBody(children: [
      PageHeader('Plan', sub: '${p.level.label} · ${levelRx[p.level]!.weeklyTarget} series por músculo y semana'),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: Glass(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExerciseLibraryPage())), padding: const EdgeInsets.all(14), child: Row(children: [const Icon(Icons.menu_book_rounded), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Biblioteca', style: T.b(context)), Text('${library.length} ejercicios', style: T.muted(context, 12))]))]))),
        const SizedBox(width: 10),
        Expanded(child: Glass(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AchievementsPage())), padding: const EdgeInsets.all(14), child: Row(children: [const Icon(Icons.emoji_events_outlined), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Logros', style: T.b(context)), Text('Racha y medallas', style: T.muted(context, 12))]))]))),
      ]),
      const SizedBox(height: 12),
      Glass(onTap: () => _changeSplit(context), child: Row(children: [
        Container(width: 46, height: 46, decoration: BoxDecoration(color: pal.track, borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.view_week_rounded)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t.name, style: T.b(context, 16)), const SizedBox(height: 2), Text(splitSummary(t, p), style: T.muted(context, 12.5))])),
        Text('Cambiar', style: T.b(context, 13.5)), const Icon(Icons.chevron_right_rounded),
      ])),
      SectionTitle('Bloque actual'),
      Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [for (var w = 1; w <= meso.length; w++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Column(children: [
          AnimatedContainer(duration: const Duration(milliseconds: 300), height: w == meso.length ? 22 : 30 + 10.0 * w, decoration: BoxDecoration(color: w == meso.week ? (w == meso.length ? pal.ice : pal.ink) : w < meso.week ? pal.muted.withValues(alpha: 0.5) : pal.track, borderRadius: BorderRadius.circular(8))),
          const SizedBox(height: 6), Text(w == meso.length ? 'Desc.' : 'S$w', style: TextStyle(fontSize: 11.5, fontWeight: w == meso.week ? FontWeight.w800 : FontWeight.w600, color: w == meso.week ? pal.text : pal.dim)),
        ])))]),
        const SizedBox(height: 12),
        Text(meso.label, style: T.b(context)), const SizedBox(height: 2), Text(meso.detail, style: T.muted(context)),
        const SizedBox(height: 8),
        Text('Cada semana el esfuerzo sube un poco (menos repeticiones en reserva) hasta la descarga.', style: T.muted(context, 12)),
      ])),
      SectionTitle('Volumen semanal planificado', trailing: Text('rango óptimo ${lo.round()}–${hi.round()}', style: T.muted(context, 12))),
      Glass(child: Column(children: [
        for (final g in radarGroups) VolumeRangeBar(label: g, value: planned[g]!, lo: lo, hi: hi, max: hi * 1.4),
        const SizedBox(height: 6),
        Text('Series fraccionales: el músculo principal cuenta 1 y los secundarios 0,5 (Pelland et al. 2024). Objetivo para ti: ~${target.round()}.', style: T.muted(context, 12)),
      ])),
      SectionTitle('Rutinas', trailing: TextButton.icon(onPressed: () => _edit(context, null), icon: const Icon(Icons.add_rounded, size: 18), label: const Text('Nueva'))),
      if (s.routines.isEmpty) Glass(child: Text('No tienes rutinas. Crea una o elige una división.', style: T.muted(context))),
      ReorderableListView(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), buildDefaultDragHandles: false, onReorderItem: (a, b) => s.reorderRoutines(a, b),
        proxyDecorator: (child, i, a) => Material(color: Colors.transparent, child: child),
        children: [for (var i = 0; i < s.routines.length; i++) Padding(key: ValueKey(s.routines[i].id), padding: const EdgeInsets.only(bottom: 10), child: _RoutineCard(r: s.routines[i], index: i, next: s.nextRoutine?.id == s.routines[i].id))]),
      const SizedBox(height: 4),
      Text('Mantén pulsado el asa para reordenar. El orden es la rotación de tus entrenos.', style: T.muted(context, 12)),
    ]);
  }

  Future<void> _changeSplit(BuildContext context) async {
    final s = AppScope.read(context); final p = s.profile!;
    final t = await Navigator.push<SplitTemplate>(context, MaterialPageRoute(builder: (_) => SplitPickerPage(current: p.split, level: p.level, days: p.days.length)));
    if (t == null || !context.mounted) return;
    if (await confirm(context, 'Cambiar a ${t.name}', 'Se sustituirán tus rutinas actuales por las de esta división, ajustadas a tu nivel. Tu historial no cambia.', ok: 'Cambiar', danger: false)) {
      await s.applySplit(t); if (context.mounted) toast(context, 'Plan actualizado: ${t.name}');
    }
  }
}

Future<void> _edit(BuildContext context, Routine? r) => Navigator.push(context, MaterialPageRoute(builder: (_) => RoutineEditor(routine: r)));

class _RoutineCard extends StatelessWidget {
  final Routine r; final int index; final bool next;
  const _RoutineCard({required this.r, required this.index, required this.next});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.read(context); final pal = context.pal;
    final groups = <String>{for (final e in r.exercises) exerciseByName(e.exercise)?.group ?? ''}..remove('');
    return Glass(onTap: () => _edit(context, r), padding: const EdgeInsets.fromLTRB(14, 12, 6, 12), child: Row(children: [
      ReorderableDragStartListener(index: index, child: Padding(padding: const EdgeInsets.only(right: 8), child: Icon(Icons.drag_indicator_rounded, color: pal.dim))),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Flexible(child: Text(r.name, style: T.b(context, 16))), if (next) Padding(padding: const EdgeInsets.only(left: 8), child: Pill('Siguiente', accent: true))]),
        const SizedBox(height: 3),
        Text('${r.exercises.length} ejercicios · ${r.totalSets} series · ~${r.minutes} min', style: T.muted(context, 12.5)),
        if (groups.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(groups.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: T.muted(context, 12))),
      ])),
      IconButton(tooltip: 'Empezar', onPressed: () async { if (s.active != null) { toast(context, 'Ya tienes un entreno en curso'); return; } final w = await s.startWorkout(r); if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => WorkoutPage(workout: w))); }, icon: const Icon(Icons.play_circle_fill_rounded, size: 32)),
      PopupMenuButton<String>(tooltip: 'Más', onSelected: (v) async {
        if (v == 'edit') { _edit(context, r); }
        else if (v == 'dup') { await s.duplicateRoutine(r); if (context.mounted) toast(context, 'Rutina duplicada'); }
        else if (v == 'del' && await confirm(context, 'Borrar «${r.name}»', 'Se borra la rutina, no tu historial de entrenos.')) { await s.deleteRoutine(r); if (context.mounted) toast(context, 'Rutina borrada'); }
      }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Editar')), PopupMenuItem(value: 'dup', child: Text('Duplicar')), PopupMenuItem(value: 'del', child: Text('Borrar'))]),
    ]));
  }
}
