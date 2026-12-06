import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/data/library.dart';
import 'package:gym_tracker/data/models.dart';
import 'package:gym_tracker/science/progress.dart';
import 'package:gym_tracker/science/splits.dart';
import 'package:gym_tracker/science/training.dart';
import 'package:gym_tracker/vision/motion.dart';
import 'package:gym_tracker/vision/pose.dart';
import 'package:gym_tracker/vision/rep_engine.dart';
import 'package:gym_tracker/vision/sim.dart';
import 'package:gym_tracker/vision/verify.dart';

void main() {
  group('Biblioteca', () {
    test('es grande, sin nombres repetidos y con datos completos', () {
      expect(library.length, greaterThanOrEqualTo(280));
      expect(library.map((e) => e.name).toSet().length, library.length);
      for (final e in library) {
        expect(patternLabels.containsKey(e.pattern), isTrue, reason: '${e.name}: ${e.pattern}');
        expect(equipmentList.contains(e.equipment), isTrue, reason: e.name);
        expect(e.stars, inInclusiveRange(1, 5));
        expect(e.why, isNotEmpty);
      }
      for (final eq in ['Barra', 'Máquina', 'Polea', 'Mancuernas', 'Peso corporal', 'Kettlebell']) { expect(library.where((e) => e.equipment == eq).length, greaterThan(5), reason: eq); }
    });
    test('estrellas dentro del músculo: el primero tiene 5', () {
      final top = bestFor('Pecho', equipmentList.toSet(), n: 1).first;
      expect(top.rankInMuscle, 1); expect(top.starsInMuscle, 5);
    });
    test('los mejores de cuádriceps con gimnasio completo son guiados y estables', () {
      final best = bestFor('Cuádriceps', equipmentList.toSet(), n: 3);
      expect(best.every((e) => e.stability >= 4), isTrue);
    });
  });

  group('Plan según el equipo', () {
    test('solo mancuernas: todo el plan es con mancuernas o peso corporal', () {
      final p = Profile(equipment: ['Mancuernas', 'Peso corporal']);
      for (final r in generateRoutines(splitById('ul4'), p)) { for (final e in r.exercises) { expect({'Mancuernas', 'Peso corporal'}.contains(exerciseByName(e.exercise)!.equipment), isTrue, reason: e.exercise); } }
    });
    test('gimnasio completo: usa máquinas y poleas y no repite ejercicios en el mismo día', () {
      final p = Profile(equipment: [...equipmentList]);
      final rs = generateRoutines(splitById('ul4'), p); final eqs = {for (final r in rs) for (final e in r.exercises) exerciseByName(e.exercise)!.equipment};
      expect(eqs.contains('Máquina') || eqs.contains('Polea'), isTrue);
      for (final r in rs) { expect(r.exercises.map((e) => e.exercise).toSet().length, r.exercises.length); }
    });
    test('cargas de barra: barra de 20 + discos, redondeo hacia abajo', () {
      final p = Profile(equipment: ['Barra']); final bench = exerciseByName('Press de banca con barra');
      expect(roundDown(83.7, p, 0.0, bench), 82.5);
      expect(loadsFor(p, bench).first, 20);
      expect(loadsFor(p, exerciseByName('Prensa de piernas 45°')).first, 5);
    });
  });

  group('Seguimiento', () {
    test('racha de días: los días de descanso no rompen; un día previsto sin entrenar sí', () {
      final p = Profile(days: [1, 3, 5]);
      Workout w(String d) => Workout(name: 'x', startedAt: parseDay(d).add(const Duration(hours: 18)), status: 'done');
      // Semana del 30 nov 2026 (lunes): entrena L y X; hoy es viernes 4 (aún sin entrenar).
      expect(dayStreak([w('2026-11-30'), w('2026-12-02')], p, today: '2026-12-04'), greaterThanOrEqualTo(5));
      expect(dayStreak([w('2026-12-02')], p, today: '2026-12-04'), 3); // el lunes previsto no se entrenó
    });
    test('logros: primer entreno', () {
      final w = Workout(name: 'x', startedAt: DateTime(2026, 12, 1, 18), status: 'done');
      final a = achievements(done: [w], sets: const [], p: Profile(), checkins: const []);
      expect(a.firstWhere((x) => x.id == 'first').done, isTrue);
      expect(a.firstWhere((x) => x.id == 'w10').done, isFalse);
    });
  });

  group('Visión v3: verificación', () {
    List<num> scene(int seed, [double noise = 0]) { final r = math.Random(seed), n = math.Random(seed + 99); return [for (var i = 0; i < 768; i++) 50 + 150 * r.nextDouble() + (n.nextDouble() - 0.5) * noise]; }
    test('huella del lugar: mismo puesto ≈ 1, otro puesto ≈ 0', () {
      final a = SceneFingerprint.fromGray(scene(1))!, b = SceneFingerprint.fromGray(scene(1, 20))!, c = SceneFingerprint.fromGray(scene(2))!;
      expect(a.similarity(b), greaterThan(0.9));
      expect(a.similarity(c).abs(), lessThan(0.35));
      expect(SceneFingerprint.decode(a.encode())!.similarity(a), closeTo(1, 1e-5));
    });
    test('otro puesto bloquea el conteo; el mismo lo confirma', () {
      final stored = SceneFingerprint.fromGray(scene(1))!;
      final same = Verifier(exerciseByName('Prensa de piernas 45°')!, stored: stored);
      for (var i = 0; i < 4; i++) { same.addScene(SceneSample(gray: scene(1, 15))); }
      expect(same.place, Check.ok); expect(same.blockReason, isNull);
      final other = Verifier(exerciseByName('Prensa de piernas 45°')!, stored: stored);
      for (var i = 0; i < 4; i++) { other.addScene(SceneSample(gray: scene(7, 15))); }
      expect(other.place, Check.fail); expect(other.blockReason, isNotNull);
    });
    test('el clasificador detecta barra cuando el ejercicio es con mancuernas → no cuenta', () {
      final v = Verifier(exerciseByName('Press banca plano con mancuernas')!);
      for (var i = 0; i < 6; i++) { v.addScene(const SceneSample(hands: [('barbell', 0.8), ('dumbbell', 0.02)])); }
      expect(v.equipment, Check.fail); expect(v.blockReason, contains('barra'));
      final ok = Verifier(exerciseByName('Press banca plano con mancuernas')!);
      for (var i = 0; i < 6; i++) { ok.addScene(const SceneSample(hands: [('dumbbell', 0.7)])); }
      expect(ok.equipment, Check.ok);
    });
  });

  group('Visión v3: motores por equipo', () {
    test('cada ejercicio elige su motor según equipo y postura', () {
      expect(motionFor(exerciseByName('Press de pecho en máquina')!)!.key, 'press_seat');
      expect(motionFor(exerciseByName('Remo sentado en polea agarre estrecho')!)!.key, 'row_seat');
      expect(motionFor(exerciseByName('Prensa de piernas 45°')!)!.key, 'leg_press');
      expect(motionFor(exerciseByName('Curl femoral sentado')!)!.key, 'leg_curl_seat');
      expect(motionFor(exerciseByName('Contractor de pecho (pec deck)')!)!.key, 'fly_stand');
      expect(motionFor(exerciseByName('Press de banca con barra')!)!.key, 'press_h');
    });
    test('press en máquina (sentado, codo) cuenta 8 reps', () {
      final m = motions['press_seat']!; final e = RepEngine(m, heightM: 1.78);
      final sim = Simulator(m, reps: 8);
      for (final f in sim.frames()) { e.push(f); }
      expect(e.reps.length, 8, reason: '${e.rejected}');
    });
    for (final key in ['press_seat', 'row_seat', 'pushdown', 'pulldown', 'fly_stand', 'leg_ext', 'hip_abd']) {
      test('$key: mover los brazos al azar no cuenta', () {
        var total = 0;
        for (final seed in [1, 2, 3]) { final e = RepEngine(motions[key]!, heightM: 1.78); for (final f in armWaving(seconds: 40, seed: seed)) { e.push(f); } total += e.reps.length; }
        expect(total, lessThanOrEqualTo(1), reason: '$key contó $total');
      });
    }
  });
}

// Evita el aviso de importación sin usar si cambian las pruebas.
// ignore: unused_element
PoseFrame _unused() => const PoseFrame(0, []);
