import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/data/library.dart';
import 'package:gym_tracker/data/models.dart';
import 'package:gym_tracker/science/splits.dart';
import 'package:gym_tracker/science/training.dart';

Workout session(String day, String ex, double kg, List<int> reps, {double rir = 1}) {
  final w = Workout(name: 'T', startedAt: parseDay(day).add(const Duration(hours: 18)), endedAt: parseDay(day).add(const Duration(hours: 19)), status: 'done');
  for (var i = 0; i < reps.length; i++) { w.sets.add(WorkoutSet(workoutId: w.id, exercise: ex, setOrder: i, kg: kg, reps: reps[i], rir: rir, done: true)); }
  return w;
}

void main() {
  test('tabla RIR: 1 rep = 100 %, 10 reps ≈ 74 %', () {
    expect(pct(1), 1.0);
    expect(pct(10), closeTo(0.739, 0.001));
    expect(e1rm(30, 8, 2), closeTo(30 / 0.739, 0.01));
  });

  test('todas las divisiones usan ejercicios de la biblioteca y FBEOD es en días alternos', () {
    for (final t in splits) {
      for (final d in t.days) { for (final s in d.slots) { expect(exerciseByName(s.ex), isNotNull, reason: '${t.id}: ${s.ex}'); } }
      expect(t.pros.length, greaterThanOrEqualTo(3)); expect(t.cons.length, greaterThanOrEqualTo(3));
    }
    expect(splitById('fbeod').everyOtherDay, isTrue);
    expect(splits.length, greaterThanOrEqualTo(10));
  });

  test('el nivel cambia volumen y esfuerzo del plan', () {
    final nov = generateRoutines(splitById('ul4'), Profile(trainingMonths: 3));
    final adv = generateRoutines(splitById('ul4'), Profile(trainingMonths: 60));
    int sets(List<Routine> r) => r.fold(0, (a, x) => a + x.totalSets);
    expect(sets(nov), lessThan(sets(adv)));
    expect(nov.first.exercises.first.rir, greaterThan(adv.first.exercises.first.rir));
  });

  test('progresión doble: todas las series al máximo → sube un escalón de mancuerna', () {
    final p = Profile(dbIncrement: 2, dbMin: 2, dbMax: 40);
    final sets = flatSets([session('2026-11-30', benchExercise, 30, [10, 10, 10])]);
    final re = RoutineExercise(routineId: 'r', exercise: benchExercise, sets: 3, repMin: 5, repMax: 10, rir: 1);
    final rx = prescribe(re, p, sets, today: '2026-12-03');
    expect(rx.kg, 32);
  });

  test('Kalman: fuerza que sube 1 % por semana se detecta como subida', () {
    final ws = [for (var i = 0; i < 10; i++) session(addDays('2026-09-01', 7 * i), benchExercise, 30 * (1 + 0.01 * i), [8, 8, 8])];
    final k = strength(benchExercise, flatSets(ws), today: '2026-11-10')!;
    expect(k.weeklyPct, greaterThan(0.4));
    expect(plateau(benchExercise, flatSets(ws), today: '2026-11-10').status, 'sube');
  });

  test('carga redondeada siempre a una mancuerna disponible', () {
    final p = Profile(dbIncrement: 2.5, dbMin: 5, dbMax: 40);
    expect(roundDown(23.9, p), 22.5);
    expect(p.dumbbells.contains(roundDown(31, p)), isTrue);
  });

  test('mesociclo: la última semana del bloque es descarga', () {
    final m = mesoWeek('2026-11-02', Level.intermedio, '2026-12-07'); // 5 semanas después → semana 6 de 6
    expect(m.deload, isTrue);
    expect(mesoWeek('2026-11-02', Level.intermedio, '2026-11-03').rirShift, 1);
  });

  test('sRPE: RPE × minutos y monotonía', () {
    final w = session('2026-12-01', benchExercise, 30, [8, 8])..srpe = 8;
    expect(sessionLoad(w), 8 * 60);
    final weeks = loadWeeks([w], today: '2026-12-03', n: 2);
    expect(weeks.last.total, 480);
    expect(weeks.last.monotony, greaterThan(0));
  });

  test('volumen fraccional: principal 1, secundario 0,5', () {
    final m = muscleSets(flatSets([session('2026-12-01', benchExercise, 30, [8, 8, 8])]), '2026-11-30', '2026-12-06');
    expect(m['Pecho'], 3); expect(m['Tríceps'], 1.5); expect(m['Hombro'], 1.5);
  });
}
