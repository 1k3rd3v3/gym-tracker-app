// Biblioteca de ejercicios: búsqueda, filtros (músculo, equipo, categoría, solo mi equipo), orden por
// estrellas, los mejores de cada músculo según la evidencia, ficha detallada y ejercicios propios.
import 'package:material_ui/material_ui.dart';
import '../../data/library.dart';
import '../../data/models.dart';
import '../../science/training.dart';
import '../../vision/motion.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/glass.dart';

String _norm(String s) => s.toLowerCase().replaceAll(RegExp('[áà]'), 'a').replaceAll(RegExp('[éè]'), 'e').replaceAll(RegExp('[íì]'), 'i').replaceAll(RegExp('[óò]'), 'o').replaceAll(RegExp('[úùü]'), 'u');

/// Estrellas (con medias) en el color del texto; compactas.
class Stars extends StatelessWidget {
  final double value; final double size; final Color? color;
  const Stars(this.value, {super.key, this.size = 13, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color ?? context.pal.text;
    return Semantics(label: '${value.toStringAsFixed(1)} de 5 estrellas', child: Row(mainAxisSize: MainAxisSize.min, children: [for (var i = 1; i <= 5; i++)
      Icon(value >= i ? Icons.star_rounded : value >= i - 0.5 ? Icons.star_half_rounded : Icons.star_outline_rounded, size: size, color: value >= i - 0.5 ? c : context.pal.dim.withValues(alpha: 0.5))]));
  }
}

class ExerciseLibraryPage extends StatefulWidget {
  /// En modo selección, tocar un ejercicio lo devuelve.
  final bool pick; final String? initialGroup;
  const ExerciseLibraryPage({super.key, this.pick = false, this.initialGroup});
  @override
  State<ExerciseLibraryPage> createState() => _ExerciseLibraryPageState();
}

class _ExerciseLibraryPageState extends State<ExerciseLibraryPage> {
  String q = ''; late String group = widget.initialGroup ?? ''; String equip = ''; String cat = ''; bool mine = true; String order = 'best';
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final p = s.profile!; final gear = p.gear;
    final used = <String, int>{}; for (final o in s.flat) { used[o.exercise] = (used[o.exercise] ?? 0) + 1; }
    final nq = _norm(q);
    var list = library.where((e) =>
      (group.isEmpty || e.group == group || e.secondaryGroups.map(groupOf).contains(group)) &&
      (equip.isEmpty || e.equipment == equip) && (!mine || gear.contains(e.equipment)) &&
      (cat.isEmpty || (cat == 'Compuesto' ? e.compound : cat == 'Aislamiento' ? !e.compound && !e.timed : e.timed)) &&
      (nq.isEmpty || _norm('${e.name} ${e.group} ${e.target} ${e.equipment} ${e.secondary} ${patternLabels[e.pattern] ?? ''}').contains(nq))).toList();
    int primaryFirst(e) => group.isEmpty || e.group == group ? 0 : 1;
    list.sort((a, b) {
      final g = primaryFirst(a) - primaryFirst(b); if (g != 0) return g;
      return switch (order) { 'az' => a.name.compareTo(b.name), 'used' => (used[b.name] ?? 0).compareTo(used[a.name] ?? 0), _ => b.score.compareTo(a.score) };
    });
    final best = group.isEmpty ? const <Exercise>[] : bestFor(group, gear, n: 3);
    return Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 0), child: Row(children: [
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Volver'),
        Expanded(child: Text(widget.pick ? 'Añadir ejercicio' : 'Biblioteca', style: T.h2(context))),
        TextButton.icon(onPressed: () async { final e = await Navigator.push<Exercise>(context, MaterialPageRoute(builder: (_) => CustomExerciseEditor(group: group.isEmpty ? 'Pecho' : group))); if (e != null && widget.pick && context.mounted) Navigator.pop(context, e.name); }, icon: const Icon(Icons.add_rounded, size: 18), label: const Text('Crear')),
      ])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 6), child: TextField(onChanged: (v) => setState(() => q = v), decoration: InputDecoration(prefixIcon: const Icon(Icons.search_rounded), hintText: 'Buscar entre ${library.length} ejercicios'))),
      SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        _chip('Todos', group.isEmpty, () => setState(() => group = '')),
        for (final g in muscleGroups) _chip(g, group == g, () => setState(() => group = group == g ? '' : g)),
        _chip('Cardio', group == 'Cardio', () => setState(() => group = group == 'Cardio' ? '' : 'Cardio')),
      ])),
      SizedBox(height: 44, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        _chip(mine ? 'Mi equipo' : 'Todo el equipo', mine, () => setState(() => mine = !mine), icon: Icons.fitness_center_rounded),
        _menu('Equipo', equip, equipmentList, (v) => setState(() => equip = v)),
        _menu('Tipo', cat, const ['Compuesto', 'Aislamiento', 'Por tiempo'], (v) => setState(() => cat = v)),
        _menu('Orden', {'best': 'Mejores', 'az': 'A–Z', 'used': 'Más usados'}[order]!, const ['Mejores', 'A–Z', 'Más usados'], (v) => setState(() => order = {'Mejores': 'best', 'A–Z': 'az', 'Más usados': 'used'}[v] ?? 'best'), always: true),
      ])),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
        if (best.isNotEmpty && q.isEmpty) ...[
          Padding(padding: const EdgeInsets.fromLTRB(4, 6, 4, 8), child: Text('Los mejores para ${group.toLowerCase()} con tu equipo', style: T.label(context))),
          Glass(hero: true, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), child: Column(children: [for (var i = 0; i < best.length; i++) _row(context, best[i], used[best[i].name] ?? 0, onHero: true, divider: i > 0)])),
          const SizedBox(height: 14),
        ],
        Padding(padding: const EdgeInsets.fromLTRB(4, 4, 4, 8), child: Text('${list.length} ejercicios', style: T.muted(context, 12.5))),
        Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4), child: list.isEmpty
          ? Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Text(mine ? 'Nada con tu equipo. Prueba «Todo el equipo» o crea el ejercicio.' : 'Sin resultados.', style: T.muted(context)))
          : Column(children: [for (var i = 0; i < list.length; i++) _row(context, list[i], used[list[i].name] ?? 0, divider: i > 0)])),
        const SizedBox(height: 10),
        Text('Las estrellas valoran la eficiencia para ganar músculo: estímulo, carga estirado, estabilidad, progresión, articulaciones, fatiga y técnica.', style: T.muted(context, 11.5)),
      ])),
    ]))));
  }

  Widget _chip(String t, bool sel, VoidCallback f, {IconData? icon}) => Padding(padding: const EdgeInsets.only(right: 8), child: Pill(t, selected: sel, icon: icon, onTap: f));
  Widget _menu(String label, String value, List<String> opts, ValueChanged<String> on, {bool always = false}) => Padding(padding: const EdgeInsets.only(right: 8), child: PopupMenuButton<String>(
    onSelected: (v) => on(v == 'Todos' ? '' : v), itemBuilder: (_) => [if (!always) const PopupMenuItem(value: 'Todos', child: Text('Todos')), for (final o in opts) PopupMenuItem(value: o, child: Text(o))],
    child: IgnorePointer(child: Pill(value.isEmpty ? label : value, selected: value.isNotEmpty && !always, icon: Icons.expand_more_rounded))));

  Widget _row(BuildContext context, Exercise e, int uses, {bool onHero = false, bool divider = false}) {
    final fg = onHero ? Colors.white : context.pal.text; final mu = onHero ? Colors.white60 : context.pal.muted;
    return InkWell(onTap: () { if (widget.pick) { Navigator.pop(context, e.name); } else { Navigator.push(context, MaterialPageRoute(builder: (_) => ExerciseDetailPage(name: e.name))); } },
      child: Container(padding: const EdgeInsets.symmetric(vertical: 11), decoration: BoxDecoration(border: divider ? Border(top: BorderSide(color: onHero ? const Color(0x14FFFFFF) : context.pal.track)) : null), child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.name, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: fg)),
          const SizedBox(height: 2),
          Text('${e.equipment} · ${e.target.isEmpty ? e.group : e.target}${uses > 0 ? ' · $uses series' : ''}${e.custom ? ' · propio' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: mu)),
        ])),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Stars(e.stars, color: fg), const SizedBox(height: 3), Text('#${e.rankInMuscle} en ${e.group.toLowerCase()}', style: TextStyle(fontSize: 11, color: mu))]),
        if (widget.pick) IconButton(visualDensity: VisualDensity.compact, tooltip: 'Ficha', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ExerciseDetailPage(name: e.name))), icon: Icon(Icons.info_outline_rounded, size: 20, color: mu)),
      ])));
  }
}

