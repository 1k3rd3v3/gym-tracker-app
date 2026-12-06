// Estado de la app: carga todo de SQLite al arrancar y expone las operaciones de cada pantalla.
// Una sola persona. Todo se guarda en el dispositivo; la sincronización con GitHub es opcional.
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import '../data/library.dart';
import '../data/models.dart';
import '../data/repo.dart';
import '../science/splits.dart';
import '../science/training.dart';
import '../sync/github_sync.dart';
import '../ui/sound.dart';
import '../ui/widgets/tracking.dart' show defaultTodayWidgets, defaultTodayHidden;

class AppState extends ChangeNotifier {
  final Repo repo;
  AppState(this.repo);

  Profile? profile;
  List<Routine> routines = [];
  List<Workout> workouts = []; // más reciente primero
  List<BodyLog> body = [];
  List<Checkin> checkins = [];
  Workout? active;
  bool unlocked = false;
  String? mesoStart;
  List<String> todayOrder = [...defaultTodayWidgets]; Set<String> todayHidden = {...defaultTodayHidden};
  bool sounds = true; bool? proMode;
  /// Modo Pro: más datos técnicos (1RM, razonamiento de la carga, RIR); el modo Simple deja lo esencial.
  bool get pro => proMode ?? ((profile?.level.index ?? 1) > 0);
  List<SetObs> _flat = [];
  List<SetObs> get flat => _flat;

  static Future<AppState> load({String dbName = 'gymtracker.db'}) async {
    final s = AppState(await Repo.open(name: dbName));
    await s.reload();
    return s;
  }

  Future<void> reload() async {
    setCustomExercises([for (final j in await repo.customExercises()) Exercise.fromJson(j)]);
    profile = await repo.profile();
    routines = await repo.routines();
    workouts = await repo.workouts();
    body = await repo.body();
    checkins = await repo.checkins();
    active = workouts.where((w) => w.status == 'active').firstOrNull;
    mesoStart = await repo.kv('meso_start');
    sounds = (await repo.kv('sounds')) != '0'; Sound.enabled = sounds;
    final pm = await repo.kv('pro_mode'); proMode = pm == null ? null : pm == '1';
    final tw = await repo.kv('today_widgets');
    if (tw != null) { final j = jsonDecode(tw) as Map<String, dynamic>; final o = (j['order'] as List).cast<String>(); todayOrder = [...o.where(defaultTodayWidgets.contains), ...defaultTodayWidgets.where((x) => !o.contains(x))]; todayHidden = (j['hidden'] as List).cast<String>().toSet(); }
    unlocked = profile?.pinHash == null;
    _recompute();
    notifyListeners();
  }

  void _recompute() { _flat = flatSets(workouts); }
  bool get onboarded => profile != null && profile!.termsAt != null;
  List<Workout> get done => workouts.where((w) => w.status != 'active').toList();
  ThemeMode get themeMode => switch (profile?.theme) { 'light' => ThemeMode.light, 'system' => ThemeMode.system, _ => ThemeMode.dark };

  // ── Ciencia derivada ──
  MesoWeek get meso => mesoWeek(mesoStart ?? profile?.createdAt?.substring(0, 10) ?? todayKey(), profile?.level ?? Level.intermedio);
  Checkin? get todayCheckin => checkins.where((c) => c.date == todayKey()).firstOrNull;
  Readiness get ready => readiness(todayCheckin);
  Prescription prescriptionFor(RoutineExercise re) => prescribe(re, profile!, _flat, ready: ready, meso: meso);
  List<Insight> get todayInsights => profile == null ? const [] : insights(p: profile!, ws: workouts, sets: _flat, routines: routines, meso: meso, ready: ready, body: body);

  /// Próxima rutina: la siguiente a la última hecha (rotación A → B → C…).
  Routine? get nextRoutine {
    if (routines.isEmpty) return null;
    final last = done.where((w) => w.routineId != null).firstOrNull;
    if (last == null) return routines.first;
    final i = routines.indexWhere((r) => r.id == last.routineId);
    return routines[(i + 1) % routines.length];
  }
  bool get trainsToday {
    final p = profile; if (p == null) return true;
    if (splitById(p.split).everyOtherDay) { final last = done.firstOrNull; return last == null || daysBetween(last.day, todayKey()) >= 2; }
    return p.days.contains(DateTime.now().weekday);
  }

