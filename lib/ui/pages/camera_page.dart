// Serie con cámara: colocar → quieto 1 s → contar. Pantalla completa, un número grande y un mensaje claro de lo
// que pasa en cada momento (incluido por qué un movimiento no ha contado).
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../data/library.dart';
import '../../data/models.dart';
import '../../vision/motion.dart';
import '../../vision/pose.dart';
import '../../vision/rep_engine.dart';
import '../../vision/set_analysis.dart';
import '../../vision/sources/pose_source.dart';
import '../../vision/sources/sim_source.dart';
import '../../vision/verify.dart';
import '../../vision/voice.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/glass.dart';
import 'set_result_page.dart';

class CameraSetResult { final int reps; final SetAnalysis analysis; const CameraSetResult(this.reps, this.analysis); }

const phaseColors = {Phase.con: Color(0xFFFF453A), Phase.ecc: Color(0xFF64D2FF), Phase.pause: Color(0xFFFFFFFF), Phase.rest: Color(0xB3FFFFFF)};
const phaseNames = {Phase.con: 'Concéntrica', Phase.ecc: 'Excéntrica', Phase.pause: 'Pausa', Phase.rest: 'Reposo'};

class CameraSetPage extends StatefulWidget {
  final String exercise; final double kg; final int targetReps, rirTarget; final Profile profile; final bool demo;
  const CameraSetPage({super.key, required this.exercise, required this.kg, required this.targetReps, required this.rirTarget, required this.profile, this.demo = false});
  @override
  State<CameraSetPage> createState() => _CameraSetPageState();
}

class _CameraSetPageState extends State<CameraSetPage> {
  Motion? m; PoseSource? src; RepEngine? engine; StreamSubscription<PoseFrame>? sub; StreamSubscription<SceneSample>? sceneSub; Verifier? verifier;
  final coach = Coach();
  String? error; bool starting = true, demo = false, voiceOn = true; int _rejSaid = 0; String? cue; int _lastBuild = 0;

  @override
  void initState() {
    super.initState();
    demo = widget.demo; voiceOn = widget.profile.voice;
    final ex = exerciseByName(widget.exercise); m = ex == null ? null : motionFor(ex);
    if (m == null) { error = 'Este ejercicio no se puede contar con la cámara todavía. Anótalo a mano.'; starting = false; return; }
    WakelockPlus.enable().catchError((_) {});
    _start();
  }

  Future<void> _start() async {
    setState(() { starting = true; error = null; });
    await sub?.cancel(); await src?.stop();
    final load = widget.kg * (exerciseByName(widget.exercise)?.dumbbells ?? 2);
    engine = RepEngine(m!, heightM: widget.profile.heightCm / 100, loadKg: load, bodyKg: widget.profile.weightKg ?? 75);
    await sceneSub?.cancel();
    final stored = SceneFingerprint.decode(await AppScope.read(context).repo.kv('scene:${widget.exercise}${demo ? ':demo' : ''}'));
    final v = verifier = Verifier(exerciseByName(widget.exercise)!, stored: stored);
    engine!.gate = () => v.blockReason;
    final s = demo ? SimSource(m!, reps: widget.targetReps.clamp(3, 15)) : createCameraSource();
    if (s == null) { setState(() { error = cameraUnavailableReason(); starting = false; }); return; }
    src = s;
    coach.enabled = voiceOn;
    unawaited(coach.init());
    try { await s.start(); } catch (e) { if (mounted) setState(() { error = '$e'.replaceFirst('Exception: ', ''); starting = false; }); return; }
    sub = s.frames.listen(_onFrame);
    sceneSub = s.scene.listen((x) { verifier?.addScene(x); });
    if (mounted) setState(() => starting = false);
  }

