import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/data/models.dart';
import 'package:gym_tracker/data/repo.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  test('una base de datos v1 se actualiza a v2 sin perder datos', () async {
    final dir = await Directory.systemTemp.createTemp('tl'); final path = '${dir.path}/v1.db';
    // Esquema y datos de la versión 1 (la publicada antes de TechLift).
    final v1 = await databaseFactoryFfi.openDatabase(path, options: OpenDatabaseOptions(version: 1, onCreate: (db, v) async {
      await db.execute('''CREATE TABLE profile(id TEXT PRIMARY KEY, name TEXT, sex TEXT, goal TEXT, split TEXT, theme TEXT, birth_year INTEGER, bench_reps INTEGER, height_cm REAL, db_increment REAL, db_min REAL, db_max REAL,
        weight_kg REAL, bench_kg REAL, goal_weight_kg REAL, bench_goal_kg REAL, training_months INTEGER, days TEXT, terms_at TEXT, camera_at TEXT, pin_hash TEXT, pin_salt TEXT, created_at TEXT,
        voice INTEGER, count_voice INTEGER, show_camera_image INTEGER, updated_at TEXT, deleted INTEGER DEFAULT 0)''');
      await db.execute('CREATE TABLE routine(id TEXT PRIMARY KEY, name TEXT NOT NULL, notes TEXT, position INTEGER, updated_at TEXT, deleted INTEGER DEFAULT 0)');
      await db.execute('CREATE TABLE kv(k TEXT PRIMARY KEY, v TEXT, updated_at TEXT, deleted INTEGER DEFAULT 0)');
    }));
    await v1.insert('profile', {'id': 'me', 'name': 'Atleta', 'split': 'ul4', 'days': '[1,2,4,5]', 'height_cm': 180, 'training_months': 30, 'deleted': 0});
    await v1.insert('routine', {'id': 'r1', 'name': 'Torso A', 'position': 0, 'deleted': 0});
    await v1.close();
    // Abrir con la versión actual: migra.
    final repo = Repo(await databaseFactoryFfi.openDatabase(path, options: Repo.options(singleInstance: false)));
    final p = (await repo.profile())!;
    expect(p.name, 'Atleta'); expect(p.heightCm, 180);
    expect(p.equipment, isNotEmpty); expect(p.barKg, 20);
    p.equipment = ['Barra', 'Máquina']; await repo.saveProfile(p);
    expect((await repo.profile())!.equipment, ['Barra', 'Máquina']);
    final r = await repo.db.query('routine'); expect(r.single['name'], 'Torso A');
    await repo.saveCustomExercise('Mi máquina', '{"name":"Mi máquina","group":"Pecho"}');
    expect((await repo.customExercises()).single['name'], 'Mi máquina');
    await repo.db.close(); await dir.delete(recursive: true);
  });
}
