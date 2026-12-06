// Tu equipo: qué tienes (para filtrar la biblioteca y elegir los mejores ejercicios) y los saltos de carga.
import 'package:material_ui/material_ui.dart';
import '../../data/library.dart';
import '../../data/models.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/dumbbell.dart';
import '../widgets/glass.dart';

class EquipmentEditor extends StatelessWidget {
  final Profile p; final VoidCallback onChanged;
  const EquipmentEditor({super.key, required this.p, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final has = p.equipment.toSet();
    void toggle(String e) { has.contains(e) ? p.equipment.remove(e) : p.equipment.add(e); onChanged(); }
    Widget stepper(String label, double v, double step, double min, double max, ValueChanged<double> on) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
      Expanded(child: Text(label, style: T.b(context, 14))),
      IconButton(onPressed: () { on((v - step).clamp(min, max)); onChanged(); }, icon: const Icon(Icons.remove_circle_outline_rounded)),
      SizedBox(width: 64, child: Text('${kgs(v)} kg', textAlign: TextAlign.center, style: T.b(context, 15))),
      IconButton(onPressed: () { on((v + step).clamp(min, max)); onChanged(); }, icon: const Icon(Icons.add_circle_outline_rounded)),
    ]));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, runSpacing: 8, children: [for (final e in equipmentPresets.entries) Pill(e.key, selected: has.length == e.value.toSet().length && has.containsAll(e.value), onTap: () { p.equipment = [...e.value]; onChanged(); })]),
      const SizedBox(height: 16),
      Text('O elige pieza a pieza', style: T.muted(context, 12.5)), const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final e in equipmentList) Pill(e, selected: has.contains(e), icon: has.contains(e) ? Icons.check_rounded : null, onTap: () => toggle(e))]),
      if (has.contains('Barra') || has.contains('Multipower') || has.contains('Máquina') || has.contains('Polea')) ...[
        const SizedBox(height: 18), Text('Saltos de carga', style: T.b(context)), const SizedBox(height: 4),
        if (has.contains('Barra')) stepper('Peso de la barra', p.barKg, 5, 5, 25, (v) => p.barKg = v),
        if (has.contains('Barra') || has.contains('Multipower')) stepper('Salto de la barra (total)', p.barIncrement, 0.5, 0.5, 10, (v) => p.barIncrement = v),
        if (has.contains('Máquina')) stepper('Placa de las máquinas', p.machineIncrement, 0.5, 1, 10, (v) => p.machineIncrement = v),
        if (has.contains('Polea')) stepper('Placa de las poleas', p.cableIncrement, 0.5, 0.5, 10, (v) => p.cableIncrement = v),
      ],
    ]);
  }
}

class EquipmentPage extends StatefulWidget {
  const EquipmentPage({super.key});
  @override
  State<EquipmentPage> createState() => _EquipmentPageState();
}
class _EquipmentPageState extends State<EquipmentPage> {
  late final Profile p = Profile.fromMap(AppScope.read(context).profile!.toMap());
  @override
  Widget build(BuildContext context) => Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(8, 4, 16, 0), child: Row(children: [IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded), tooltip: 'Cerrar'), Expanded(child: Text('Mi equipo', style: T.h2(context)))])),
    Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
      Text('La biblioteca, el plan y las cargas se adaptan a lo que tienes.', style: T.muted(context, 13.5)), const SizedBox(height: 14),
      Glass(child: EquipmentEditor(p: p, onChanged: () => setState(() {}))),
      if (p.equipment.contains('Mancuernas')) ...[const SizedBox(height: 12), Glass(child: DumbbellSetup(inc: p.dbIncrement, min: p.dbMin, max: p.dbMax, onChanged: (i, mn, mx) => setState(() { p.dbIncrement = i; p.dbMin = mn; p.dbMax = mx; })))],
    ])),
    Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Row(children: [
      Expanded(child: Btn('Guardar', secondary: true, onTap: () async { await AppScope.read(context).saveProfile(p); if (context.mounted) Navigator.pop(context); })),
      const SizedBox(width: 10),
      Expanded(child: Btn('Guardar y rehacer plan', icon: Icons.auto_awesome_rounded, onTap: () async {
        final s = AppScope.read(context); await s.saveProfile(p);
        if (!context.mounted) return;
        if (await confirm(context, 'Rehacer el plan', 'Tus rutinas se regenerarán con los mejores ejercicios para tu equipo. El historial no cambia.', ok: 'Rehacer', danger: false)) { await s.regeneratePlan(); if (context.mounted) { Navigator.pop(context); toast(context, 'Plan actualizado con tu equipo'); } }
      })),
    ])),
  ]))));
}