  // ── Perfil y acceso ──
  Future<void> saveProfile(Profile p) async { await repo.saveProfile(p); profile = p; notifyListeners(); }
  Future<void> completeOnboarding(Profile p, SplitTemplate split) async {
    p.termsAt ??= nowIso(); p.createdAt ??= nowIso(); p.split = split.id;
    if (!split.everyOtherDay && p.days.length != split.weekdays.length) p.days = [...split.weekdays];
    await repo.saveProfile(p); profile = p;
    for (final r in routines) { await repo.deleteRoutine(r.id); }
    for (final r in generateRoutines(split, p)) { await repo.saveRoutine(r); }
    await repo.setKv('meso_start', todayKey());
    await reload(); unlocked = true; notifyListeners();
  }
  Future<void> applySplit(SplitTemplate split) => completeOnboarding(profile!, split);
  /// Rehace las rutinas de la división actual con el equipo actual (conserva el inicio del bloque).
  Future<void> regeneratePlan() async {
    final p = profile!; final keep = mesoStart;
    for (final r in routines) { await repo.deleteRoutine(r.id); }
    for (final r in generateRoutines(splitById(p.split), p)) { await repo.saveRoutine(r); }
    if (keep != null) await repo.setKv('meso_start', keep);
    await reload();
  }

  static String _hash(String pin, String salt) { List<int> h = utf8.encode('$salt:$pin'); for (var i = 0; i < 20000; i++) { h = sha256.convert(h).bytes; } return base64Encode(h); }
  Future<void> setPin(String? pin) async {
    final p = profile!;
    if (pin == null || pin.isEmpty) { p.pinHash = null; p.pinSalt = null; } else { final salt = newId(); p.pinSalt = salt; p.pinHash = _hash(pin, salt); }
    await saveProfile(p);
  }
  bool tryUnlock(String pin) { final p = profile; if (p?.pinHash == null) return unlocked = true; final ok = _hash(pin, p!.pinSalt!) == p.pinHash; if (ok) { unlocked = true; notifyListeners(); } return ok; }
  void lock() { if (profile?.pinHash != null) { unlocked = false; notifyListeners(); } }

  Future<void> setSounds(bool v) async { sounds = v; Sound.enabled = v; notifyListeners(); await repo.setKv('sounds', v ? '1' : '0'); }
  Future<void> setPro(bool v) async { proMode = v; notifyListeners(); await repo.setKv('pro_mode', v ? '1' : '0'); }
  Future<void> setTodayWidgets(List<String> order, Set<String> hidden) async { todayOrder = order; todayHidden = hidden; notifyListeners(); await repo.setKv('today_widgets', jsonEncode({'order': order, 'hidden': hidden.toList()})); }

  // ── Ejercicios propios ──
  Future<void> saveCustomExercise(Exercise e) async { await repo.saveCustomExercise(e.name, customToJson(e)); setCustomExercises([...customExercises.where((x) => x.name != e.name), e]); notifyListeners(); }
  Future<void> deleteCustomExercise(String name) async { await repo.deleteCustomExercise(name); setCustomExercises(customExercises.where((x) => x.name != name)); notifyListeners(); }

  // ── Rutinas ──
  Future<void> saveRoutine(Routine r) async { if (!routines.any((x) => x.id == r.id)) r.position = routines.length; await repo.saveRoutine(r); routines = await repo.routines(); notifyListeners(); }
  Future<void> deleteRoutine(Routine r) async { await repo.deleteRoutine(r.id); routines = await repo.routines(); notifyListeners(); }
  Future<void> duplicateRoutine(Routine r) async {
    final c = Routine(name: '${r.name} (copia)', notes: r.notes, position: routines.length);
    c.exercises = [for (final e in r.exercises) e.copy(routineId: c.id)];
    await saveRoutine(c);
  }
  Future<void> reorderRoutines(int from, int to) async {
    final l = [...routines]; final r = l.removeAt(from); l.insert(to.clamp(0, l.length), r);
    routines = l; notifyListeners(); await repo.reorderRoutines(l);
  }

