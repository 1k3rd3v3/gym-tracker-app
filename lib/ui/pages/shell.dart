// Estructura principal: Hoy, Plan, Entrenar (botón central), Progreso y Perfil, con barra flotante de cristal.
// En pantallas anchas (tablet, ordenador) la navegación pasa a un lateral.
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/models.dart';
import '../app_scope.dart';
import '../sound.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import 'plan_page.dart';
import 'profile_page.dart';
import 'progress_page.dart';
import 'today_page.dart';
import 'workout_page.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int tab = 0;
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); }
  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) { if (s == AppLifecycleState.paused) AppScope.read(context).lock(); }

  void select(int i) { if (i == tab) return; HapticFeedback.selectionClick(); setState(() => tab = i); }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final pages = [TodayPage(onTab: select), const ProgressPage(), const PlanPage(), const ProfilePage()];
    final body = GlassBackground(child: AnimatedSwitcher(duration: const Duration(milliseconds: 260), switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, 0.015), end: Offset.zero).animate(a), child: c)),
      child: KeyedSubtree(key: ValueKey(tab), child: pages[tab])));
    if (wide) {
      return Scaffold(body: Row(children: [_Rail(tab: tab, onSelect: select), Expanded(child: body)]));
    }
    return Scaffold(extendBody: true, body: Stack(children: [Positioned.fill(child: body), Positioned(left: 0, right: 0, bottom: 0, child: Column(mainAxisSize: MainAxisSize.min, children: [const ActiveWorkoutBar(), _TabBar(tab: tab, onSelect: select)]))]));
  }
}

const _items = [(Icons.home_outlined, Icons.home_rounded, 'Hoy'), (Icons.show_chart_rounded, Icons.show_chart_rounded, 'Análisis'), (Icons.track_changes_rounded, Icons.track_changes_rounded, 'Plan'), (Icons.person_outline_rounded, Icons.person_rounded, 'Perfil')];

Future<void> openTraining(BuildContext context) async {
  final s = AppScope.read(context);
  if (s.active != null) { await Navigator.of(context).push(MaterialPageRoute(builder: (_) => WorkoutPage(workout: s.active!))); return; }
  final r = await showModalBottomSheet<Object>(context: context, isScrollControlled: true, builder: (c) => const StartSheet());
  if (r == null || !context.mounted) return;
  final w = await s.startWorkout(r is Routine ? r : null);
  Sound.play(Sfx.start); HapticFeedback.mediumImpact();
  if (context.mounted) await Navigator.of(context).push(MaterialPageRoute(builder: (_) => WorkoutPage(workout: w)));
}

class StartSheet extends StatelessWidget {
  const StartSheet({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final next = s.nextRoutine;
    return SafeArea(child: ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8), child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
      Text('Empezar entreno', style: T.h2(context)), const SizedBox(height: 4),
      Text(s.meso.label + (s.ready.mult != 1 ? ' · ${s.ready.label}' : ''), style: T.muted(context)), const SizedBox(height: 14),
      for (final r in s.routines) Padding(padding: const EdgeInsets.only(bottom: 10), child: Glass(onTap: () => Navigator.pop(context, r), hero: r.id == next?.id, child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.name, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16.5, color: r.id == next?.id ? Colors.white : context.pal.text)),
          const SizedBox(height: 3),
          Text('${r.exercises.length} ejercicios · ${r.totalSets} series · ~${r.minutes} min', style: TextStyle(fontSize: 13, color: r.id == next?.id ? Colors.white70 : context.pal.muted)),
        ])),
        if (r.id == next?.id) const Pill('Toca hoy', onHero: true),
        const SizedBox(width: 6), Icon(Icons.play_arrow_rounded, color: r.id == next?.id ? Colors.white : context.pal.text),
      ]))),
      Glass(onTap: () => Navigator.pop(context, 'libre'), child: Row(children: [const Icon(Icons.add_rounded), const SizedBox(width: 10), Expanded(child: Text('Entreno libre (sin rutina)', style: T.b(context)))])),
    ])));
  }
}

/// Barra inferior fija de cristal (como la versión anterior): Hoy, Análisis, botón central Entrenar, Plan y Perfil.
/// Entreno en curso minimizado (como en Hevy): nombre, cronómetro en marcha y series hechas; toca para volver.
class ActiveWorkoutBar extends StatefulWidget {
  const ActiveWorkoutBar({super.key});
  @override
  State<ActiveWorkoutBar> createState() => _ActiveWorkoutBarState();
}
class _ActiveWorkoutBarState extends State<ActiveWorkoutBar> {
  Timer? _t;
  @override
  void initState() { super.initState(); _t = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() {}); }); }
  @override
  void dispose() { _t?.cancel(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final w = s.active; final p = context.pal;
    return AnimatedSize(duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic, child: w == null ? const SizedBox(width: double.infinity) : Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 8), child: Press(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => WorkoutPage(workout: w))), semantics: 'Volver al entreno',
      child: Container(padding: const EdgeInsets.fromLTRB(16, 10, 10, 10), decoration: BoxDecoration(color: p.ink, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(w.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.onInk, fontWeight: FontWeight.w700, fontSize: 14.5)),
            Text('${clock(DateTime.now().difference(w.startedAt))} · ${w.doneSets.length}/${w.sets.where((x) => !x.warmup).length} series', style: TextStyle(color: p.onInk.withValues(alpha: 0.65), fontSize: 12.5, fontFeatures: const [FontFeature.tabularFigures()])),
          ])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), decoration: BoxDecoration(color: p.onInk.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(11)), child: Text('Continuar', style: TextStyle(color: p.onInk, fontWeight: FontWeight.w700, fontSize: 13.5))),
        ])))));
  }
}

