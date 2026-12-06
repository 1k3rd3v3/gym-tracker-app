// Demo sin cámara: un cuerpo sintético hace el ejercicio (con algún movimiento que NO debe contar) para que
// veas cómo funciona el análisis antes de usarlo de verdad.
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../motion.dart';
import '../pose.dart';
import '../sim.dart';
import '../verify.dart';
import 'dart:math' as math;
import 'pose_source.dart';

class SimSource extends PoseSource {
  final Motion m; final int reps;
  SimSource(this.m, {this.reps = 8});
  final _ctrl = StreamController<PoseFrame>.broadcast();
  final _scene = StreamController<SceneSample>.broadcast();
  Timer? _timer; final _sw = Stopwatch();
  late final Simulator _sim = Simulator(m, reps: reps, noise: 0.0025, tempo: Tempo(reps: reps, conFirst: conFirstKeys.contains(m.key), con: 0.9, ecc: 1.8, pause: 0.5));
  final _waving = armWaving(seconds: 30, seed: 11).toList();

  @override Stream<PoseFrame> get frames => _ctrl.stream;
  @override Stream<SceneSample> get scene => _scene.stream;
  /// Fondo sintético estable por ejercicio (como si fuera siempre el mismo puesto) con algo de ruido.
  late final List<double> _bg = () { final r = math.Random(m.key.hashCode); return [for (var i = 0; i < 768; i++) 60 + 120 * r.nextDouble()]; }();
  final _noise = math.Random(5); int _k = 0;
  @override bool get mirrored => false;
  @override double get aspect => 1.0;
  @override BoxFit get fit => BoxFit.contain;
  @override String get label => 'Demo';

  @override
  Future<void> start() async {
    _sw..reset()..start();
    final total = _sim.tempo.total();
    _timer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      final t = _sw.elapsedMicroseconds / 1e6;
      // Tras la serie, movimientos al azar de pie (para ver que eso no cuenta) hasta que termines.
      if (t < total) { final f = _sim.frameAt(t); _ctrl.add(PoseFrame(t, f.lm, f.aspect)); }
      else { final i = ((t - total) * 30).floor() % _waving.length; _ctrl.add(PoseFrame(t, _waving[i].lm, 1.0)); }
      if (++_k % 15 == 0) _scene.add(SceneSample(gray: [for (final v in _bg) v + (_noise.nextDouble() - 0.5) * 12]));
      if (t > total + 120) _timer?.cancel();
    });
  }

  @override
  Widget preview(BuildContext context) => const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: Alignment(0, -0.3), radius: 1.1, colors: [Color(0xFF1D1D22), Color(0xFF050506)])));

  @override
  Future<void> stop() async { _timer?.cancel(); _timer = null; }
}
