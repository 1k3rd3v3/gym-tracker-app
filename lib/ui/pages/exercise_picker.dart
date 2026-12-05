// Buscador de ejercicios con filtro por músculo y la explicación de por qué funciona y cómo hacerlo.
import 'package:material_ui/material_ui.dart';
import '../../data/library.dart';
import '../theme.dart';
import '../widgets/glass.dart';

class ExercisePicker extends StatefulWidget {
  const ExercisePicker({super.key});
  @override
  State<ExercisePicker> createState() => _ExercisePickerState();
}
class _ExercisePickerState extends State<ExercisePicker> {
  String q = '', group = '';
  String _norm(String s) => s.toLowerCase().replaceAll(RegExp('[áà]'), 'a').replaceAll(RegExp('[éè]'), 'e').replaceAll(RegExp('[íì]'), 'i').replaceAll(RegExp('[óò]'), 'o').replaceAll(RegExp('[úùü]'), 'u');
  @override
  Widget build(BuildContext context) {
    final list = library.where((e) => (group.isEmpty || e.group == group || e.secondaryGroups.contains(group)) && (q.isEmpty || _norm('${e.name} ${e.group} ${e.secondary}').contains(_norm(q)))).toList()
      ..sort((a, b) => (b.group == group ? 1 : 0) - (a.group == group ? 1 : 0) != 0 ? (b.group == group ? 1 : 0) - (a.group == group ? 1 : 0) : b.hypertrophy - a.hypertrophy);
    return Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(8, 4, 16, 0), child: Row(children: [IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Volver'), Expanded(child: Text('Ejercicios', style: T.h2(context)))])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: TextField(autofocus: false, onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Buscar'))),
      SizedBox(height: 46, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        Padding(padding: const EdgeInsets.only(right: 8), child: Pill('Todos', selected: group.isEmpty, onTap: () => setState(() => group = ''))),
        for (final g in muscleGroups) Padding(padding: const EdgeInsets.only(right: 8), child: Pill(g, selected: group == g, onTap: () => setState(() => group = g))),
      ])),
      Expanded(child: ListView.builder(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), itemCount: list.length, itemBuilder: (c, i) {
        final e = list[i];
        return Padding(padding: const EdgeInsets.only(bottom: 10), child: Glass(onTap: () => Navigator.pop(context, e.name), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(e.name, style: T.b(context, 15))), for (var k = 0; k < 5; k++) Icon(Icons.circle, size: 7, color: k < e.hypertrophy ? context.pal.ink : context.pal.track)]),
          const SizedBox(height: 3),
          Text('${e.group}${e.secondary.isEmpty ? '' : ' · ${e.secondary}'} · ${e.bench} · ${e.reps} reps', style: T.muted(context, 12.5)),
          const SizedBox(height: 6), Text(e.why, style: T.body(context).copyWith(fontSize: 13)),
          const SizedBox(height: 4), Text('Técnica: ${e.technique}', style: T.muted(context, 12.5)),
        ])));
      })),
    ]))));
  }
}