  void _onFrame(PoseFrame f) {
    final e = engine; if (e == null || !mounted) return;
    final ev = e.push(f);
    verifier?.addPose(f, e);
    if (ev?.type == 'rep') verifier?.addRep(e);
    if (ev?.type == 'rejected') verifier?.addReject();
    if (ev != null) {
      switch (ev.type) {
        case 'ready': HapticFeedback.lightImpact(); if (e.reps.isEmpty) coach.ready();
        case 'rep':
          HapticFeedback.mediumImpact(); coach.count(e.reps.length);
          final c = liveCue(e.reps, compound: exerciseByName(widget.exercise)?.compound ?? false, rirTarget: widget.rirTarget);
          cue = c?.$2; if (c != null) Future.delayed(const Duration(milliseconds: 700), () => coach.cue(c.$1, c.$2));
        case 'rejected': HapticFeedback.selectionClick(); if (_rejSaid++ < 2) coach.rejected(ev.reason ?? '');
        case 'placing': coach.placing();
      }
    }
    // Repintar a ~30 fps como mucho (la cámara puede ir más rápido).
    final now = DateTime.now().millisecondsSinceEpoch; if (ev != null || now - _lastBuild > 30) { _lastBuild = now; setState(() {}); }
  }

  Future<void> _finish() async {
    final e = engine; if (e == null) return;
    await sub?.cancel(); sub = null; await sceneSub?.cancel(); sceneSub = null; await src?.stop();
    final v = verifier;
    final a = analyzeSet(e.reps, compound: exerciseByName(widget.exercise)?.compound ?? false, rirTarget: widget.rirTarget, verification: v == null ? null : {
      'certeza': v.certainty, 'postura': v.posture.name, 'movimiento': v.movement.name, 'equipo': v.equipment.name, 'lugar': v.place.name, 'nota_equipo': v.equipmentNote, 'nota_lugar': v.placeNote});
    // Aprende tu puesto: tras una serie buena, guarda (o refina) la huella del lugar para este ejercicio.
    if (v != null && v.current != null && e.reps.length >= 3 && v.place != Check.fail && mounted) {
      final key = 'scene:${widget.exercise}${demo ? ':demo' : ''}'; final fp = v.stored == null ? v.current! : v.stored!.blend(v.current!, 0.25);
      unawaited(AppScope.read(context).repo.setKv(key, fp.encode()));
    }
    coach.done(e.reps.length);
    if (!mounted) return;
    final save = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => SetResultPage(exercise: widget.exercise, kg: widget.kg, analysis: a, ignored: e.rejected.length)));
    if (!mounted) return;
    if (save == true) { Navigator.of(context).pop(CameraSetResult(e.reps.length, a)); } else { _start(); }
  }

  @override
  void dispose() { sub?.cancel(); sceneSub?.cancel(); src?.stop(); coach.stop(); WakelockPlus.disable().catchError((_) {}); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final e = engine; final p = context.pal;
    return AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light, child: Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        if (src != null) Positioned.fill(child: src!.preview(context)),
        if (e?.frame != null && src != null) Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: SkeletonPainter(e!.frame!, src!.aspect, src!.fit, e.phase, e.m, e.side, e.counting)))),
        // Degradados para que el texto se lea sobre cualquier imagen.
        const Positioned(left: 0, right: 0, top: 0, height: 200, child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xCC000000), Color(0x00000000)]))))),
        const Positioned(left: 0, right: 0, bottom: 0, height: 300, child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xE6000000), Color(0x00000000)]))))),
        SafeArea(child: Column(children: [
          _topBar(context),
          if (e != null && error == null) _statusChip(e),
          if (e != null && error == null && verifier != null && !starting) _checks(verifier!),
          const SizedBox(height: 8),
          if (e != null && error == null && !starting) _counter(e),
          const Spacer(),
          if (e != null && e.rejectVisible) _rejectToast(e.lastReject!),
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), child: error != null ? _errorCard(context) : starting ? _loading() : _bottom(context, e!)),
        ])),
        if (e != null && e.counting) Positioned(right: 14, top: 160, bottom: 220, child: _romBar(e, p)),
      ]),
    ));
  }

  Widget _round(IconData i, String label, VoidCallback? onTap) => Press(onTap: onTap, semantics: label, child: Container(width: 46, height: 46, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.14), border: Border.all(color: Colors.white.withValues(alpha: 0.18))), child: Icon(i, color: Colors.white, size: 22)));

  Widget _topBar(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 4), child: Row(children: [
    _round(Icons.close_rounded, 'Cerrar', () => Navigator.of(context).pop()),
    const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.exercise, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
      Text('${_kg(widget.kg)} · objetivo ${widget.targetReps} reps${demo ? ' · DEMO' : ''}', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
    ])),
    _round(voiceOn ? Icons.volume_up_rounded : Icons.volume_off_rounded, voiceOn ? 'Silenciar voz' : 'Activar voz', () { setState(() => voiceOn = !voiceOn); coach.enabled = voiceOn; if (!voiceOn) coach.stop(); }),
    if (src?.canFlip ?? false) ...[const SizedBox(width: 8), _round(Icons.cameraswitch_rounded, 'Cambiar cámara', () async { await sub?.cancel(); try { await src!.flip(); sub = src!.frames.listen(_onFrame); } catch (e) { setState(() => error = '$e'); } })],
  ]));

  Widget _statusChip(RepEngine e) {
    final (txt, col, icon) = switch (e.state) {
      EngineState.searching => ('Buscando tu cuerpo', Colors.white, Icons.person_search_rounded),
      EngineState.placing => ('Colócate', const Color(0xFFFFD60A), Icons.open_with_rounded),
      EngineState.calibrating => ('Quieto un segundo', const Color(0xFF64D2FF), Icons.timer_outlined),
      EngineState.counting => ('Contando', const Color(0xFF30D158), Icons.fiber_manual_record_rounded),
    };
    return Padding(padding: const EdgeInsets.only(top: 6), child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(99), border: Border.all(color: col.withValues(alpha: 0.5))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 16, color: col), const SizedBox(width: 8), Text(txt, style: TextStyle(color: col, fontWeight: FontWeight.w800, fontSize: 13.5))])));
  }

  /// Las cuatro pruebas de verificación y la certeza: postura, equipo, lugar y movimiento.
  Widget _checks(Verifier v) {
    Widget chip(String l, Check c) {
      final (ic, col) = switch (c) { Check.ok => (Icons.check_circle_rounded, const Color(0xFF30D158)), Check.fail => (Icons.cancel_rounded, const Color(0xFFFF453A)), _ => (Icons.more_horiz_rounded, Colors.white54) };
      return Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(ic, size: 14, color: col), const SizedBox(width: 3), Text(l, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700))]));
    }
    return Padding(padding: const EdgeInsets.only(top: 8), child: GestureDetector(onTap: () => _explain(v), child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7), decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [chip('Postura', v.posture), chip('Equipo', v.equipment), chip('Lugar', v.place), chip('Movimiento', v.movement),
        const SizedBox(width: 6), Text('${v.certainty} %', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5))]))));
  }
  void _explain(Verifier v) => showModalBottomSheet(context: context, builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Certeza ${v.certainty} %', style: T.h2(c)), const SizedBox(height: 6),
    Text('Solo cuento cuando las pruebas coinciden con el ejercicio. Si una lo contradice claramente, pauso y te digo por qué.', style: T.muted(c)), const SizedBox(height: 12),
    for (final (t, ch, note) in [('Postura', v.posture, 'Orientación del cuerpo y apoyo para «${v.ex.name}».'), ('Equipo', v.equipment, v.equipmentNote), ('Lugar', v.place, v.placeNote.isEmpty ? 'Comparando el fondo con tu puesto…' : v.placeNote), ('Movimiento', v.movement, 'Articulación, recorrido, partes que deben quedarse quietas y forma de tus primeras reps.')])
      ListTile(contentPadding: EdgeInsets.zero, leading: Icon(ch == Check.ok ? Icons.check_circle_rounded : ch == Check.fail ? Icons.cancel_rounded : Icons.pending_rounded, color: ch == Check.ok ? const Color(0xFF30D158) : ch == Check.fail ? c.pal.accent : c.pal.muted), title: Text(t, style: T.b(c)), subtitle: Text(note)),
  ]))));

  Widget _counter(RepEngine e) {
    final n = e.reps.length; final col = phaseColors[e.phase]!;
    return Semantics(liveRegion: true, label: '$n repeticiones', child: Column(mainAxisSize: MainAxisSize.min, children: [
      AnimatedSwitcher(duration: const Duration(milliseconds: 220), transitionBuilder: (c, a) => ScaleTransition(scale: Tween(begin: 1.35, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)), child: FadeTransition(opacity: a, child: c)),
        child: Text('$n', key: ValueKey(n), style: const TextStyle(color: Colors.white, fontSize: 96, fontWeight: FontWeight.w800, letterSpacing: -6, height: 1, shadows: [Shadow(color: Color(0x99000000), blurRadius: 24)]))),
      const SizedBox(height: 4),
      AnimatedDefaultTextStyle(duration: const Duration(milliseconds: 150), style: TextStyle(color: e.counting ? col : Colors.white70, fontWeight: FontWeight.w800, fontSize: 18, shadows: const [Shadow(color: Color(0x99000000), blurRadius: 12)]),
        child: Text(e.counting ? (e.phase == Phase.rest ? (n == 0 ? 'Empieza cuando quieras' : 'de ${widget.targetReps}') : phaseNames[e.phase]!) : e.message, textAlign: TextAlign.center)),
      if (cue != null && e.counting) Padding(padding: const EdgeInsets.only(top: 10), child: Pill(cue!, accent: true)),
    ]));
  }

  Widget _rejectToast(String why) => Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6), child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), decoration: BoxDecoration(color: const Color(0xE61C1C1E), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0x66FFD60A))),
    child: Row(children: [const Icon(Icons.block_rounded, color: Color(0xFFFFD60A), size: 20), const SizedBox(width: 10), Expanded(child: Text('No cuenta · $why', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)))])));

  Widget _romBar(RepEngine e, Palette p) => Semantics(label: 'Recorrido ${(e.progress * 100).round()} %', child: Container(width: 10, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(99)),
    child: Align(alignment: Alignment.bottomCenter, child: AnimatedFractionallySizedBox(duration: const Duration(milliseconds: 90), heightFactor: e.progress.clamp(0.0, 1.0), widthFactor: 1, child: DecoratedBox(decoration: BoxDecoration(color: phaseColors[e.phase], borderRadius: BorderRadius.circular(99)))))));

  Widget _loading() => const Glass(blur: false, child: Row(children: [SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)), SizedBox(width: 14), Expanded(child: Text('Abriendo la cámara y el modelo de pose…', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)))]));

  Widget _errorCard(BuildContext context) => Glass(blur: false, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Row(children: [Icon(Icons.videocam_off_rounded, color: Colors.white), SizedBox(width: 10), Text('Cámara no disponible', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17))]),
    const SizedBox(height: 8), Text(error!, style: const TextStyle(color: Colors.white70, height: 1.4)),
    const SizedBox(height: 14),
    Wrap(spacing: 10, runSpacing: 10, children: [
      if (m != null && !demo) Btn('Probar la demo', icon: Icons.play_arrow_rounded, small: true, light: true, onTap: () { demo = true; _start(); }),
      if (m != null) Btn('Reintentar', icon: Icons.refresh_rounded, small: true, secondary: true, onTap: _start),
      Btn('Anotar a mano', small: true, secondary: true, onTap: () => Navigator.of(context).pop()),
    ]),
  ]));

  Widget _bottom(BuildContext context, RepEngine e) {
    final last = e.reps.isEmpty ? null : e.reps.last;
    final vl = e.reps.length >= 2 ? analyzeSet(e.reps, compound: false).vl : null;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (!e.counting) Glass(blur: false, padding: const EdgeInsets.all(14), child: Row(children: [
        const Icon(Icons.phone_android_rounded, color: Colors.white, size: 26), const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.state == EngineState.calibrating ? 'Quieto en la posición inicial' : 'Cómo colocar el móvil', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3), Text(e.state == EngineState.calibrating ? 'Empezaré a contar en cuanto te quedes quieto un segundo.' : e.m.placement, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.35)),
        ])),
      ])),
      if (e.counting && last != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [
        _stat('Velocidad', last.mcv > 0 ? '${last.mcv.toStringAsFixed(2).replaceAll('.', ',')} m/s' : '—'),
        _stat('Pérdida', vl == null ? '—' : '${(vl * 100).round()} %'),
        _stat('Bajada', '${last.ecc.toStringAsFixed(1).replaceAll('.', ',')} s'),
      ])),
      const SizedBox(height: 10),
      SizedBox(width: double.infinity, child: Btn(e.reps.isEmpty ? 'Terminar' : 'Terminar serie · ${e.reps.length}', icon: Icons.check_rounded, light: true, onTap: _finish)),
    ]);
  }

  Widget _stat(String l, String v) => Expanded(child: Container(margin: const EdgeInsets.symmetric(horizontal: 4), padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(16)),
    child: Column(children: [Text(l.toUpperCase(), style: const TextStyle(color: Colors.white60, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.8)), const SizedBox(height: 2), Text(v, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16))])));
}

