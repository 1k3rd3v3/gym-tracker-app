// Estructura principal: Hoy, Plan, Entrenar (botón central), Progreso y Perfil, con barra flotante de cristal.
// En pantallas anchas (tablet, ordenador) la navegación pasa a un lateral.
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/models.dart';
import '../app_scope.dart';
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
    final pages = [TodayPage(onTab: select), const PlanPage(), const ProgressPage(), const ProfilePage()];
    final body = GlassBackground(child: AnimatedSwitcher(duration: const Duration(milliseconds: 260), switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, 0.015), end: Offset.zero).animate(a), child: c)),
      child: KeyedSubtree(key: ValueKey(tab), child: pages[tab])));
    if (wide) {
      return Scaffold(body: Row(children: [_Rail(tab: tab, onSelect: select), Expanded(child: body)]));
    }
    return Scaffold(extendBody: true, body: Stack(children: [Positioned.fill(child: body), Positioned(left: 0, right: 0, bottom: 0, child: _FloatingNav(tab: tab, onSelect: select))]));
  }
}

const _items = [(Icons.wb_sunny_outlined, Icons.wb_sunny_rounded, 'Hoy'), (Icons.calendar_view_week_outlined, Icons.calendar_view_week_rounded, 'Plan'), (Icons.insights_outlined, Icons.insights_rounded, 'Progreso'), (Icons.person_outline_rounded, Icons.person_rounded, 'Perfil')];

Future<void> openTraining(BuildContext context) async {
  final s = AppScope.read(context);
  if (s.active != null) { await Navigator.of(context).push(MaterialPageRoute(builder: (_) => WorkoutPage(workout: s.active!))); return; }
  final r = await showModalBottomSheet<Object>(context: context, isScrollControlled: true, builder: (c) => const StartSheet());
  if (r == null || !context.mounted) return;
  final w = await s.startWorkout(r is Routine ? r : null);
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
          Text(r.name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5, color: r.id == next?.id ? Colors.white : context.pal.text)),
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

class _FloatingNav extends StatelessWidget {
  final int tab; final ValueChanged<int> onSelect;
  const _FloatingNav({required this.tab, required this.onSelect});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final s = AppScope.of(context);
    Widget item(int i) { final (o, f, l) = _items[i]; final sel = i == tab;
      return Expanded(child: Press(onTap: () => onSelect(i), semantics: l, child: SizedBox(height: 60, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        AnimatedScale(scale: sel ? 1.08 : 1, duration: const Duration(milliseconds: 180), child: Icon(sel ? f : o, color: sel ? p.text : p.dim, size: 23)),
        const SizedBox(height: 3), Text(l, style: TextStyle(fontSize: 10.5, fontWeight: sel ? FontWeight.w800 : FontWeight.w600, color: sel ? p.text : p.dim)),
      ])))); }
    return SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 10), child: DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(34), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: p.dark ? 0.5 : 0.15), blurRadius: 30, offset: const Offset(0, 12), spreadRadius: -10)]),
      child: ClipRRect(borderRadius: BorderRadius.circular(34), child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24), child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(color: p.dark ? const Color(0xB3141416) : const Color(0xCCFFFFFF), borderRadius: BorderRadius.circular(34), border: Border.all(color: p.edge)),
        child: Row(children: [item(0), item(1),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Press(onTap: () => openTraining(context), semantics: s.active != null ? 'Volver al entreno' : 'Entrenar', child: AnimatedContainer(duration: const Duration(milliseconds: 220), width: 64, height: 56,
            decoration: BoxDecoration(color: s.active != null ? p.accent : p.ink, borderRadius: BorderRadius.circular(24)),
            child: Icon(s.active != null ? Icons.timer_rounded : Icons.fitness_center_rounded, color: s.active != null ? Colors.white : p.onInk)))),
          item(2), item(3)]),
      )))),
    ));
  }
}

class _Rail extends StatelessWidget {
  final int tab; final ValueChanged<int> onSelect;
  const _Rail({required this.tab, required this.onSelect});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final s = AppScope.of(context);
    return Container(width: 230, decoration: BoxDecoration(color: p.dark ? const Color(0xFF0C0C0E) : const Color(0xFFF2F2F4), border: Border(right: BorderSide(color: p.edge))), child: SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Gym Tracker', style: T.h2(context)), const SizedBox(height: 24),
      SizedBox(width: double.infinity, child: Btn(s.active != null ? 'Volver al entreno' : 'Entrenar', icon: Icons.fitness_center_rounded, danger: s.active != null, onTap: () => openTraining(context))),
      const SizedBox(height: 18),
      for (var i = 0; i < _items.length; i++) Padding(padding: const EdgeInsets.only(bottom: 4), child: Press(onTap: () => onSelect(i), semantics: _items[i].$3, child: AnimatedContainer(duration: const Duration(milliseconds: 160), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), decoration: BoxDecoration(color: i == tab ? p.track : Colors.transparent, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [Icon(i == tab ? _items[i].$2 : _items[i].$1, color: i == tab ? p.text : p.dim), const SizedBox(width: 12), Text(_items[i].$3, style: TextStyle(fontWeight: i == tab ? FontWeight.w800 : FontWeight.w600, color: i == tab ? p.text : p.dim))])))),
    ]))));
  }
}

/// Encabezado de página con título grande.
class PageHeader extends StatelessWidget {
  final String title; final String? sub; final Widget? trailing;
  const PageHeader(this.title, {super.key, this.sub, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 6), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (sub != null) Text(sub!, style: T.muted(context, 13.5)), Semantics(header: true, child: Text(title, style: T.h1(context)))])), ?trailing,
  ]));
}

/// Contenedor de página: ancho máximo y espacio para la barra flotante.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  const PageBody({super.key, required this.children});
  @override
  Widget build(BuildContext context) => SafeArea(bottom: false, child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760),
    child: ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 120 + MediaQuery.paddingOf(context).bottom), children: [for (var i = 0; i < children.length; i++) Rise(index: i, child: children[i])]))));
}