/// Ficha del ejercicio: estrellas, puntuaciones explicadas, músculos, alternativas y tu historial.
class ExerciseDetailPage extends StatelessWidget {
  final String name;
  const ExerciseDetailPage({super.key, required this.name});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final e = exerciseByName(name); final pal = context.pal;
    if (e == null) return const Scaffold(body: Center(child: Text('Ejercicio no encontrado')));
    final sets = s.flat.where((o) => o.exercise == name).toList();
    final k = strength(name, s.flat);
    final heaviest = sets.isEmpty ? null : sets.reduce((a, b) => b.kg > a.kg || (b.kg == a.kg && b.reps > a.reps) ? b : a);
    final bestE = sets.isEmpty ? null : sets.reduce((a, b) => b.e > a.e ? b : a);
    final bestVol = sets.isEmpty ? null : sets.reduce((a, b) => b.kg * b.reps > a.kg * a.reps ? b : a);
    final alts = library.where((x) => x.name != e.name && x.group == e.group && (x.pattern == e.pattern || x.target == e.target) && s.profile!.gear.contains(x.equipment)).toList()..sort((a, b) => b.score.compareTo(a.score));
    final cam = motions.containsKey(e.pattern);
    Widget bar(String label, int v, String hint, {bool inverse = false}) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
      SizedBox(width: 104, child: Text(label, style: T.b(context, 13))),
      Expanded(child: Row(children: [for (var i = 1; i <= 5; i++) Expanded(child: Container(height: 8, margin: const EdgeInsets.symmetric(horizontal: 1.5), decoration: BoxDecoration(color: i <= v ? (inverse ? pal.muted : pal.ink) : pal.track, borderRadius: BorderRadius.circular(9))))])),
      SizedBox(width: 92, child: Text(hint, textAlign: TextAlign.right, style: T.muted(context, 11))),
    ]));
    return Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 0), child: Row(children: [
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Volver'),
        const Spacer(),
        if (e.custom) IconButton(tooltip: 'Borrar ejercicio propio', onPressed: () async { if (await confirm(context, 'Borrar ejercicio', 'Tu historial con él se conserva.')) { await s.deleteCustomExercise(e.name); if (context.mounted) Navigator.pop(context); } }, icon: const Icon(Icons.delete_outline_rounded)),
      ])),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 28), children: [
        Text(e.name, style: T.h1(context).copyWith(fontSize: 26)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [Pill(e.equipment, icon: Icons.fitness_center_rounded), Pill(e.target.isEmpty ? e.group : e.target), Pill(e.compound ? 'Compuesto' : e.timed ? 'Por tiempo' : 'Aislamiento'), if (cam) const Pill('Cámara', icon: Icons.videocam_outlined)]),
        const SizedBox(height: 14),
        Glass(hero: true, child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('VALORACIÓN', style: TextStyle(color: Colors.white60, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.9)), const SizedBox(height: 6),
            Stars(e.stars, size: 22, color: Colors.white), const SizedBox(height: 6),
            Text('Puesto ${e.rankInMuscle} de ${e.countInMuscle} en ${e.group.toLowerCase()}', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
            Text('Puntuación ${n1(e.score, 2)} / 5', style: const TextStyle(color: Colors.white54, fontSize: 12.5)),
          ])),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(e.target.isEmpty ? e.group : e.target, textAlign: TextAlign.right, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            if (e.secondary.isNotEmpty) Text(e.secondary, textAlign: TextAlign.right, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ]),
        ])),
        const SectionTitle('Por qué y cómo'),
        Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.why, style: T.body(context)), const SizedBox(height: 10),
          Text('Técnica', style: T.b(context, 13.5)), const SizedBox(height: 2), Text(e.technique, style: T.muted(context, 13.5)),
          const SizedBox(height: 10),
          Text('Músculos: ${e.target.isEmpty ? e.group : e.target}${e.secondary.isEmpty ? '' : ' · también ${e.secondary.toLowerCase()}'} · ${e.reps} reps', style: T.muted(context, 12.5)),
        ])),
        const SectionTitle('Puntuaciones'),
        Glass(child: Column(children: [
          bar('Estímulo', e.hypertrophy, 'tensión al músculo'), bar('Estirado', e.stretch, 'carga en largo'), bar('Estabilidad', e.stability, 'esfuerzo útil'),
          bar('Progresión', e.progression, 'subir carga'), bar('Articular', e.joints, 'amable'), bar('Fatiga', e.fatigue, 'coste (menos mejor)', inverse: true), bar('Técnica', e.skill, 'dificultad', inverse: true),
        ])),
        if (sets.isNotEmpty) ...[
          const SectionTitle('Tus récords'),
          Row(children: [
            Expanded(child: StatTile(label: 'Más peso', value: '${kgs(heaviest!.kg)} kg', sub: '× ${heaviest.reps}')), const SizedBox(width: 10),
            Expanded(child: StatTile(label: '1RM estimado', value: '${n1(bestE!.e)} kg', sub: '${kgs(bestE.kg)} × ${bestE.reps}')), const SizedBox(width: 10),
            Expanded(child: StatTile(label: 'Mejor serie', value: thousands(bestVol!.kg * bestVol.reps), sub: '${kgs(bestVol.kg)} × ${bestVol.reps}')),
          ]),
          if (k != null && k.series.length >= 2) ...[const SizedBox(height: 12), Glass(padding: const EdgeInsets.fromLTRB(8, 16, 16, 10), child: TrendChart(x: [for (final x in k.series) parseDay(x.day)], raw: [for (final x in k.series) x.z], trend: [for (final x in k.series) x.level], fmt: (v) => n1(v, 0)))],
        ],
        if (alts.isNotEmpty) ...[
          const SectionTitle('Alternativas con tu equipo'),
          Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4), child: Column(children: [for (var i = 0; i < alts.length && i < 5; i++) InkWell(onTap: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ExerciseDetailPage(name: alts[i].name))),
            child: Container(padding: const EdgeInsets.symmetric(vertical: 11), decoration: BoxDecoration(border: i > 0 ? Border(top: BorderSide(color: pal.track)) : null), child: Row(children: [
              Expanded(child: Text(alts[i].name, style: T.b(context, 14))), Stars(alts[i].stars), const SizedBox(width: 4), Icon(Icons.chevron_right_rounded, color: pal.dim)])))])),
        ],
      ])),
    ]))));
  }
}