String _kg(double kg) => kg <= 0 ? 'sin peso' : '${kg == kg.roundToDouble() ? kg.toInt() : kg.toString().replaceAll('.', ',')} kg';

/// Esqueleto sobre la imagen: huesos con brillo, del color de la fase; la articulación medida, resaltada.
class SkeletonPainter extends CustomPainter {
  final PoseFrame f; final double aspect; final BoxFit fit; final Phase phase; final Motion m; final int side; final bool counting;
  SkeletonPainter(this.f, this.aspect, this.fit, this.phase, this.m, this.side, this.counting);
  @override
  void paint(Canvas canvas, Size size) {
    final a = aspect <= 0 ? 0.75 : aspect;
    final sc = fit == BoxFit.cover ? (size.width / a > size.height ? size.width / a : size.height) : (size.width / a < size.height ? size.width / a : size.height);
    final w = a * sc, h = sc, dx = (size.width - w) / 2, dy = (size.height - h) / 2;
    Offset o(int i) => Offset(f.lm[i].x * w + dx, f.lm[i].y * h + dy);
    final col = counting ? phaseColors[phase]! : Colors.white;
    final glow = Paint()..color = col.withValues(alpha: 0.35)..strokeWidth = 12..strokeCap = StrokeCap.round..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final line = Paint()..color = col.withValues(alpha: 0.95)..strokeWidth = 4..strokeCap = StrokeCap.round;
    for (final b in L.bones) {
      if (f.lm[b[0]].v < 0.4 || f.lm[b[1]].v < 0.4) continue;
      canvas.drawLine(o(b[0]), o(b[1]), glow); canvas.drawLine(o(b[0]), o(b[1]), line);
    }
    final dot = Paint()..color = Colors.white;
    for (final i in [11, 12, 13, 14, 15, 16, 23, 24, 25, 26, 27, 28]) { if (f.lm[i].v >= 0.4) canvas.drawCircle(o(i), 4.5, dot); }
    final j = switch (m.signal) { 'codo' => el(side), 'hombro' || 'mano' || 'encogimiento' => sh(side), 'rodilla' => kn(side), 'cadera' => hip(side), 'tobillo' => an(side), _ => el(side) };
    if (f.lm[j].v >= 0.4) { canvas.drawCircle(o(j), 15, Paint()..color = col.withValues(alpha: 0.25)); canvas.drawCircle(o(j), 15, Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 3); }
  }
  @override
  bool shouldRepaint(covariant SkeletonPainter old) => true;
}
