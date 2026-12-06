// Modelos de datos (una sola persona: el perfil es único). Todos los registros llevan `updated_at` y `deleted`
// (borrado lógico) para poder sincronizar entre tus dispositivos sin perder ni duplicar nada.
import 'dart:convert';
import 'dart:math';

final _rnd = Random.secure();
String newId() {
  final b = List<int>.generate(16, (_) => _rnd.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40; b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}
String nowIso() => DateTime.now().toUtc().toIso8601String();
String dayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseDay(String s) { final p = s.split('-').map(int.parse).toList(); return DateTime(p[0], p[1], p[2]); }
DateTime mondayOf(DateTime d) { final x = DateTime(d.year, d.month, d.day); return x.subtract(Duration(days: x.weekday - 1)); }

enum Level { novato, intermedio, avanzado }
extension LevelX on Level {
  String get label => const {Level.novato: 'Novato', Level.intermedio: 'Intermedio', Level.avanzado: 'Avanzado'}[this]!;
}

class Profile {
  String name, sex, goal, split, theme;
  int? birthYear, benchReps;
  double heightCm, dbIncrement, dbMin, dbMax;
  double? weightKg, benchKg, goalWeightKg, benchGoalKg;
  int trainingMonths;
  List<int> days; // 1 = lunes … 7 = domingo
  String? termsAt, cameraAt, pinHash, pinSalt, createdAt;
  bool voice, countVoice, showCameraImage;
  /// Equipo disponible y saltos de carga por tipo (barra: total; máquina y polea: por placa).
  List<String> equipment;
  double barKg, barIncrement, machineIncrement, cableIncrement;
  int weeklyGoal; // entrenos por semana para la racha
  Profile({List<String>? equipment, this.barKg = 20, this.barIncrement = 2.5, this.machineIncrement = 5, this.cableIncrement = 2.5, this.weeklyGoal = 0, this.name = '', this.sex = 'h', this.goal = 'hipertrofia', this.split = 'ul4', this.theme = 'dark', this.birthYear, this.benchReps, this.heightCm = 178, this.dbIncrement = 2, this.dbMin = 2, this.dbMax = 40, this.weightKg, this.benchKg, this.goalWeightKg, this.benchGoalKg = 100, this.trainingMonths = 24, List<int>? days, this.termsAt, this.cameraAt, this.pinHash, this.pinSalt, this.createdAt, this.voice = true, this.countVoice = true, this.showCameraImage = true}) : days = days ?? [1, 2, 4, 5], equipment = equipment ?? ['Mancuernas', 'Peso corporal', 'Disco'];
  Set<String> get gear => {...equipment, 'Peso corporal'};
  int get goalPerWeek => weeklyGoal > 0 ? weeklyGoal : days.length;

  Level get level => trainingMonths < 12 ? Level.novato : trainingMonths < 36 ? Level.intermedio : Level.avanzado;
  int? get age => birthYear == null ? null : DateTime.now().year - birthYear!;
  /// Mancuernas disponibles (de la mínima a la máxima con el salto elegido).
  List<double> get dumbbells { final out = <double>[]; for (double k = dbMin; k <= dbMax + 1e-9; k += dbIncrement) { out.add((k * 100).round() / 100); } return out; }
  double roundDb(double kg) { final l = dumbbells; if (l.isEmpty) return kg; return l.reduce((a, b) => (a - kg).abs() <= (b - kg).abs() ? a : b); }

  Map<String, Object?> toMap() => {
    'id': 'me', 'name': name, 'sex': sex, 'goal': goal, 'split': split, 'theme': theme, 'birth_year': birthYear, 'bench_reps': benchReps, 'height_cm': heightCm,
    'db_increment': dbIncrement, 'db_min': dbMin, 'db_max': dbMax, 'weight_kg': weightKg, 'bench_kg': benchKg, 'goal_weight_kg': goalWeightKg, 'bench_goal_kg': benchGoalKg,
    'training_months': trainingMonths, 'days': jsonEncode(days), 'terms_at': termsAt, 'camera_at': cameraAt, 'pin_hash': pinHash, 'pin_salt': pinSalt, 'created_at': createdAt ?? nowIso(),
    'voice': voice ? 1 : 0, 'count_voice': countVoice ? 1 : 0, 'show_camera_image': showCameraImage ? 1 : 0, 'updated_at': nowIso(), 'deleted': 0,
    'equipment': jsonEncode(equipment), 'bar_kg': barKg, 'bar_inc': barIncrement, 'machine_inc': machineIncrement, 'cable_inc': cableIncrement, 'weekly_goal': weeklyGoal,
  };
  static Profile fromMap(Map<String, Object?> m) => Profile(
    name: (m['name'] ?? '') as String, sex: (m['sex'] ?? 'h') as String, goal: (m['goal'] ?? 'hipertrofia') as String, split: (m['split'] ?? 'ul4') as String, theme: (m['theme'] ?? 'dark') as String,
    birthYear: m['birth_year'] as int?, benchReps: m['bench_reps'] as int?, heightCm: _d(m['height_cm']) ?? 178, dbIncrement: _d(m['db_increment']) ?? 2, dbMin: _d(m['db_min']) ?? 2, dbMax: _d(m['db_max']) ?? 40,
    weightKg: _d(m['weight_kg']), benchKg: _d(m['bench_kg']), goalWeightKg: _d(m['goal_weight_kg']), benchGoalKg: _d(m['bench_goal_kg']) ?? 100, trainingMonths: (m['training_months'] as int?) ?? 24,
    days: m['days'] == null ? null : (jsonDecode(m['days'] as String) as List).cast<int>(), termsAt: m['terms_at'] as String?, cameraAt: m['camera_at'] as String?, pinHash: m['pin_hash'] as String?, pinSalt: m['pin_salt'] as String?,
    createdAt: m['created_at'] as String?, voice: (m['voice'] ?? 1) == 1, countVoice: (m['count_voice'] ?? 1) == 1, showCameraImage: (m['show_camera_image'] ?? 1) == 1,
    equipment: m['equipment'] == null ? null : (jsonDecode(m['equipment'] as String) as List).cast<String>(), barKg: _d(m['bar_kg']) ?? 20, barIncrement: _d(m['bar_inc']) ?? 2.5,
    machineIncrement: _d(m['machine_inc']) ?? 5, cableIncrement: _d(m['cable_inc']) ?? 2.5, weeklyGoal: (m['weekly_goal'] as int?) ?? 0);
}

double? _d(Object? v) => v == null ? null : (v as num).toDouble();

class RoutineExercise {
  String id, routineId, exercise, notes;
  int position, sets, repMin, repMax, rir, restS;
  bool superset;
  RoutineExercise({String? id, required this.routineId, required this.exercise, this.position = 0, this.sets = 3, this.repMin = 8, this.repMax = 12, this.rir = 1, this.restS = 120, this.superset = false, this.notes = ''}) : id = id ?? newId();
  Map<String, Object?> toMap() => {'id': id, 'routine_id': routineId, 'exercise': exercise, 'position': position, 'sets': sets, 'rep_min': repMin, 'rep_max': repMax, 'rir': rir, 'rest_s': restS, 'superset': superset ? 1 : 0, 'notes': notes, 'updated_at': nowIso(), 'deleted': 0};
  static RoutineExercise fromMap(Map<String, Object?> m) => RoutineExercise(id: m['id'] as String, routineId: m['routine_id'] as String, exercise: m['exercise'] as String, position: (m['position'] as int?) ?? 0, sets: (m['sets'] as int?) ?? 3, repMin: (m['rep_min'] as int?) ?? 8, repMax: (m['rep_max'] as int?) ?? 12, rir: (m['rir'] as int?) ?? 1, restS: (m['rest_s'] as int?) ?? 120, superset: m['superset'] == 1, notes: (m['notes'] ?? '') as String);
  RoutineExercise copy({String? routineId}) => RoutineExercise(routineId: routineId ?? this.routineId, exercise: exercise, position: position, sets: sets, repMin: repMin, repMax: repMax, rir: rir, restS: restS, superset: superset, notes: notes);
}

class Routine {
  String id, name, notes, folder;
  int position;
  List<RoutineExercise> exercises;
  Routine({String? id, required this.name, this.notes = '', this.folder = '', this.position = 0, List<RoutineExercise>? exercises}) : id = id ?? newId(), exercises = exercises ?? [];
  Map<String, Object?> toMap() => {'id': id, 'name': name, 'notes': notes, 'folder': folder, 'position': position, 'updated_at': nowIso(), 'deleted': 0};
  static Routine fromMap(Map<String, Object?> m) => Routine(id: m['id'] as String, name: m['name'] as String, notes: (m['notes'] ?? '') as String, folder: (m['folder'] ?? '') as String, position: (m['position'] as int?) ?? 0);
  int get totalSets => exercises.fold(0, (a, e) => a + e.sets);
  int get minutes => (exercises.fold<int>(0, (a, e) => a + e.sets * (e.restS + 45)) / 60).round();
}

class WorkoutSet {
  String id, workoutId, exercise, kind;
  int exOrder, setOrder, reps;
  double kg;
  double? rir, rpe;
  bool done;
  Map<String, dynamic>? cam;
  WorkoutSet({String? id, required this.workoutId, required this.exercise, this.exOrder = 0, this.setOrder = 0, this.kind = 'normal', this.kg = 0, this.reps = 0, this.rir, this.rpe, this.done = false, this.cam}) : id = id ?? newId();
  Map<String, Object?> toMap() => {'id': id, 'workout_id': workoutId, 'exercise': exercise, 'ex_order': exOrder, 'set_order': setOrder, 'kind': kind, 'kg': kg, 'reps': reps, 'rir': rir, 'rpe': rpe, 'done': done ? 1 : 0, 'cam_json': cam == null ? null : jsonEncode(cam), 'updated_at': nowIso(), 'deleted': 0};
  static WorkoutSet fromMap(Map<String, Object?> m) => WorkoutSet(id: m['id'] as String, workoutId: m['workout_id'] as String, exercise: m['exercise'] as String, exOrder: (m['ex_order'] as int?) ?? 0, setOrder: (m['set_order'] as int?) ?? 0, kind: (m['kind'] ?? 'normal') as String, kg: _d(m['kg']) ?? 0, reps: (m['reps'] as int?) ?? 0, rir: _d(m['rir']), rpe: _d(m['rpe']), done: m['done'] == 1, cam: m['cam_json'] == null ? null : jsonDecode(m['cam_json'] as String) as Map<String, dynamic>);
  bool get warmup => kind == 'warmup';
  bool get drop => kind == 'drop';
  bool get failure => kind == 'failure';
  /// Letra de la serie como en Hevy: C (calentamiento), D (descendente), F (al fallo) o el número.
  String label(int n) => switch (kind) { 'warmup' => 'C', 'drop' => 'D', 'failure' => 'F', _ => '$n' };
  double get rpeOrFromRir => rpe ?? (rir != null ? (10 - rir!).clamp(5, 10).toDouble() : 8);
}

class Workout {
  String id, name, notes, status;
  String? routineId;
  DateTime startedAt;
  DateTime? endedAt;
  double? srpe;
  List<WorkoutSet> sets;
  Workout({String? id, this.routineId, required this.name, required this.startedAt, this.endedAt, this.srpe, this.notes = '', this.status = 'active', List<WorkoutSet>? sets}) : id = id ?? newId(), sets = sets ?? [];
  Map<String, Object?> toMap() => {'id': id, 'routine_id': routineId, 'name': name, 'started_at': startedAt.toUtc().toIso8601String(), 'ended_at': endedAt?.toUtc().toIso8601String(), 'srpe': srpe, 'notes': notes, 'status': status, 'updated_at': nowIso(), 'deleted': 0};
  static Workout fromMap(Map<String, Object?> m) => Workout(id: m['id'] as String, routineId: m['routine_id'] as String?, name: (m['name'] ?? 'Entreno') as String, startedAt: DateTime.parse(m['started_at'] as String).toLocal(), endedAt: m['ended_at'] == null ? null : DateTime.parse(m['ended_at'] as String).toLocal(), srpe: _d(m['srpe']), notes: (m['notes'] ?? '') as String, status: (m['status'] ?? 'done') as String);
  String get day => dayKey(startedAt);
  int get minutes { final e = endedAt ?? DateTime.now(); return e.difference(startedAt).inMinutes.clamp(0, 600); }
  Iterable<WorkoutSet> get doneSets => sets.where((s) => s.done && !s.warmup);
  double get volume => doneSets.fold(0.0, (a, s) => a + s.kg * s.reps);
  int get reps => doneSets.fold(0, (a, s) => a + s.reps);
  List<String> get exercises { final out = <String>[]; for (final s in [...sets]..sort((a, b) => a.exOrder.compareTo(b.exOrder))) { if (!out.contains(s.exercise)) out.add(s.exercise); } return out; }
}

class BodyLog {
  String date;
  double? weightKg, waistCm, bodyfat;
  BodyLog({required this.date, this.weightKg, this.waistCm, this.bodyfat});
  Map<String, Object?> toMap() => {'date': date, 'weight_kg': weightKg, 'waist_cm': waistCm, 'bodyfat': bodyfat, 'updated_at': nowIso(), 'deleted': 0};
  static BodyLog fromMap(Map<String, Object?> m) => BodyLog(date: m['date'] as String, weightKg: _d(m['weight_kg']), waistCm: _d(m['waist_cm']), bodyfat: _d(m['bodyfat']));
}

class Checkin {
  String date;
  int sleep, energy, soreness, joints; // 1 (mal) … 5 (muy bien); agujetas y articulaciones: 1 = muchas molestias
  Checkin({required this.date, this.sleep = 3, this.energy = 3, this.soreness = 3, this.joints = 3});
  Map<String, Object?> toMap() => {'date': date, 'sleep': sleep, 'energy': energy, 'soreness': soreness, 'joints': joints, 'updated_at': nowIso(), 'deleted': 0};
  static Checkin fromMap(Map<String, Object?> m) => Checkin(date: m['date'] as String, sleep: (m['sleep'] as int?) ?? 3, energy: (m['energy'] as int?) ?? 3, soreness: (m['soreness'] as int?) ?? 3, joints: (m['joints'] as int?) ?? 3);
}
