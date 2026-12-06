// Repositorio SQL: esquema, migraciones y operaciones (rutinas, entrenamientos, series, cuerpo y diario).
// Borrado lógico (`deleted = 1`) para que los borrados viajen en la sincronización; `purge()` los elimina de verdad.
import 'dart:convert';
import 'package:sqflite_common/sqlite_api.dart';
import 'db_factory.dart';
import 'models.dart';

const schemaVersion = 2;
const _schema = [
  '''CREATE TABLE profile(id TEXT PRIMARY KEY, name TEXT, sex TEXT, goal TEXT, split TEXT, theme TEXT, birth_year INTEGER, bench_reps INTEGER, height_cm REAL, db_increment REAL, db_min REAL, db_max REAL,
     weight_kg REAL, bench_kg REAL, goal_weight_kg REAL, bench_goal_kg REAL, training_months INTEGER, days TEXT, terms_at TEXT, camera_at TEXT, pin_hash TEXT, pin_salt TEXT, created_at TEXT,
     voice INTEGER, count_voice INTEGER, show_camera_image INTEGER, updated_at TEXT, deleted INTEGER DEFAULT 0, equipment TEXT, bar_kg REAL, bar_inc REAL, machine_inc REAL, cable_inc REAL, weekly_goal INTEGER)''',
  'CREATE TABLE routine(id TEXT PRIMARY KEY, name TEXT NOT NULL, notes TEXT, position INTEGER, updated_at TEXT, deleted INTEGER DEFAULT 0, folder TEXT)',
  '''CREATE TABLE routine_exercise(id TEXT PRIMARY KEY, routine_id TEXT NOT NULL REFERENCES routine(id) ON DELETE CASCADE, exercise TEXT NOT NULL, position INTEGER, sets INTEGER, rep_min INTEGER, rep_max INTEGER,
     rir INTEGER, rest_s INTEGER, superset INTEGER, notes TEXT, updated_at TEXT, deleted INTEGER DEFAULT 0)''',
  'CREATE TABLE workout(id TEXT PRIMARY KEY, routine_id TEXT, name TEXT, started_at TEXT NOT NULL, ended_at TEXT, srpe REAL, notes TEXT, status TEXT, updated_at TEXT, deleted INTEGER DEFAULT 0)',
  '''CREATE TABLE workout_set(id TEXT PRIMARY KEY, workout_id TEXT NOT NULL REFERENCES workout(id) ON DELETE CASCADE, exercise TEXT NOT NULL, ex_order INTEGER, set_order INTEGER, kind TEXT,
     kg REAL, reps INTEGER, rir REAL, rpe REAL, done INTEGER, cam_json TEXT, updated_at TEXT, deleted INTEGER DEFAULT 0)''',
  'CREATE TABLE body(date TEXT PRIMARY KEY, weight_kg REAL, waist_cm REAL, bodyfat REAL, updated_at TEXT, deleted INTEGER DEFAULT 0)',
  'CREATE TABLE checkin(date TEXT PRIMARY KEY, sleep INTEGER, energy INTEGER, soreness INTEGER, joints INTEGER, updated_at TEXT, deleted INTEGER DEFAULT 0)',
  'CREATE TABLE kv(k TEXT PRIMARY KEY, v TEXT, updated_at TEXT, deleted INTEGER DEFAULT 0)',
  'CREATE TABLE custom_exercise(name TEXT PRIMARY KEY, json TEXT NOT NULL, updated_at TEXT, deleted INTEGER DEFAULT 0)',
  'CREATE INDEX ix_set_workout ON workout_set(workout_id)',
  'CREATE INDEX ix_set_exercise ON workout_set(exercise)',
  'CREATE INDEX ix_workout_started ON workout(started_at)',
];
const syncTables = {'profile': 'id', 'routine': 'id', 'routine_exercise': 'id', 'workout': 'id', 'workout_set': 'id', 'body': 'date', 'checkin': 'date', 'kv': 'k', 'custom_exercise': 'name'};
/// Migraciones: cada versión añade columnas o tablas sin perder datos.
const _migrations = <int, List<String>>{
  2: [
    'ALTER TABLE profile ADD COLUMN equipment TEXT', 'ALTER TABLE profile ADD COLUMN bar_kg REAL', 'ALTER TABLE profile ADD COLUMN bar_inc REAL', 'ALTER TABLE profile ADD COLUMN machine_inc REAL',
    'ALTER TABLE profile ADD COLUMN cable_inc REAL', 'ALTER TABLE profile ADD COLUMN weekly_goal INTEGER', 'ALTER TABLE routine ADD COLUMN folder TEXT',
    'CREATE TABLE IF NOT EXISTS custom_exercise(name TEXT PRIMARY KEY, json TEXT NOT NULL, updated_at TEXT, deleted INTEGER DEFAULT 0)',
  ],
};