  // ── Entreno en curso ──
  Future<Workout> startWorkout(Routine? r) async {
    if (active != null) return active!;
    final w = Workout(routineId: r?.id, name: r?.name ?? 'Entreno libre', startedAt: DateTime.now());
    if (meso.deload) w.name = '${w.name} · descarga';
    if (r != null) {
      for (var i = 0; i < r.exercises.length; i++) {
        final rx = prescriptionFor(r.exercises[i]); var order = 0;
        for (final wu in rx.warmups) { w.sets.add(WorkoutSet(workoutId: w.id, exercise: rx.exercise, exOrder: i, setOrder: order++, kind: 'warmup', kg: wu.kg, reps: wu.reps)); }
        for (var s = 0; s < rx.sets; s++) { w.sets.add(WorkoutSet(workoutId: w.id, exercise: rx.exercise, exOrder: i, setOrder: order++, kg: rx.kg ?? 0, reps: rx.target, rir: rx.rir.toDouble())); }
      }
    }
    await repo.saveWorkout(w); active = w; workouts.insert(0, w); notifyListeners();
    return w;
  }
  Future<void> updateActive() async { if (active == null) return; await repo.saveWorkout(active!); notifyListeners(); }
  Future<void> saveSet(WorkoutSet s) async { await repo.saveSet(s); notifyListeners(); }
  /// Ajusta las series pendientes del ejercicio con la carga recalculada tras cada serie.
  void autoregulate(Workout w, String exercise, Prescription rx) {
    final ex = w.sets.where((s) => s.exercise == exercise && !s.warmup).toList();
    final next = nextSetLoad(rx, ex.where((s) => s.done).toList(), profile!);
    if (next == null) return;
    for (final s in ex.where((s) => !s.done)) { s.kg = next; }
  }
  void addExercise(Workout w, String exercise) {
    final order = w.sets.isEmpty ? 0 : w.sets.map((s) => s.exOrder).reduce((a, b) => a > b ? a : b) + 1;
    final ex = exerciseByName(exercise);
    for (var i = 0; i < 3; i++) { w.sets.add(WorkoutSet(workoutId: w.id, exercise: exercise, exOrder: order, setOrder: i, reps: ex?.repMin ?? 8, rir: 1)); }
  }
  Future<void> finishWorkout({double? srpe, String notes = ''}) async {
    final w = active; if (w == null) return;
    w.endedAt = DateTime.now(); w.srpe = srpe; w.notes = notes; w.status = 'done';
    w.sets.removeWhere((s) => !s.done && s.reps == 0);
    await repo.saveWorkout(w); active = null; _recompute(); notifyListeners();
  }
  Future<void> discardWorkout() async { final w = active; if (w == null) return; await repo.deleteWorkout(w.id); workouts.removeWhere((x) => x.id == w.id); active = null; notifyListeners(); }

  // ── Historial ──
  Future<void> saveWorkout(Workout w) async { await repo.saveWorkout(w); workouts = await repo.workouts(); _recompute(); notifyListeners(); }
  Future<void> deleteWorkout(Workout w) async { await repo.deleteWorkout(w.id); workouts.removeWhere((x) => x.id == w.id); if (active?.id == w.id) active = null; _recompute(); notifyListeners(); }

  // ── Cuerpo y diario ──
  Future<void> saveBody(BodyLog b) async { await repo.saveBody(b); body = await repo.body(); notifyListeners(); }
  Future<void> deleteBody(String date) async { await repo.deleteBody(date); body = await repo.body(); notifyListeners(); }
  Future<void> saveCheckin(Checkin c) async { await repo.saveCheckin(c); checkins = await repo.checkins(); notifyListeners(); }

  // ── Copias y sincronización ──
  Future<String> exportJson() => repo.exportJson();
  /// Importa una copia de esta app o de la versión web anterior (Gym Tracker PWA, `app: gym100`).
  Future<String> importJson(String text) async {
    final data = jsonDecode(text) as Map<String, dynamic>;
    if (data['app'] == 'techlift' || data['app'] == 'gym-tracker-flutter') { final n = await repo.merge((data['tablas'] as Map).cast<String, dynamic>()); await reload(); return '$n registros importados.'; }
    if (data['app'] == 'gym100') { final n = await _importLegacy(data); await reload(); return n; }
    throw const FormatException('El archivo no es una copia de TechLift ni de Gym Tracker.');
  }
  Future<String> _importLegacy(Map<String, dynamic> d) async {
    var nw = 0, nb = 0;
    for (final s in (d['sesiones'] as List? ?? const [])) {
      final m = (s as Map).cast<String, dynamic>(); if (m['del'] == true || m['fecha'] == null) continue;
      final start = parseDay(m['fecha'] as String).add(const Duration(hours: 18));
      final dur = (m['duracion'] as num?)?.toInt() ?? 60;
      final w = Workout(id: 'legacy-${m['id'] ?? m['fecha']}', name: (m['dia'] ?? 'Entreno') as String, startedAt: start, endedAt: start.add(Duration(minutes: dur)), srpe: (m['srpe'] as num?)?.toDouble(), status: 'done', notes: (m['nota'] ?? '') as String);
      var eo = 0;
      for (final st in (m['sets'] as List? ?? const [])) {
        final e = (st as Map).cast<String, dynamic>(); var so = 0;
        for (final x in (e['series'] as List? ?? const [])) {
          final r = (x as Map).cast<String, dynamic>();
          w.sets.add(WorkoutSet(workoutId: w.id, exercise: e['ex'] as String, exOrder: eo, setOrder: so++, kg: (r['kg'] as num?)?.toDouble() ?? 0, reps: (r['reps'] as num?)?.toInt() ?? 0, rir: (r['rir'] as num?)?.toDouble(), rpe: (r['rpe'] as num?)?.toDouble(), done: true, cam: r['cam'] is Map ? (r['cam'] as Map).cast<String, dynamic>() : null));
        }
        eo++;
      }
      await repo.saveWorkout(w); nw++;
    }
    for (final c in (d['cuerpo'] as List? ?? const [])) {
      final m = (c as Map).cast<String, dynamic>(); if (m['del'] == true || m['fecha'] == null) continue;
      await repo.saveBody(BodyLog(date: m['fecha'] as String, weightKg: (m['peso'] as num?)?.toDouble(), waistCm: (m['cintura'] as num?)?.toDouble(), bodyfat: (m['grasa'] as num?)?.toDouble())); nb++;
    }
    final cfg = ((d['kv'] as List? ?? const []).cast<Map>().where((x) => x['k'] == 'cfg').firstOrNull?['v'] as Map?)?.cast<String, dynamic>();
    if (cfg != null && profile != null) {
      final p = profile!;
      p.dbIncrement = (cfg['inc'] as num?)?.toDouble() ?? p.dbIncrement; p.dbMax = (cfg['maxDb'] as num?)?.toDouble() ?? p.dbMax; p.dbMin = (cfg['minDb'] as num?)?.toDouble() ?? p.dbMin;
      p.benchGoalKg = (cfg['objetivoBarra'] as num?)?.toDouble() ?? p.benchGoalKg; final h = (cfg['altura'] as num?)?.toDouble(); if (h != null) p.heightCm = h < 3 ? h * 100 : h;
      if ((p.name).isEmpty) p.name = (cfg['nombre'] ?? '') as String;
      await repo.saveProfile(p);
    }
    return '$nw entrenos y $nb registros de peso importados de la versión web.';
  }