/// Crear un ejercicio propio (aparece en la biblioteca y se sincroniza).
class CustomExerciseEditor extends StatefulWidget {
  final String group;
  const CustomExerciseEditor({super.key, required this.group});
  @override
  State<CustomExerciseEditor> createState() => _CustomExerciseEditorState();
}
class _CustomExerciseEditorState extends State<CustomExerciseEditor> {
  final name = TextEditingController(); late String group = widget.group; String equip = 'Máquina', kind = 'peso'; bool compound = false;
  @override
  Widget build(BuildContext context) => Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(8, 4, 8, 0), child: Row(children: [IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded), tooltip: 'Cerrar'), Expanded(child: Text('Nuevo ejercicio', style: T.h2(context)))])),
    Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
      TextField(controller: name, autofocus: true, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Nombre')),
      const SectionTitle('Músculo principal'),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final g in muscleGroups) Pill(g, selected: g == group, onTap: () => setState(() => group = g))]),
      const SectionTitle('Equipo'),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final g in equipmentList) Pill(g, selected: g == equip, onTap: () => setState(() => equip = g))]),
      const SectionTitle('Registro'),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final (k, l) in const [('peso', 'Peso y reps'), ('corporal', 'Solo reps'), ('lastre', 'Reps + lastre'), ('asistido', 'Asistido'), ('tiempo', 'Tiempo')]) Pill(l, selected: k == kind, onTap: () => setState(() => kind = k))]),
      const SizedBox(height: 14),
      Row(children: [Expanded(child: Text('Ejercicio compuesto (varias articulaciones)', style: T.b(context, 14))), Switch(value: compound, onChanged: (v) => setState(() => compound = v))]),
    ])),
    Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: SizedBox(width: double.infinity, child: Btn('Guardar', icon: Icons.check_rounded, onTap: () async {
      final n = name.text.trim(); if (n.isEmpty) return;
      if (exerciseByName(n) != null && !(exerciseByName(n)!.custom)) { toast(context, 'Ya existe un ejercicio con ese nombre'); return; }
      final e = Exercise(n, group, '', compound, 'Sin banco', equip == 'Mancuernas' ? 2 : 0, compound ? '6-12' : '10-15', 3, 3, 'Ejercicio creado por ti.', '', 'other', equipment: equip, target: group, kind: kind, custom: true);
      await AppScope.read(context).saveCustomExercise(e); if (context.mounted) Navigator.pop(context, e);
    }))),
  ]))));
}
