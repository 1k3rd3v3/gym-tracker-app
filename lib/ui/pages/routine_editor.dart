// Editor de rutina: nombre, notas y ejercicios (añadir, quitar, reordenar; series, rango de reps, RIR y descanso).
import 'package:material_ui/material_ui.dart';
import '../../data/library.dart';
import '../../data/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import 'library_page.dart';

class RoutineEditor extends StatefulWidget {
  final Routine? routine;
  const RoutineEditor({super.key, this.routine});
  @override
  State<RoutineEditor> createState() => _RoutineEditorState();
}

class _RoutineEditorState extends State<RoutineEditor> {
  late final Routine r;
  late final name = TextEditingController(text: r.name), notes = TextEditingController(text: r.notes);
  bool dirty = false;
  @override
  void initState() {
    super.initState();
    final o = widget.routine;
    r = o == null ? Routine(name: 'Nueva rutina') : Routine(id: o.id, name: o.name, notes: o.notes, position: o.position, exercises: [for (final e in o.exercises) RoutineExercise(id: e.id, routineId: o.id, exercise: e.exercise, position: e.position, sets: e.sets, repMin: e.repMin, repMax: e.repMax, rir: e.rir, restS: e.restS, superset: e.superset, notes: e.notes)]);
  }

  Future<void> _add() async {
    final ex = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ExerciseLibraryPage(pick: true)));
    if (ex == null) return; final info = exerciseByName(ex);
    setState(() { dirty = true; r.exercises.add(RoutineExercise(routineId: r.id, exercise: ex, sets: 3, repMin: info?.repMin ?? 8, repMax: info?.repMax ?? 12, rir: info?.compound ?? false ? 2 : 1, restS: info?.compound ?? false ? 150 : 90)); });
  }
  Future<void> _save() async {
    r.name = name.text.trim().isEmpty ? 'Rutina' : name.text.trim(); r.notes = notes.text.trim();
    await AppScope.read(context).saveRoutine(r);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(canPop: !dirty, onPopInvokedWithResult: (did, _) async {
      if (did) return; final leave = await confirm(context, 'Descartar cambios', 'Tienes cambios sin guardar.', ok: 'Descartar'); if (leave && context.mounted) { dirty = false; Navigator.pop(context); }
    },
    child: Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 0), child: Row(children: [
        IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.close_rounded), tooltip: 'Cerrar'),
        Expanded(child: Text(widget.routine == null ? 'Nueva rutina' : 'Editar rutina', style: T.h2(context))),
        if (widget.routine != null) IconButton(tooltip: 'Borrar rutina', onPressed: () async { if (await confirm(context, 'Borrar rutina', 'Tu historial no cambia.')) { await AppScope.read(context).deleteRoutine(widget.routine!); if (context.mounted) { dirty = false; Navigator.pop(context); } } }, icon: const Icon(Icons.delete_outline_rounded)),
      ])),
      Expanded(child: ReorderableListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), buildDefaultDragHandles: false, proxyDecorator: (c, i, a) => Material(color: Colors.transparent, child: c),
        onReorderItem: (a, b) => setState(() { dirty = true; final e = r.exercises.removeAt(a); r.exercises.insert(b.clamp(0, r.exercises.length), e); }),
        header: Column(children: [
          TextField(controller: name, onChanged: (_) => dirty = true, style: T.h2(context), decoration: const InputDecoration(labelText: 'Nombre')),
          const SizedBox(height: 10),
          TextField(controller: notes, onChanged: (_) => dirty = true, maxLines: 2, minLines: 1, decoration: const InputDecoration(labelText: 'Notas (opcional)')),
          const SizedBox(height: 14),
        ]),
        footer: Padding(padding: const EdgeInsets.only(top: 6), child: Glass(onTap: _add, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.add_rounded), const SizedBox(width: 8), Text('Añadir ejercicio', style: T.b(context))]))),
        children: [for (var i = 0; i < r.exercises.length; i++) Padding(key: ValueKey(r.exercises[i].id), padding: const EdgeInsets.only(bottom: 10), child: _ExerciseRow(e: r.exercises[i], index: i, onChanged: () => setState(() => dirty = true), onRemove: () => setState(() { dirty = true; r.exercises.removeAt(i); })))],
      )),
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: SizedBox(width: double.infinity, child: Btn('Guardar rutina', icon: Icons.check_rounded, onTap: _save))),
    ])))));
}

