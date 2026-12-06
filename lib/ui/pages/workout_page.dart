// Entreno en curso (y edición de entrenos pasados), al estilo Hevy: tabla de series con lo que hiciste la última
// vez, peso con la mancuerna interactiva, check que lanza el descanso y reajusta las cargas, cámara por
// ejercicio, añadir/quitar series y ejercicios, y cierre con el RPE de la sesión.
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/library.dart';
import '../../data/models.dart';
import '../../science/training.dart';
import '../../vision/rep_engine.dart';
import '../../vision/set_analysis.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/dumbbell.dart';
import '../widgets/glass.dart';
import 'camera_page.dart';
import 'library_page.dart';
import 'set_result_page.dart';

class WorkoutPage extends StatefulWidget {
  final Workout workout; final bool editing;
  const WorkoutPage({super.key, required this.workout, this.editing = false});
  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  late final Workout w;
  Timer? _tick; int restLeft = 0, restTotal = 0; String? restEx;
  Timer? _saveDebounce;

  @override
  void initState() {
    super.initState();
    final o = widget.workout;
    w = widget.editing ? Workout(id: o.id, routineId: o.routineId, name: o.name, startedAt: o.startedAt, endedAt: o.endedAt, srpe: o.srpe, notes: o.notes, status: o.status,
      sets: [for (final s in o.sets) WorkoutSet(id: s.id, workoutId: o.id, exercise: s.exercise, exOrder: s.exOrder, setOrder: s.setOrder, kind: s.kind, kg: s.kg, reps: s.reps, rir: s.rir, rpe: s.rpe, done: s.done, cam: s.cam)]) : o;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (restLeft > 0) { restLeft--; if (restLeft == 0) { HapticFeedback.heavyImpact(); SystemSound.play(SystemSoundType.alert); } }
      setState(() {});
    });
  }
  @override
  void dispose() { _tick?.cancel(); _saveDebounce?.cancel(); if (!widget.editing) AppScope.read(context).updateActive(); super.dispose(); }

  void _changed() { setState(() {}); if (widget.editing) return; _saveDebounce?.cancel(); _saveDebounce = Timer(const Duration(milliseconds: 600), () => AppScope.read(context).updateActive()); }

  List<int> get _orders { final o = <int>{for (final s in w.sets) s.exOrder}.toList()..sort(); return o; }
  List<WorkoutSet> _setsOf(int order) => w.sets.where((s) => s.exOrder == order).toList()..sort((a, b) => a.setOrder.compareTo(b.setOrder));

  RoutineExercise? _plan(String ex) {
    final s = AppScope.read(context); final r = s.routines.where((r) => r.id == w.routineId).firstOrNull;
    return r?.exercises.where((e) => e.exercise == ex).firstOrNull;
  }
  /// Series de la última vez que hiciste este ejercicio (para la columna «Anterior»).
  List<WorkoutSet> _previous(String ex) {
    final s = AppScope.read(context);
    for (final o in s.done) { if (o.id == w.id || !o.startedAt.isBefore(w.startedAt)) continue; final l = o.sets.where((x) => x.exercise == ex && x.done && !x.warmup).toList()..sort((a, b) => a.setOrder.compareTo(b.setOrder)); if (l.isNotEmpty) return l; }
    return const [];
  }

  /// Récord de la serie frente a tu historial (más peso, mejor 1RM estimado, mejor serie o más reps con ese peso).
  String? _pr(WorkoutSet st) {
    if (st.warmup || !st.done || st.reps <= 0) return null;
    final hist = AppScope.read(context).flat.where((o) => o.exercise == st.exercise && o.day.compareTo(w.day) < 0).toList();
    if (hist.isEmpty) return null;
    final rir = st.rir ?? 2;
    if (st.kg > 0 && st.kg > hist.map((o) => o.kg).reduce(math.max)) return 'Más peso';
    if (st.kg > 0 && e1rm(st.kg, st.reps, rir) > hist.map((o) => o.e).reduce(math.max) * 1.001) return 'Mejor 1RM';
    if (st.kg > 0 && st.kg * st.reps > hist.map((o) => o.kg * o.reps).reduce(math.max)) return 'Mejor serie';
    final same = hist.where((o) => o.kg >= st.kg);
    if (same.isNotEmpty && st.reps > same.map((o) => o.reps).reduce(math.max)) return 'Más reps';
    return null;
  }

  Future<void> _toggleDone(WorkoutSet st) async {
    HapticFeedback.mediumImpact();
    setState(() { st.done = !st.done; if (st.done && st.reps == 0) st.reps = _plan(st.exercise)?.repMin ?? 8; });
    if (st.done) { final pr = _pr(st); if (pr != null) { HapticFeedback.heavyImpact(); toast(context, 'Récord · $pr en ${st.exercise}'); } }
    if (st.done && !widget.editing) {
      final s = AppScope.read(context); final re = _plan(st.exercise);
      if (re != null && !st.warmup) s.autoregulate(w, st.exercise, s.prescriptionFor(re));
      final same = _setsOf(st.exOrder); final i = same.indexOf(st); final next = i >= 0 && i + 1 < same.length ? same[i + 1] : null;
      // Como en Hevy: sin descanso antes de una serie descendente ni entre ejercicios de una superserie.
      if (next?.drop ?? false) { _changed(); return; }
      if ((re?.superset ?? false) || (_linkedFromPrev(st.exOrder) && next == null)) { if (re?.superset ?? false) toast(context, 'Superserie: pasa al siguiente ejercicio'); _changed(); if (re?.superset ?? false) return; }
      final rest = st.warmup ? 60 : re == null ? 120 : restFor(re, s.profile!);
      setState(() { restLeft = rest; restTotal = rest; restEx = st.exercise; });
    }
    _changed();
  }
  bool _linkedFromPrev(int order) { final o = _orders; final i = o.indexOf(order); if (i <= 0) return false; final prev = _setsOf(o[i - 1]); return prev.isNotEmpty && (_plan(prev.first.exercise)?.superset ?? false); }

  Future<void> _setKind(WorkoutSet st) async {
    final k = await showModalBottomSheet<String>(context: context, builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Tipo de serie', style: T.h2(c)), const SizedBox(height: 8),
      for (final (k, l, d) in const [('warmup', 'C · Calentamiento', 'No cuenta para el volumen ni los récords'), ('normal', 'Normal', 'Serie de trabajo'), ('failure', 'F · Al fallo', 'Hasta no poder otra con buena técnica'), ('drop', 'D · Descendente', 'Baja el peso y sigue sin descanso')])
        ListTile(contentPadding: EdgeInsets.zero, title: Text(l, style: T.b(c)), subtitle: Text(d), trailing: st.kind == k ? const Icon(Icons.check_rounded) : null, onTap: () => Navigator.pop(c, k)),
      ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.delete_outline_rounded, color: c.pal.accent), title: Text('Eliminar serie', style: TextStyle(color: c.pal.accent, fontWeight: FontWeight.w700)), onTap: () => Navigator.pop(c, 'del')),
    ]))));
    if (k == null) return;
    setState(() { if (k == 'del') { w.sets.remove(st); } else { st.kind = k; if (k == 'failure') st.rir = 0; } }); _changed();
  }

  /// Discos por lado para cargar la barra (25, 20, 15, 10, 5, 2,5 y 1,25 kg).
  static String plates(double total, double bar) {
    var side = (total - bar) / 2; if (side <= 0) return 'Solo la barra';
    final out = <String>[]; for (final d in const <double>[25, 20, 15, 10, 5, 2.5, 1.25]) { while (side >= d - 1e-6) { out.add(kgs(d)); side -= d; } }
    return 'Por lado: ${out.join(' + ')}${side > 0.01 ? ' (+${kgs(side)})' : ''}';
  }

  Future<void> _pickKg(WorkoutSet st) async {
    final p = AppScope.read(context).profile!; final info = exerciseByName(st.exercise); final vals = loadsFor(p, info);
    var v = roundDown(st.kg <= 0 ? (info?.equipment == 'Mancuernas' ? 20.0 : vals[vals.length ~/ 6]) : st.kg, p, 0.02, info) ?? vals.first;
    final eq = info?.equipment ?? 'Mancuernas'; final bar = eq == 'Barra EZ' ? 10.0 : eq == 'Barra hexagonal' ? 25.0 : p.barKg;
    final title = switch (eq) { 'Mancuernas' => 'Peso por mancuerna', 'Barra' || 'Barra EZ' || 'Barra hexagonal' => 'Peso total con barra', 'Multipower' => 'Discos en el multipower', 'Máquina' => 'Placas de la máquina', 'Polea' => 'Peso en la polea', 'Kettlebell' => 'Kettlebell', _ => info?.kind == 'asistido' ? 'Asistencia' : 'Lastre añadido' };
    final r = await showModalBottomSheet<double>(context: context, isScrollControlled: true, builder: (c) => StatefulBuilder(builder: (c, set) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(title, style: T.h2(c)), const SizedBox(height: 12),
      DumbbellDial(values: vals, value: v, maxKg: vals.last.clamp(10, 400).toDouble(), onChanged: (x) => set(() => v = x)),
      if (eq == 'Barra' || eq == 'Barra EZ' || eq == 'Barra hexagonal') Padding(padding: const EdgeInsets.only(top: 8), child: Text(plates(v, bar), style: T.b(c, 14))),
      const SizedBox(height: 14),
      Row(children: [Expanded(child: Btn('Sin peso', secondary: true, onTap: () => Navigator.pop(c, 0.0))), const SizedBox(width: 10), Expanded(flex: 2, child: Btn('Usar ${kgs(v)} kg', onTap: () => Navigator.pop(c, v)))]),
    ])))));
    if (r != null) { st.kg = r; _changed(); }
  }
  Future<void> _pickReps(WorkoutSet st) async {
    var v = st.reps <= 0 ? 8 : st.reps;
    final r = await showModalBottomSheet<int>(context: context, builder: (c) => StatefulBuilder(builder: (c, set) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('Repeticiones', style: T.h2(c)), const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [IconButton.filledTonal(onPressed: () => set(() => v = (v - 1).clamp(0, 50)), icon: const Icon(Icons.remove_rounded)), SizedBox(width: 110, child: Text('$v', textAlign: TextAlign.center, style: T.big(c, 56))), IconButton.filledTonal(onPressed: () => set(() => v = (v + 1).clamp(0, 50)), icon: const Icon(Icons.add_rounded))]),
      const SizedBox(height: 8), RepsPicker(value: v.clamp(1, 20), max: 20, onChanged: (x) => set(() => v = x)),
      const SizedBox(height: 14), SizedBox(width: double.infinity, child: Btn('Guardar', onTap: () => Navigator.pop(c, v))),
    ])))));
    if (r != null) { st.reps = r; _changed(); }
  }
  Future<void> _pickRir(WorkoutSet st) async {
    const opts = [(0, 'Al fallo: no podía hacer otra'), (1, 'Me quedaba 1'), (2, 'Me quedaban 2'), (3, 'Me quedaban 3'), (4, '4 o más: fácil')];
    final r = await showModalBottomSheet<int>(context: context, builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Repeticiones en reserva', style: T.h2(c)), const SizedBox(height: 4), Text('¿Cuántas más podrías haber hecho con buena técnica?', style: T.muted(c)), const SizedBox(height: 10),
      for (final (v, t) in opts) ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(backgroundColor: st.rir?.round() == v ? c.pal.ink : c.pal.track, child: Text('$v', style: TextStyle(color: st.rir?.round() == v ? c.pal.onInk : c.pal.text, fontWeight: FontWeight.w800))), title: Text(t), subtitle: Text('RPE ${10 - v}'), onTap: () => Navigator.pop(c, v)),
    ]))));
    if (r != null) { st.rir = r.toDouble(); st.rpe = (10 - r).toDouble(); _changed(); }
  }

  Future<void> _camera(int order) async {
    final s = AppScope.read(context); final sets = _setsOf(order);
    final st = sets.where((x) => !x.done && !x.warmup).firstOrNull ?? sets.where((x) => !x.warmup).lastOrNull;
    if (st == null) return;
    if (s.profile!.cameraAt == null) {
      final ok = await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: const Text('Usar la cámara'), content: const SingleChildScrollView(child: Text('La imagen se analiza en tu dispositivo para obtener 33 puntos del cuerpo y se descarta al instante: no se graba ni se envía.\n\nColoca el móvil estable, fuera de la zona de las mancuernas, y asegúrate de que no salen otras personas sin su permiso.')),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Ahora no')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Aceptar'))]));
      if (ok != true) return; s.profile!.cameraAt = nowIso(); await s.saveProfile(s.profile!);
    }
    if (!mounted) return;
    final re = _plan(st.exercise);
    final res = await Navigator.push<CameraSetResult>(context, MaterialPageRoute(fullscreenDialog: true, builder: (_) => CameraSetPage(exercise: st.exercise, kg: st.kg, targetReps: re == null ? (st.reps > 0 ? st.reps : 10) : targetReps(re.repMin, re.repMax), rirTarget: re?.rir ?? 1, profile: s.profile!)));
    if (res == null || !mounted) return;
    st.reps = res.reps; st.cam = res.analysis.toJson();
    // El RIR estimado por la velocidad solo se apunta si la estimación es fiable; si no, se mantiene el tuyo.
    if (res.analysis.rir != null && res.analysis.conf >= 0.4) { st.rir = res.analysis.rir!.round().toDouble().clamp(0, 5); st.rpe = res.analysis.rpe; }
    if (!st.done && res.reps > 0) { await _toggleDone(st); } else { _changed(); }
  }

  void _addSet(int order) { final l = _setsOf(order); final last = l.isEmpty ? null : l.last; setState(() => w.sets.add(WorkoutSet(workoutId: w.id, exercise: last?.exercise ?? '', exOrder: order, setOrder: (last?.setOrder ?? -1) + 1, kg: last?.kg ?? 0, reps: last?.reps ?? 8, rir: last?.rir))); _changed(); }
  Future<void> _addExercise() async { final ex = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ExerciseLibraryPage(pick: true))); if (ex == null || !mounted) return; AppScope.read(context).addExercise(w, ex); _changed(); }
  Future<void> _replace(int order) async { final ex = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ExerciseLibraryPage(pick: true))); if (ex == null) return; for (final s in _setsOf(order)) { s.exercise = ex; } _changed(); }

  Future<void> _finish() async {
    final s = AppScope.read(context);
    if (w.doneSets.isEmpty && !await confirm(context, 'Sin series hechas', 'No has marcado ninguna serie. ¿Terminar igualmente?', ok: 'Terminar', danger: false)) return;
    if (!mounted) return;
    var rpe = sessionRpe(w) ?? 7; final notes = TextEditingController(text: w.notes);
    final ok = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (c) => StatefulBuilder(builder: (c, set) => SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(c).bottom), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Terminar entreno', style: T.h2(c)), const SizedBox(height: 4),
      Text('${dur(w.minutes)} · ${w.doneSets.length} series · ${thousands(w.volume)} kg', style: T.muted(c)), const SizedBox(height: 16),
      Row(children: [Expanded(child: Text('¿Qué tan duro fue en conjunto?', style: T.b(c))), Text(n1(rpe, rpe % 1 == 0 ? 0 : 1), style: T.big(c, 28))]),
      Slider(value: rpe, min: 1, max: 10, divisions: 18, onChanged: (v) => set(() => rpe = v)),
      Text(_srpeWord(rpe), style: T.muted(c)), const SizedBox(height: 12),
      TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notas (opcional)')),
      const SizedBox(height: 14), SizedBox(width: double.infinity, child: Btn('Guardar entreno', icon: Icons.check_rounded, onTap: () => Navigator.pop(c, true))),
    ])))));
    if (ok != true || !mounted) return;
    await s.finishWorkout(srpe: rpe, notes: notes.text.trim());
    if (mounted) { Navigator.pop(context); toast(context, 'Entreno guardado · carga ${((rpe) * w.minutes.clamp(1, 180)).round()} UA'); }
  }
  String _srpeWord(double v) => v < 2 ? 'Muy, muy suave' : v < 3 ? 'Suave' : v < 4 ? 'Moderado' : v < 5 ? 'Algo duro' : v < 7 ? 'Duro' : v < 9 ? 'Muy duro' : 'Máximo';

  Future<void> _saveEdit() async {
    w.sets.removeWhere((s) => s.exercise.isEmpty);
    await AppScope.read(context).saveWorkout(w);
    if (mounted) { Navigator.pop(context); toast(context, 'Cambios guardados'); }
  }
  Future<void> _editMeta() async {
    final name = TextEditingController(text: w.name); var date = w.startedAt; var mins = w.minutes.clamp(1, 600);
    final ok = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (c) => StatefulBuilder(builder: (c, set) => SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(c).bottom), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Datos del entreno', style: T.h2(c)), const SizedBox(height: 12),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'Nombre')), const SizedBox(height: 12),
      Row(children: [
        Expanded(child: Btn('${dayShort(date)} ${date.year}', small: true, secondary: true, icon: Icons.event_rounded, onTap: () async { final d = await showDatePicker(context: c, initialDate: date, firstDate: DateTime(2015), lastDate: DateTime.now()); if (d != null) set(() => date = DateTime(d.year, d.month, d.day, date.hour, date.minute)); })),
        const SizedBox(width: 10),
        Expanded(child: Btn(hm(date), small: true, secondary: true, icon: Icons.schedule_rounded, onTap: () async { final t = await showTimePicker(context: c, initialTime: TimeOfDay.fromDateTime(date)); if (t != null) set(() => date = DateTime(date.year, date.month, date.day, t.hour, t.minute)); })),
      ]),
      const SizedBox(height: 12),
      Row(children: [Expanded(child: Text('Duración', style: T.b(c))), Text(dur(mins), style: T.b(c))]),
      Slider(value: mins.toDouble(), min: 5, max: 240, divisions: 47, onChanged: (v) => set(() => mins = v.round())),
      const SizedBox(height: 8), SizedBox(width: double.infinity, child: Btn('Aplicar', onTap: () => Navigator.pop(c, true))),
    ])))));
    if (ok == true) { setState(() { w.name = name.text.trim().isEmpty ? w.name : name.text.trim(); w.startedAt = date; w.endedAt = date.add(Duration(minutes: mins)); }); }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final pal = context.pal;
    final elapsed = DateTime.now().difference(w.startedAt);
    return Scaffold(body: GlassBackground(child: Stack(children: [Positioned.fill(child: SafeArea(bottom: false, child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(8, 4, 12, 4), child: Row(children: [
        IconButton(onPressed: () => Navigator.pop(context), icon: Icon(widget.editing ? Icons.close_rounded : Icons.keyboard_arrow_down_rounded), tooltip: widget.editing ? 'Cerrar sin guardar' : 'Minimizar'),
        Expanded(child: GestureDetector(onTap: widget.editing ? _editMeta : null, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(w.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.b(context, 17)),
          Text(widget.editing ? '${dayShort(w.startedAt)} ${w.startedAt.year} · ${hm(w.startedAt)} · ${dur(w.minutes)} · toca para cambiar' : '${elapsed.inMinutes}:${(elapsed.inSeconds % 60).toString().padLeft(2, '0')} · ${w.doneSets.length} series · ${thousands(w.volume)} kg', style: T.muted(context, 12.5)),
        ]))),
        if (!widget.editing) PopupMenuButton<String>(tooltip: 'Más', onSelected: (v) async { if (v == 'discard' && await confirm(context, 'Descartar entreno', 'Se borrarán las series de este entreno.', ok: 'Descartar')) { await s.discardWorkout(); if (context.mounted) Navigator.pop(context); } }, itemBuilder: (_) => const [PopupMenuItem(value: 'discard', child: Text('Descartar entreno'))]),
        Btn(widget.editing ? 'Guardar' : 'Terminar', small: true, onTap: widget.editing ? _saveEdit : _finish),
      ])),
      Expanded(child: ListView(padding: EdgeInsets.fromLTRB(12, 4, 12, 140 + MediaQuery.paddingOf(context).bottom), children: [
        if (!widget.editing && s.meso.deload) Padding(padding: const EdgeInsets.only(bottom: 10), child: Glass(child: Text('Semana de descarga: mitad de series y más margen. Hoy toca recuperar.', style: T.muted(context)))),
        for (final o in _orders) Padding(padding: const EdgeInsets.only(bottom: 12), child: _block(context, o)),
        Glass(onTap: _addExercise, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.add_rounded), const SizedBox(width: 8), Text('Añadir ejercicio', style: T.b(context))])),
        if (widget.editing) Padding(padding: const EdgeInsets.only(top: 18), child: TextButton.icon(onPressed: () async { if (await confirm(context, 'Borrar entreno', 'Se borrará este entreno de tu historial.')) { await s.deleteWorkout(widget.workout); if (context.mounted) { Navigator.pop(context); toast(context, 'Entreno borrado'); } } }, icon: Icon(Icons.delete_outline_rounded, color: pal.accent), label: Text('Borrar entreno', style: TextStyle(color: pal.accent, fontWeight: FontWeight.w800)))),
      ])),
    ]))),
      Positioned(left: 0, right: 0, bottom: 0, child: AnimatedSwitcher(duration: const Duration(milliseconds: 220), transitionBuilder: (c, a) => SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(a), child: c), child: restLeft > 0 ? _restBar(context) : const SizedBox.shrink())),
    ])));
  }

  Widget _restBar(BuildContext context) {
    final pal = context.pal;
    return SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 10), child: Glass(padding: const EdgeInsets.fromLTRB(16, 12, 10, 12), child: Row(children: [
      SizedBox(width: 44, height: 44, child: Stack(alignment: Alignment.center, children: [CircularProgressIndicator(value: restTotal == 0 ? 0 : restLeft / restTotal, strokeWidth: 4, backgroundColor: pal.track, color: pal.ink), const Icon(Icons.timer_outlined, size: 18)])),
      const SizedBox(width: 12),
      Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Descanso', style: T.muted(context, 12)), Text('${restLeft ~/ 60}:${(restLeft % 60).toString().padLeft(2, '0')}', style: T.big(context, 26))])),
      Pill('−15', onTap: () => setState(() => restLeft = (restLeft - 15).clamp(0, 900))), const SizedBox(width: 6),
      Pill('+15', onTap: () => setState(() { restLeft += 15; restTotal += 15; })), const SizedBox(width: 6),
      Pill('Saltar', selected: true, onTap: () => setState(() => restLeft = 0)),
    ]))));
  }

  Widget _block(BuildContext context, int order) {
    final sets = _setsOf(order); if (sets.isEmpty) return const SizedBox();
    final ex = sets.first.exercise; final info = exerciseByName(ex); final pal = context.pal; final s = AppScope.read(context);
    final re = _plan(ex); final rx = re == null || widget.editing ? null : s.prescriptionFor(re); final prev = _previous(ex);
    var n = 0;
    return Glass(padding: const EdgeInsets.fromLTRB(12, 12, 12, 10), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: GestureDetector(onTap: info == null ? null : () => _info(context, info, rx), child: Text(ex, style: T.b(context, 16)))),
        IconButton(tooltip: 'Serie con cámara', onPressed: () => _camera(order), icon: const Icon(Icons.videocam_rounded)),
        PopupMenuButton<String>(tooltip: 'Opciones', onSelected: (v) { if (v == 'info' && info != null) Navigator.push(context, MaterialPageRoute(builder: (_) => ExerciseDetailPage(name: ex))); if (v == 'rep') _replace(order); if (v == 'del') { setState(() => w.sets.removeWhere((x) => x.exOrder == order)); _changed(); } },
          itemBuilder: (_) => const [PopupMenuItem(value: 'info', child: Text('Ficha del ejercicio')), PopupMenuItem(value: 'rep', child: Text('Cambiar ejercicio')), PopupMenuItem(value: 'del', child: Text('Quitar ejercicio'))]),
      ]),
      if ((re?.superset ?? false) || _linkedFromPrev(order)) Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [Icon(Icons.link_rounded, size: 16, color: pal.ice), const SizedBox(width: 6), Text('Superserie', style: TextStyle(color: pal.ice, fontWeight: FontWeight.w800, fontSize: 12.5))])),
      if ((re?.notes ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(re!.notes, style: T.muted(context, 12.5).copyWith(fontStyle: FontStyle.italic))),
      if (rx != null) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('${rx.sets} × ${rx.repMin}–${rx.repMax} · dejar ${rx.rir} en reserva${rx.kg != null ? ' · ${kgs(rx.kg!)} kg' : ''}\n${rx.reason}', style: T.muted(context, 12))),
      Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
        SizedBox(width: 34, child: Text('#', style: T.label(context).copyWith(fontSize: 9.5))),
        Expanded(flex: 3, child: Text('ANTERIOR', style: T.label(context).copyWith(fontSize: 9.5))),
        Expanded(flex: 3, child: Text('KG', textAlign: TextAlign.center, style: T.label(context).copyWith(fontSize: 9.5))),
        Expanded(flex: 2, child: Text(info?.timed ?? false ? 'SEG' : 'REPS', textAlign: TextAlign.center, style: T.label(context).copyWith(fontSize: 9.5))),
        Expanded(flex: 2, child: Text('RIR', textAlign: TextAlign.center, style: T.label(context).copyWith(fontSize: 9.5))),
        const SizedBox(width: 44),
      ])),
      for (final st in sets) () {
        if (!st.warmup) n++; final label = st.label(n); final pv = !st.warmup && n - 1 < prev.length ? prev[n - 1] : null; final pr = _pr(st);
        return Dismissible(key: ValueKey(st.id), direction: DismissDirection.endToStart, onDismissed: (_) { setState(() => w.sets.remove(st)); _changed(); },
          background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 16), decoration: BoxDecoration(color: pal.accent, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.delete_outline_rounded, color: Colors.white)),
          child: AnimatedContainer(duration: const Duration(milliseconds: 200), margin: const EdgeInsets.symmetric(vertical: 2), padding: const EdgeInsets.symmetric(vertical: 4), decoration: BoxDecoration(color: st.done ? pal.ink.withValues(alpha: 0.09) : Colors.transparent, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              SizedBox(width: 34, child: Press(onTap: () => _setKind(st), semantics: 'Tipo de serie', child: Container(height: 32, alignment: Alignment.center, decoration: BoxDecoration(color: st.kind == 'normal' ? Colors.transparent : pal.track, borderRadius: BorderRadius.circular(9)),
                child: Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: st.warmup ? pal.muted : st.failure || st.drop ? pal.accent : pal.text))))),
              Expanded(flex: 3, child: Row(children: [Flexible(child: Text(pv == null ? '—' : pv.kg <= 0 ? '${pv.reps}' : '${kgs(pv.kg)} × ${pv.reps}', maxLines: 1, overflow: TextOverflow.ellipsis, style: T.muted(context, 12.5))), if (pr != null) Padding(padding: const EdgeInsets.only(left: 4), child: Tooltip(message: 'Récord: $pr', child: Icon(Icons.emoji_events_rounded, size: 15, color: pal.accent)))])),
              Expanded(flex: 3, child: _cell(context, info?.usesLoad ?? true ? (st.kg <= 0 ? (info?.kind == 'peso' || info == null ? '—' : 'PC') : '${info?.kind == 'asistido' ? '−' : info?.kind == 'lastre' ? '+' : ''}${kgs(st.kg)}') : 'PC', info?.usesLoad ?? true ? () => _pickKg(st) : null)),
              Expanded(flex: 2, child: _cell(context, st.reps <= 0 ? '—' : '${st.reps}${info?.timed ?? false ? ' s' : ''}', () => _pickReps(st), cam: st.cam != null)),
              Expanded(flex: 2, child: _cell(context, st.warmup ? '' : st.rir == null ? '—' : '${st.rir!.round()}', st.warmup ? null : () => _pickRir(st))),
              SizedBox(width: 44, child: Press(onTap: () => _toggleDone(st), semantics: st.done ? 'Desmarcar serie' : 'Marcar serie hecha', child: AnimatedContainer(duration: const Duration(milliseconds: 180), width: 36, height: 36, margin: const EdgeInsets.only(left: 6),
                decoration: BoxDecoration(color: st.done ? pal.ink : pal.track, borderRadius: BorderRadius.circular(11)), child: Icon(Icons.check_rounded, size: 20, color: st.done ? pal.onInk : pal.dim)))),
            ])));
      }(),
      if (sets.any((x) => x.cam != null)) Padding(padding: const EdgeInsets.only(top: 4), child: Wrap(spacing: 6, runSpacing: 6, children: [for (final st in sets.where((x) => x.cam != null)) Pill('Cámara · ${st.reps} reps${st.cam!['vl'] != null ? ' · −${((st.cam!['vl'] as num) * 100).round()} %' : ''}', icon: Icons.videocam_outlined, onTap: () => _openCam(st))])),
      const SizedBox(height: 4),
      Row(children: [
        TextButton.icon(onPressed: () => _addSet(order), icon: const Icon(Icons.add_rounded, size: 18), label: const Text('Añadir serie')),
        const Spacer(),
        TextButton.icon(onPressed: () => _camera(order), icon: const Icon(Icons.videocam_outlined, size: 18), label: const Text('Con cámara')),
      ]),
    ]));
  }

  void _openCam(WorkoutSet st) {
    final c = st.cam!; final reps = [for (final r in (c['reps'] as List? ?? const [])) RepInfo.fromJson((r as Map).cast<String, dynamic>())];
    final a = SetAnalysis(n: (c['n'] as num?)?.toInt() ?? reps.length, vl: (c['vl'] as num?)?.toDouble(), rir: (c['rir'] as num?)?.toDouble(), rirLo: ((c['rir'] as num?)?.toDouble() ?? 0) - 1, rirHi: ((c['rir'] as num?)?.toDouble() ?? 0) + 1, conf: (c['conf'] as num?)?.toDouble() ?? 0, notes: ((c['notas'] as List?) ?? const []).cast<String>(), reps: reps);
    Navigator.push(context, MaterialPageRoute(builder: (_) => SetResultPage(exercise: st.exercise, kg: st.kg, analysis: a, readOnly: true)));
  }

  Widget _cell(BuildContext context, String v, VoidCallback? onTap, {bool cam = false}) => Press(onTap: onTap, child: Container(height: 38, margin: const EdgeInsets.symmetric(horizontal: 3), alignment: Alignment.center,
    decoration: BoxDecoration(color: onTap == null ? Colors.transparent : context.pal.track, borderRadius: BorderRadius.circular(10)),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text(v, style: T.b(context, 15)), if (cam) Padding(padding: const EdgeInsets.only(left: 3), child: Icon(Icons.videocam, size: 12, color: context.pal.muted))])));

  void _info(BuildContext context, Exercise e, Prescription? rx) => showModalBottomSheet(context: context, isScrollControlled: true, builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(e.name, style: T.h2(c)), const SizedBox(height: 4), Text('${e.group}${e.secondary.isEmpty ? '' : ' · ${e.secondary}'} · ${e.bench}', style: T.muted(c)), const SizedBox(height: 12),
    Text('Por qué', style: T.b(c)), Text(e.why, style: T.body(c)), const SizedBox(height: 10),
    Text('Técnica', style: T.b(c)), Text(e.technique, style: T.body(c)),
    if (rx != null) ...[const SizedBox(height: 10), Text('Hoy', style: T.b(c)), Text(rx.reason, style: T.body(c)), if (rx.warmups.isNotEmpty) Text('Calentamiento: ${rx.warmups.map((w) => '${kgs(w.kg)}×${w.reps}').join(' · ')}', style: T.muted(c))],
  ]))));
}

