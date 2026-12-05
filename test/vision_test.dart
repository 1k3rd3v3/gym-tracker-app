import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/vision/motion.dart';
import 'package:gym_tracker/vision/pose.dart';
import 'package:gym_tracker/vision/rep_engine.dart';
import 'package:gym_tracker/vision/set_analysis.dart';
import 'package:gym_tracker/vision/sim.dart';

RepEngine run(Motion m, Iterable<PoseFrame> frames, {double load = 20}) {
  final e = RepEngine(m, heightM: 1.78, loadKg: load);
  for (final f in frames) { e.push(f); }
  return e;
}

void main() {
  for (final key in ['curl', 'squat', 'press_h', 'press_i', 'raise_lat', 'hinge', 'row']) {
    test('$key: cuenta 8 repeticiones reales', () {
      final m = motions[key]!;
      final e = run(m, Simulator(m, reps: 8).frames());
      expect(e.reps.length, 8, reason: 'descartadas: ${e.rejected}');
    });
  }

  test('8 reps con ruido fuerte y 15 fps siguen siendo 8', () {
    final m = motions['curl']!;
    final e = run(m, Simulator(m, reps: 8, noise: 0.008, fps: 15).frames());
    expect(e.reps.length, 8, reason: 'descartadas: ${e.rejected}');
  });

  for (final key in ['curl', 'squat', 'press_h', 'press_v', 'hinge', 'raise_lat', 'row', 'ext_oh', 'lunge']) {
    test('$key: mover los brazos al azar NO cuenta repeticiones', () {
      var total = 0;
      for (final seed in [1, 2, 3, 4, 5]) { total += run(motions[key]!, armWaving(seconds: 40, seed: seed)).reps.length; }
      expect(total, lessThanOrEqualTo(1), reason: '$key contó $total reps en 200 s de movimientos al azar');
    });
  }

  test('andar por la sala no cuenta sentadillas ni curls', () {
    expect(run(motions['squat']!, walking()).reps.length, 0);
    expect(run(motions['curl']!, walking()).reps.length, 0);
  });

  test('quieto con temblor no cuenta nada', () {
    final m = motions['curl']!; final sim = Simulator(m, reps: 0, noise: 0.006);
    final frames = [for (var t = 0.0; t < 30; t += 1 / 30) sim.frameAt(t)];
    expect(run(m, frames).reps.length, 0);
  });

  test('de pie no cuenta press de banca (postura)', () {
    final curl = Simulator(motions['curl']!, reps: 8).frames();
    final e = run(motions['press_h']!, curl);
    expect(e.reps.length, 0);
    expect(e.state, isNot(EngineState.counting));
  });

  test('las fases, la velocidad y la pérdida de velocidad tienen sentido', () {
    final m = motions['curl']!;
    final e = run(m, Simulator(m, reps: 8, noise: 0.002).frames());
    expect(e.reps.length, 8);
    final r = e.reps.first;
    expect(r.con, closeTo(1.0, 0.45)); // concéntrica ≈ 1 s
    expect(r.ecc, closeTo(1.8, 0.5)); // excéntrica ≈ 2 s (sin las colas lentas del 3 %)
    expect(r.mcv, greaterThan(0.1));
    expect(r.mcv, lessThan(2.0));
    final a = analyzeSet(e.reps, compound: false);
    expect(a.vl, isNotNull);
    expect(a.vl!, greaterThan(0.15)); // la concéntrica se hace un 7 % más lenta por rep
    expect(a.rir, isNotNull);
  });

  test('DTW: trayectorias iguales distan 0 y distintas más', () {
    final a = [for (var i = 0; i < 32; i++) i / 31];
    expect(dtwDistance(a, a), 0);
    final b = [for (var i = 0; i < 32; i++) (i < 16 ? i / 15 : (31 - i) / 15).toDouble()];
    expect(dtwDistance(a, b), greaterThan(0.1));
  });
}