class _ExerciseRow extends StatelessWidget {
  final RoutineExercise e; final int index; final VoidCallback onChanged, onRemove;
  const _ExerciseRow({required this.e, required this.index, required this.onChanged, required this.onRemove});
  @override
  Widget build(BuildContext context) {
    final info = exerciseByName(e.exercise); final pal = context.pal;
    Widget stepper(String label, String value, VoidCallback dec, VoidCallback inc) => Expanded(child: Column(children: [
      Text(label.toUpperCase(), style: T.label(context).copyWith(fontSize: 10)), const SizedBox(height: 4),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _mini(context, Icons.remove_rounded, () { dec(); onChanged(); }), Expanded(child: Text(value, textAlign: TextAlign.center, maxLines: 1, style: T.b(context, 14.5))), _mini(context, Icons.add_rounded, () { inc(); onChanged(); }),
      ]),
    ]));
    return Glass(padding: const EdgeInsets.fromLTRB(10, 12, 10, 12), child: Column(children: [
      Row(children: [
        ReorderableDragStartListener(index: index, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Icon(Icons.drag_indicator_rounded, color: pal.dim))),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(e.exercise, style: T.b(context, 15)), if (info != null) Text('${info.group}${info.secondary.isEmpty ? '' : ' · ${info.secondary}'}', style: T.muted(context, 12))])),
        PopupMenuButton<String>(tooltip: 'Opciones', onSelected: (v) async {
          if (v == 'ss') { e.superset = !e.superset; onChanged(); }
          if (v == 'note') { final c = TextEditingController(text: e.notes); final r = await showDialog<String>(context: context, builder: (d) => AlertDialog(title: const Text('Nota del ejercicio'), content: TextField(controller: c, autofocus: true, maxLines: 3, decoration: const InputDecoration(hintText: 'Ej.: asiento en el 4, agarre neutro')), actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancelar')), TextButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Guardar'))])); if (r != null) { e.notes = r; onChanged(); } }
          if (v == 'del') onRemove();
        }, itemBuilder: (_) => [PopupMenuItem(value: 'ss', child: Text(e.superset ? 'Quitar superserie' : 'Superserie con el siguiente')), const PopupMenuItem(value: 'note', child: Text('Nota')), const PopupMenuItem(value: 'del', child: Text('Quitar'))]),
      ]),
      if (e.superset || e.notes.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(34, 2, 8, 4), child: Row(children: [
        if (e.superset) ...[Icon(Icons.link_rounded, size: 15, color: pal.ice), const SizedBox(width: 4), Text('Superserie con el siguiente', style: TextStyle(color: pal.ice, fontSize: 12, fontWeight: FontWeight.w700)), const SizedBox(width: 10)],
        if (e.notes.isNotEmpty) Expanded(child: Text(e.notes, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.muted(context, 12).copyWith(fontStyle: FontStyle.italic))),
      ])),
      const SizedBox(height: 8),
      Row(children: [
        stepper('Series', '${e.sets}', () => e.sets = (e.sets - 1).clamp(1, 10), () => e.sets = (e.sets + 1).clamp(1, 10)),
        stepper('Reps', '${e.repMin}–${e.repMax}', () { if (e.repMin > 1) { e.repMin--; e.repMax--; } }, () { if (e.repMax < 30) { e.repMin++; e.repMax++; } }),
        stepper('RIR', '${e.rir}', () => e.rir = (e.rir - 1).clamp(0, 5), () => e.rir = (e.rir + 1).clamp(0, 5)),
        stepper('Desc.', '${e.restS ~/ 60}:${(e.restS % 60).toString().padLeft(2, '0')}', () => e.restS = (e.restS - 15).clamp(30, 600), () => e.restS = (e.restS + 15).clamp(30, 600)),
      ]),
    ]));
  }
  Widget _mini(BuildContext c, IconData i, VoidCallback f) => Press(onTap: f, child: Container(width: 26, height: 26, decoration: BoxDecoration(color: c.pal.track, shape: BoxShape.circle), child: Icon(i, size: 16)));
}