/// Actualiza la fila si existe y si no la inserta. (INSERT OR REPLACE borraría la fila antes de insertarla y,
/// con ON DELETE CASCADE, también sus hijos: por ejemplo, todas las series de un entreno.)
Future<void> upsert(DatabaseExecutor x, String table, Map<String, Object?> row) async {
  final key = syncTables[table]!;
  final n = await x.update(table, row, where: '$key = ?', whereArgs: [row[key]]);
  if (n == 0) await x.insert(table, row);
}

class Repo {
  final Database db;
  Repo(this.db);

  static Future<Repo> open({String name = 'gymtracker.db'}) async => Repo(await openAppDatabase(name, options()));
  static OpenDatabaseOptions options({bool singleInstance = true}) => OpenDatabaseOptions(version: schemaVersion, singleInstance: singleInstance, onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'), onCreate: (db, v) async { for (final s in _schema) { await db.execute(s); } },
      onUpgrade: (db, from, to) async { for (var v = from + 1; v <= to; v++) { for (final s in _migrations[v] ?? const <String>[]) { await db.execute(s); } } });

  // ── Perfil ──
  Future<Profile?> profile() async { final r = await db.query('profile', where: "id = 'me' AND deleted = 0"); return r.isEmpty ? null : Profile.fromMap(r.first); }
  Future<void> saveProfile(Profile p) => upsert(db, 'profile', p.toMap());

  // ── Ejercicios propios ──
  Future<List<Map<String, dynamic>>> customExercises() async => [for (final r in await db.query('custom_exercise', where: 'deleted = 0')) (jsonDecode(r['json'] as String) as Map).cast<String, dynamic>()];
  Future<void> saveCustomExercise(String name, String json) => upsert(db, 'custom_exercise', {'name': name, 'json': json, 'updated_at': nowIso(), 'deleted': 0});
  Future<void> deleteCustomExercise(String name) => db.update('custom_exercise', {'deleted': 1, 'updated_at': nowIso()}, where: 'name = ?', whereArgs: [name]);

  // ── Clave-valor ──
  Future<String?> kv(String k) async { final r = await db.query('kv', where: 'k = ? AND deleted = 0', whereArgs: [k]); return r.isEmpty ? null : r.first['v'] as String?; }
  Future<void> setKv(String k, String v) => db.insert('kv', {'k': k, 'v': v, 'updated_at': nowIso(), 'deleted': 0}, conflictAlgorithm: ConflictAlgorithm.replace);

  // ── Rutinas ──
  Future<List<Routine>> routines() async {
    final rs = (await db.query('routine', where: 'deleted = 0', orderBy: 'position, name')).map(Routine.fromMap).toList();
    final ex = (await db.query('routine_exercise', where: 'deleted = 0', orderBy: 'position')).map(RoutineExercise.fromMap).toList();
    for (final r in rs) { r.exercises = ex.where((e) => e.routineId == r.id).toList(); }
    return rs;
  }
  /// Guarda la rutina y sustituye su lista de ejercicios (los quitados quedan como borrados).
  Future<void> saveRoutine(Routine r) => db.transaction((tx) async {
    await upsert(tx, 'routine', r.toMap());
    final keep = <String>{};
    for (var i = 0; i < r.exercises.length; i++) { final e = r.exercises[i]..position = i..routineId = r.id; keep.add(e.id); await upsert(tx, 'routine_exercise', e.toMap()); }
    final old = await tx.query('routine_exercise', columns: ['id'], where: 'routine_id = ? AND deleted = 0', whereArgs: [r.id]);
    for (final o in old) { if (!keep.contains(o['id'])) await tx.update('routine_exercise', {'deleted': 1, 'updated_at': nowIso()}, where: 'id = ?', whereArgs: [o['id']]); }
  });
  Future<void> deleteRoutine(String id) => db.transaction((tx) async {
    await tx.update('routine', {'deleted': 1, 'updated_at': nowIso()}, where: 'id = ?', whereArgs: [id]);
    await tx.update('routine_exercise', {'deleted': 1, 'updated_at': nowIso()}, where: 'routine_id = ?', whereArgs: [id]);
  });
  Future<void> reorderRoutines(List<Routine> rs) => db.transaction((tx) async { for (var i = 0; i < rs.length; i++) { await tx.update('routine', {'position': i, 'updated_at': nowIso()}, where: 'id = ?', whereArgs: [rs[i].id]); } });

