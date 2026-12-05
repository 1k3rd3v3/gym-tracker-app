import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/data/models.dart';
import 'package:gym_tracker/data/repo.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  Future<Repo> mem() async => Repo(await databaseFactoryFfi.openDatabase(inMemoryDatabasePath, options: Repo.options(singleInstance: false)));

  test('rutinas: guardar, editar, borrar (borrado lógico) y reordenar', () async {
    final r = await mem();
    final a = Routine(name: 'A'); a.exercises.add(RoutineExercise(routineId: a.id, exercise: 'Curl martillo'));
    final b = Routine(name: 'B', position: 1);
    await r.saveRoutine(a); await r.saveRoutine(b);
    expect((await r.routines()).map((x) => x.name), ['A', 'B']);
    a.exercises.clear(); await r.saveRoutine(a);
    expect((await r.routines()).first.exercises, isEmpty);
    await r.reorderRoutines([b, a]);
    expect((await r.routines()).map((x) => x.name), ['B', 'A']);
    await r.deleteRoutine(b.id);
    expect((await r.routines()).map((x) => x.name), ['A']);
  });

  test('entrenos: guardar, editar series y borrar', () async {
    final r = await mem();
    final w = Workout(name: 'Torso', startedAt: DateTime(2026, 12, 1, 18), status: 'done');
    w.sets.add(WorkoutSet(workoutId: w.id, exercise: 'Curl martillo', kg: 12, reps: 10, done: true));
    await r.saveWorkout(w);
    var l = await r.workouts(); expect(l.single.sets.single.reps, 10);
    l.single.sets.single.reps = 12; await r.saveWorkout(l.single);
    l = await r.workouts(); expect(l.single.sets.single.reps, 12);
    await r.deleteWorkout(w.id); expect(await r.workouts(), isEmpty);
  });

  test('fusionar un entreno más reciente no borra sus series (sin cascada)', () async {
    final a = await mem(), b = await mem();
    final w = Workout(name: 'X', startedAt: DateTime(2026, 12, 1), status: 'done');
    w.sets.add(WorkoutSet(workoutId: w.id, exercise: 'Curl martillo', kg: 10, reps: 10, done: true));
    await a.saveWorkout(w); await b.merge((await a.dump()).cast<String, dynamic>());
    await Future.delayed(const Duration(milliseconds: 5));
    final bw = (await b.workouts()).single..notes = 'editado'; await b.db.update('workout', {...bw.toMap()}, where: 'id = ?', whereArgs: [bw.id]);
    await a.merge((await b.dump()).cast<String, dynamic>());
    final aw = (await a.workouts()).single; expect(aw.notes, 'editado'); expect(aw.sets.length, 1);
  });

  test('sincronización: la fila más reciente gana, también los borrados', () async {
    final a = await mem(), b = await mem();
    final w = Workout(name: 'X', startedAt: DateTime(2026, 12, 1), status: 'done');
    await a.saveWorkout(w);
    await b.merge((await a.dump()).cast<String, dynamic>());
    expect((await b.workouts()).length, 1);
    await Future.delayed(const Duration(milliseconds: 5));
    await b.deleteWorkout(w.id);
    final n = await a.merge((await b.dump()).cast<String, dynamic>());
    expect(n, greaterThan(0));
    expect(await a.workouts(), isEmpty);
  });
}