class _TabBar extends StatelessWidget {
  final int tab; final ValueChanged<int> onSelect;
  const _TabBar({required this.tab, required this.onSelect});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final s = AppScope.of(context); final bottom = MediaQuery.paddingOf(context).bottom;
    Widget item(int i) { final (o, f, l) = _items[i]; final sel = i == tab;
      return Expanded(child: Press(onTap: () => onSelect(i), semantics: l, scale: 0.92, child: SizedBox(height: 64, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        AnimatedContainer(duration: const Duration(milliseconds: 220), curve: Curves.easeOutCubic, width: sel ? 18 : 0, height: 3, margin: const EdgeInsets.only(bottom: 6), decoration: BoxDecoration(color: p.text, borderRadius: BorderRadius.circular(9))),
        Icon(sel ? f : o, color: sel ? p.text : p.dim, size: 24),
        const SizedBox(height: 3), Text(l, style: TextStyle(fontSize: 11, fontWeight: sel ? FontWeight.w700 : FontWeight.w600, color: sel ? p.text : p.dim)),
      ])))); }
    // El cristal va detrás (recortado) y los botones delante, sin recortar, para que el central sobresalga.
    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: p.surface, border: Border(top: BorderSide(color: p.edge))))),
      Padding(padding: EdgeInsets.only(bottom: bottom, left: 6, right: 6), child: SizedBox(height: 70, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [item(0), item(1),
        SizedBox(width: 86, child: OverflowBox(maxHeight: 110, alignment: Alignment.bottomCenter, child: Padding(padding: const EdgeInsets.only(bottom: 14), child: Press(onTap: () => openTraining(context), semantics: s.active != null ? 'Volver al entreno' : 'Entrenar', scale: 0.92,
          child: AnimatedContainer(duration: const Duration(milliseconds: 220), width: 66, height: 66,
            decoration: BoxDecoration(color: p.ink, borderRadius: BorderRadius.circular(20), border: Border.all(color: p.surface, width: 4)),
            child: s.active != null ? Icon(Icons.timer_outlined, size: 26, color: p.onInk) : Transform.rotate(angle: -0.7854, child: Icon(Icons.fitness_center_rounded, size: 27, color: p.onInk))))))),
        item(2), item(3)]))),
    ]);
  }
}

class _Rail extends StatelessWidget {
  final int tab; final ValueChanged<int> onSelect;
  const _Rail({required this.tab, required this.onSelect});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final s = AppScope.of(context);
    return Container(width: 230, decoration: BoxDecoration(color: p.dark ? const Color(0xFF0C0C0E) : const Color(0xFFF2F2F4), border: Border(right: BorderSide(color: p.edge))), child: SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('TechLift', style: T.h2(context)), const SizedBox(height: 24),
      SizedBox(width: double.infinity, child: Btn(s.active != null ? 'Volver al entreno' : 'Entrenar', icon: Icons.fitness_center_rounded, danger: s.active != null, onTap: () => openTraining(context))),
      const SizedBox(height: 18),
      for (var i = 0; i < _items.length; i++) Padding(padding: const EdgeInsets.only(bottom: 4), child: Press(onTap: () => onSelect(i), semantics: _items[i].$3, child: AnimatedContainer(duration: const Duration(milliseconds: 160), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), decoration: BoxDecoration(color: i == tab ? p.track : Colors.transparent, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [Icon(i == tab ? _items[i].$2 : _items[i].$1, color: i == tab ? p.text : p.dim), const SizedBox(width: 12), Text(_items[i].$3, style: TextStyle(fontWeight: i == tab ? FontWeight.w700 : FontWeight.w600, color: i == tab ? p.text : p.dim))])))),
    ]))));
  }
}

/// Encabezado de página con título grande.
class PageHeader extends StatelessWidget {
  final String title; final String? sub; final Widget? trailing;
  const PageHeader(this.title, {super.key, this.sub, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(4, 10, 0, 6), child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Semantics(header: true, child: Text(title, style: T.h1(context))), if (sub != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(sub!, style: T.muted(context, 14)))])), ?trailing,
  ]));
}

/// Contenedor de página: ancho máximo y espacio para la barra flotante.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  const PageBody({super.key, required this.children});
  @override
  Widget build(BuildContext context) => SafeArea(bottom: false, child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760),
    child: ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 110 + (AppScope.of(context).active != null ? 76 : 0) + MediaQuery.paddingOf(context).bottom), children: [for (var i = 0; i < children.length; i++) Rise(index: i, child: children[i])]))));
}