  // ── Entrenamientos ──
  Future<List<Workout>> workouts() async {
    final ws = (await db.query('workout', where: 'deleted = 0', orderBy: 'started_at DESC')).map(Workout.fromMap).toList();
    final ss = (await db.query('workout_set', where: 'deleted = 0', orderBy: 'ex_order, set_order')).map(WorkoutSet.fromMap).toList();
    final by = <String, List<WorkoutSet>>{};
    for (final s in ss) { (by[s.workoutId] ??= []).add(s); }
    for (final w in ws) { w.sets = by[w.id] ?? []; }
    return ws;
  }
  Future<void> saveWorkout(Workout w) => db.transaction((tx) async {
    await upsert(tx, 'workout', w.toMap());
    final keep = <String>{};
    for (final s in w.sets) { s.workoutId = w.id; keep.add(s.id); await upsert(tx, 'workout_set', s.toMap()); }
    final old = await tx.query('workout_set', columns: ['id'], where: 'workout_id = ? AND deleted = 0', whereArgs: [w.id]);
    for (final o in old) { if (!keep.contains(o['id'])) await tx.update('workout_set', {'deleted': 1, 'updated_at': nowIso()}, where: 'id = ?', whereArgs: [o['id']]); }
  });
  Future<void> saveSet(WorkoutSet s) => upsert(db, 'workout_set', s.toMap());
  Future<void> deleteWorkout(String id) => db.transaction((tx) async {
    await tx.update('workout', {'deleted': 1, 'updated_at': nowIso()}, where: 'id = ?', whereArgs: [id]);
    await tx.update('workout_set', {'deleted': 1, 'updated_at': nowIso()}, where: 'workout_id = ?', whereArgs: [id]);
  });

  // ── Cuerpo y diario ──
  Future<List<BodyLog>> body() async => (await db.query('body', where: 'deleted = 0', orderBy: 'date')).map(BodyLog.fromMap).toList();
  Future<void> saveBody(BodyLog b) => upsert(db, 'body', b.toMap());
  Future<void> deleteBody(String date) => db.update('body', {'deleted': 1, 'updated_at': nowIso()}, where: 'date = ?', whereArgs: [date]);
  Future<List<Checkin>> checkins() async => (await db.query('checkin', where: 'deleted = 0', orderBy: 'date')).map(Checkin.fromMap).toList();
  Future<void> saveCheckin(Checkin c) => upsert(db, 'checkin', c.toMap());

  // ── Copia, sincronización y borrado ──
  /// Todas las filas (incluidos los borrados lógicos) de cada tabla, para copia de seguridad o sincronización.
  Future<Map<String, List<Map<String, Object?>>>> dump() async => {for (final t in syncTables.keys) t: await db.query(t)};
  /// Fusión fila a fila: gana la versión con `updated_at` más reciente. Devuelve cuántas filas cambiaron.
  Future<int> merge(Map<String, dynamic> data) async {
    var n = 0;
    await db.transaction((tx) async {
      for (final t in syncTables.keys) {
        final key = syncTables[t]!; final rows = (data[t] as List?) ?? const [];
        for (final r in rows) {
          final row = Map<String, Object?>.from(r as Map);
          final cur = await tx.query(t, columns: ['updated_at'], where: '$key = ?', whereArgs: [row[key]]);
          if (cur.isEmpty || ((row['updated_at'] as String?) ?? '').compareTo((cur.first['updated_at'] as String?) ?? '') > 0) { await upsert(tx, t, row); n++; }
        }
      }
    });
    return n;
  }
  Future<String> exportJson() async => jsonEncode({'app': 'techlift', 'schema': schemaVersion, 'exportado': nowIso(), 'tablas': await dump()});
  Future<void> purge() => db.transaction((tx) async { for (final t in syncTables.keys) { await tx.delete(t, where: 'deleted = 1'); } });
  Future<void> wipe() => db.transaction((tx) async { for (final t in syncTables.keys) { await tx.delete(t); } });
}
