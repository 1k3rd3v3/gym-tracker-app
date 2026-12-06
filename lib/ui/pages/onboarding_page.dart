// Primer arranque: consentimiento, tu perfil, tus mancuernas (interactivas), tu mejor serie de press, tus días
// y la división del entrenamiento con sus pros y contras.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/models.dart';
import '../../legal/legal_texts.dart';
import '../../science/splits.dart';
import '../../science/training.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/dumbbell.dart';
import '../widgets/glass.dart';
import 'equipment_page.dart';
import 'legal_page.dart';
import 'split_picker.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final pc = PageController();
  int step = 0;
  final p = Profile(birthYear: DateTime.now().year - 28, weightKg: 75, benchKg: 26, benchReps: 8);
  bool okTerms = false, okHealth = false, okAge = false, knowsBench = true;
  String split = 'ul4';
  final name = TextEditingController();
  static const steps = 6;

  bool get canNext => true;
  void go(int d) {
    FocusScope.of(context).unfocus();
    final n = (step + d).clamp(0, steps - 1);
    if (n == 4 && d > 0) split = recommendedSplit(p.level, p.days.length);
    setState(() => step = n);
    pc.animateToPage(n, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }
  Future<void> finish() async {
    p.name = name.text.trim(); p.termsAt = nowIso(); p.createdAt = nowIso();
    if (!knowsBench) { p.benchKg = null; p.benchReps = null; }
    HapticFeedback.mediumImpact();
    await AppScope.read(context).completeOnboarding(p, splitById(split));
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Scaffold(body: GlassBackground(child: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 6), child: Row(children: [
        if (step > 0) IconButton(onPressed: () => go(-1), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Atrás') else const SizedBox(width: 48),
        Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 0; i < steps; i++) AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.symmetric(horizontal: 3), width: i == step ? 22 : 7, height: 7, decoration: BoxDecoration(color: i <= step ? pal.ink : pal.track, borderRadius: BorderRadius.circular(9)))])),
        const SizedBox(width: 48),
      ])),
      Expanded(child: PageView(controller: pc, physics: const NeverScrollableScrollPhysics(), children: [_welcome(), _you(), _dumbbells(), _bench(), _days(), _summary()])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 14), child: SizedBox(width: double.infinity, child: Btn(step == steps - 1 ? 'Crear mi plan' : step == 0 ? 'Empezar' : 'Siguiente', icon: step == steps - 1 ? Icons.check_rounded : Icons.arrow_forward_rounded, onTap: canNext ? (step == steps - 1 ? finish : () => go(1)) : null))),
    ]))))));
  }

  Widget _page(String title, String sub, List<Widget> children) => ListView(padding: const EdgeInsets.fromLTRB(20, 10, 20, 20), children: [
    Rise(child: Text(title, style: T.h1(context))), const SizedBox(height: 8), Rise(index: 1, child: Text(sub, style: T.muted(context, 15))), const SizedBox(height: 20),
    for (var i = 0; i < children.length; i++) Rise(index: i + 2, child: children[i]),
  ]);

  Widget _check(bool v, ValueChanged<bool> on, Widget label) => Press(onTap: () => on(!v), child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    AnimatedContainer(duration: const Duration(milliseconds: 160), width: 26, height: 26, margin: const EdgeInsets.only(right: 12), decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: v ? context.pal.ink : Colors.transparent, border: Border.all(color: v ? context.pal.ink : context.pal.muted, width: 2)), child: v ? Icon(Icons.check_rounded, size: 18, color: context.pal.onInk) : null),
    Expanded(child: label),
  ])));

  Widget _link(String text, LegalDoc d) => GestureDetector(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LegalPage(doc: d))), child: Text(text, style: T.body(context).copyWith(decoration: TextDecoration.underline, fontWeight: FontWeight.w700)));

  Widget _welcome() => _page('TechLift', 'Entrena como un avanzado desde el primer día: el plan se adapta a ti y la cámara cuenta y corrige tus repeticiones.', [
    Glass(child: Column(children: [
      _feat(Icons.auto_graph_rounded, 'Plan basado en la ciencia', 'Cargas, volumen y descargas calculados para tu nivel con literatura reciente.'),
      _feat(Icons.accessibility_new_rounded, 'Visión artificial', 'Cuenta solo las repeticiones reales, mide la velocidad y te dice cuándo parar.'),
      _feat(Icons.lock_outline_rounded, 'Tus datos, en tu dispositivo', 'Sin cuentas, sin servidores y sin anuncios. Las imágenes nunca se guardan.'),
    ])),
    const SizedBox(height: 18),
    const SizedBox(height: 6),
    Text.rich(TextSpan(style: T.muted(context, 12.5), children: [
      const TextSpan(text: 'Al continuar aceptas los '),
      WidgetSpan(alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic, child: _link('Términos', terms)), const TextSpan(text: ', la '),
      WidgetSpan(alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic, child: _link('Privacidad', privacy)), const TextSpan(text: ' y el '),
      WidgetSpan(alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic, child: _link('Aviso de salud', health)), const TextSpan(text: '. Tus datos se quedan en tu dispositivo.'),
    ])),
  ]);
  Widget _feat(IconData i, String t, String s) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(width: 42, height: 42, decoration: BoxDecoration(color: context.pal.track, borderRadius: BorderRadius.circular(14)), child: Icon(i)), const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: T.b(context)), const SizedBox(height: 2), Text(s, style: T.muted(context))])),
  ]));

  Widget _you() {
    final l = p.level;
    return _page('Sobre ti', 'Con esto ajusto el volumen, el esfuerzo, los descansos y las medidas de la cámara.', [
      TextField(controller: name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Nombre o apodo (opcional)')),
      const SizedBox(height: 16),
      Row(children: [Pill('Hombre', selected: p.sex == 'h', onTap: () => setState(() => p.sex = 'h')), const SizedBox(width: 8), Pill('Mujer', selected: p.sex == 'm', onTap: () => setState(() => p.sex = 'm'))]),
      const SizedBox(height: 16),
      _slider('Año de nacimiento', '${p.birthYear}', (p.birthYear ?? 1998).toDouble(), 1940, DateTime.now().year - 16.0, (v) => p.birthYear = v.round()),
      _slider('Estatura', '${p.heightCm.round()} cm', p.heightCm, 140, 210, (v) => p.heightCm = v.roundToDouble()),
      _slider('Peso', '${kgs(p.weightKg ?? 75)} kg', p.weightKg ?? 75, 40, 150, (v) => p.weightKg = (v * 2).round() / 2),
      const SizedBox(height: 6),
      Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text('Experiencia entrenando fuerza', style: T.b(context))), Pill(l.label, selected: true)]),
        Slider(value: p.trainingMonths.toDouble().clamp(0, 120), min: 0, max: 120, divisions: 40, label: _months(p.trainingMonths), onChanged: (v) => setState(() => p.trainingMonths = v.round())),
        Text('${_months(p.trainingMonths)} · ${levelRx[l]!.why}', style: T.muted(context, 12.5)),
      ])),
      const SizedBox(height: 16),
      Text('Objetivo', style: T.b(context)), const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final g in const [('hipertrofia', 'Ganar músculo'), ('fuerza', 'Fuerza y músculo'), ('definicion', 'Perder grasa sin perder músculo')]) Pill(g.$2, selected: p.goal == g.$1, onTap: () => setState(() => p.goal = g.$1))]),
    ]);
  }
  String _months(int m) => m < 12 ? '$m meses' : m == 12 ? '1 año' : '${n1(m / 12, m % 12 == 0 ? 0 : 1)} años';
  Widget _slider(String label, String value, double v, double min, double max, ValueChanged<double> on) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Expanded(child: Text(label, style: T.b(context))), Text(value, style: T.big(context, 20))]),
    Slider(value: v.clamp(min, max), min: min, max: max, onChanged: (x) => setState(() => on(x))),
  ]));

  Widget _dumbbells() => _page('Tu equipo', 'La biblioteca, el plan y las cargas se adaptan a lo que tienes.', [
    Glass(child: EquipmentEditor(p: p, onChanged: () => setState(() {}))),
    if (p.equipment.contains('Mancuernas')) ...[const SizedBox(height: 12), Glass(child:
    DumbbellSetup(inc: p.dbIncrement, min: p.dbMin, max: p.dbMax, onChanged: (i, mn, mx) => setState(() { p.dbIncrement = i; p.dbMin = mn; p.dbMax = mx; })))],
  ]);

  Widget _bench() {
    if (!p.equipment.contains('Mancuernas')) {
      knowsBench = false;
      return _page('Tu fuerza', 'Sin mancuernas no necesito tu mejor serie: tu primer entreno calibra todas las cargas.', [
        _slider('Objetivo de press (barra)', '${(p.benchGoalKg ?? 100).round()} kg', p.benchGoalKg ?? 100, 40, 180, (v) => p.benchGoalKg = (v / 5).round() * 5.0),
      ]);
    }
    final l = p.dumbbells; final kg = p.roundDb(p.benchKg ?? 20); final reps = p.benchReps ?? 8;
    final one = e1rm(kg, reps);
    return _page('Tu mejor serie de press', 'Press de banca plano con mancuernas: el peso de UNA mancuerna y cuántas repeticiones hiciste como máximo.', [
      Glass(child: Column(children: [
        DumbbellDial(values: l, value: kg, maxKg: 60, onChanged: (v) => setState(() { p.benchKg = v; knowsBench = true; })),
        const SizedBox(height: 16),
        Row(children: [Text('Repeticiones', style: T.b(context)), const Spacer(), Text('$reps', style: T.big(context, 28))]),
        const SizedBox(height: 8),
        RepsPicker(value: reps, onChanged: (v) => setState(() { p.benchReps = v; knowsBench = true; })),
        const SizedBox(height: 14),
        Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: context.pal.track, borderRadius: BorderRadius.circular(14)), child: Row(children: [
          const Icon(Icons.insights_rounded), const SizedBox(width: 10),
          Expanded(child: Text('1RM estimado: ${n1(one)} kg por mancuerna · ≈ ${barbellEq(one).round()} kg en barra', style: T.b(context, 14))),
        ])),
      ])),
      const SizedBox(height: 14),
      _slider('Objetivo de press (equivalente en barra)', '${(p.benchGoalKg ?? 100).round()} kg', p.benchGoalKg ?? 100, 40, 180, (v) => p.benchGoalKg = (v / 5).round() * 5.0),
      _check(!knowsBench, (v) => setState(() => knowsBench = !v), Text('No lo sé: lo calcularé en tu primer entreno.', style: T.body(context))),
    ]);
  }

  Widget _days() {
    const names = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    return _page('Días y división', 'Marca los días que puedes entrenar y elige cómo repartir los músculos. Te recomiendo una, pero tú decides.', [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var d = 1; d <= 7; d++) Press(onTap: () => setState(() { if (p.days.contains(d)) { if (p.days.length > 1) p.days.remove(d); } else { p.days.add(d); p.days.sort(); } split = recommendedSplit(p.level, p.days.length); }), semantics: names[d - 1],
        child: AnimatedContainer(duration: const Duration(milliseconds: 160), width: 42, height: 42, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: p.days.contains(d) ? context.pal.ink : context.pal.track), child: Text(names[d - 1], style: TextStyle(fontWeight: FontWeight.w700, color: p.days.contains(d) ? context.pal.onInk : context.pal.text))))]),
      const SizedBox(height: 8),
      Text('${p.days.length} días por semana', style: T.muted(context)),
      const SizedBox(height: 16),
      SplitList(selected: split, level: p.level, days: p.days.length, onSelect: (t) => setState(() => split = t.id)),
    ]);
  }

  Widget _summary() {
    final t = splitById(split); final rs = generateRoutines(t, p); final rx = levelRx[p.level]!;
    return _page('Tu plan', '${t.name}. Las cargas se calculan en cada entreno con tus resultados.', [
      Glass(hero: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('NIVEL ${p.level.label.toUpperCase()}', style: T.label(context).copyWith(color: Colors.white70)), const SizedBox(height: 6),
        Text('${rs.length} rutinas · bloques de ${rx.deloadEvery} semanas con descarga', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18)),
        const SizedBox(height: 8), Text(rx.why, style: const TextStyle(color: Colors.white70, height: 1.4)),
      ])),
      const SizedBox(height: 12),
      for (final r in rs) Padding(padding: const EdgeInsets.only(bottom: 10), child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(r.name, style: T.b(context, 16))), Text('${r.totalSets} series · ~${r.minutes} min', style: T.muted(context, 12.5))]),
        const SizedBox(height: 8),
        for (final e in r.exercises) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text('${e.sets} × ${e.repMin}–${e.repMax} · ${e.exercise}', style: T.muted(context, 13))),
      ]))),
    ]);
  }
}