  GithubSync? _sync;
  Future<GithubSync> sync() async => _sync ??= await GithubSync.load(repo);
  Future<String> syncNow() async { final s = await sync(); final msg = await s.syncNow(); await reload(); return msg; }

  /// Datos de ejemplo (8 semanas con progresión realista) para ver la app llena. Solo con `?demo=1` en la web.
  Future<void> seedDemo() async {
    final p = Profile(name: 'Demo', equipment: [...equipmentList], weightKg: 78, goalWeightKg: 82, benchKg: 28, benchReps: 8, trainingMonths: 30, days: [1, 2, 4, 5], termsAt: nowIso(), createdAt: DateTime.now().subtract(const Duration(days: 56)).toUtc().toIso8601String());
    await completeOnboarding(p, splitById('ul4'));
    final rnd = (int i) => ((i * 7919) % 13) / 13.0;
    var k = 0;
    for (var wk = 8; wk >= 0; wk--) {
      for (final (di, r) in [(0, 0), (1, 1), (3, 2), (4, 3)]) {
        final day = mondayOf(DateTime.now()).subtract(Duration(days: 7 * wk - di)).add(const Duration(hours: 18));
        if (day.isAfter(DateTime.now())) continue;
        final rt = routines[r % routines.length]; final w = Workout(routineId: rt.id, name: rt.name, startedAt: day, endedAt: day.add(Duration(minutes: 55 + (rnd(k) * 20).round())), srpe: 7 + (rnd(k + 1) * 2).roundToDouble() / 2 * 2, status: 'done');
        for (var i = 0; i < rt.exercises.length; i++) {
          final e = rt.exercises[i]; final info = exerciseByName(e.exercise);
          final base = switch (info?.equipment) { 'Barra' => 70.0, 'Máquina' => 60.0, 'Polea' => 30.0, 'Multipower' => 50.0, 'Peso corporal' => 0.0, _ => info?.compound ?? false ? 24.0 : 10.0 };
          final kg = base <= 0 ? 0.0 : (roundDown(base * (1 + 0.012 * (8 - wk)), p, 0.02, info) ?? base);
          for (var sI = 0; sI < e.sets; sI++) { w.sets.add(WorkoutSet(workoutId: w.id, exercise: e.exercise, exOrder: i, setOrder: sI, kg: kg, reps: e.repMax - sI - (rnd(k + sI) * 2).round(), rir: (e.rir + (rnd(k + 2 * sI) > 0.7 ? 1 : 0)).toDouble(), done: true)); }
        }
        await repo.saveWorkout(w); k += 3;
      }
      final d = dayKey(mondayOf(DateTime.now()).subtract(Duration(days: 7 * wk - 1)));
      await repo.saveBody(BodyLog(date: d, weightKg: 78 + 0.25 * (8 - wk) + (rnd(wk) - 0.5) * 0.8));
      await repo.saveBody(BodyLog(date: addDays(d, 3), weightKg: 78.1 + 0.25 * (8 - wk) + (rnd(wk + 5) - 0.5) * 0.8));
    }
    await repo.setKv('meso_start', dayKey(DateTime.now().subtract(const Duration(days: 22))));
    await reload();
  }

  Future<void> wipeAll() async { await repo.wipe(); final s = await sync(); await s.forget(); await reload(); }
}
