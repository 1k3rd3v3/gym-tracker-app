// Motor de entrenamiento (funciones puras, probadas en test/science_test.dart).
//
// 1. Fuerza: filtro de Kalman por ejercicio (nivel + tendencia amortiguada) sobre el 1RM estimado de cada sesión.
//    El ruido de medida crece con las repeticiones y el RIR (el RIR se estima peor lejos del fallo).
// 2. Carga: % del 1RM según la tabla RIR/RPE (Tuchscherer) para «reps + RIR», redondeado a tus mancuernas.
// 3. Serie a serie: cada serie actualiza la estimación (corrigiendo la fatiga acumulada) y fija la siguiente carga.
// 4. Volumen fraccional por músculo (principal = 1 serie, secundario = 0,5): Pelland et al. 2024.
// 5. Mesociclo: el RIR baja semana a semana y llega una descarga (Bell et al. 2023: 5–7 días cada 4–6 semanas).
// 6. Carga interna: sRPE de Foster (RPE de la sesión × minutos), monotonía y strain.
// 7. Diferencias individuales: nivel, edad, sexo, disposición del día y tu propia respuesta registrada.
import 'dart:math' as math;
import '../data/library.dart';
import '../data/models.dart';
import 'splits.dart';

// ── Fechas ──
String todayKey() => dayKey(DateTime.now());
String addDays(String d, int n) => dayKey(parseDay(d).add(Duration(days: n)));
DateTime _utc(String s) { final d = parseDay(s); return DateTime.utc(d.year, d.month, d.day); }
int daysBetween(String a, String b) => _utc(b).difference(_utc(a)).inDays;
String mondayKey(String d) => dayKey(mondayOf(parseDay(d)));
double _clamp(double x, double a, double b) => x < a ? a : (x > b ? b : x);

// ── Intensidad ──
const _pctTable = [100.0, 95.5, 92.2, 89.2, 86.3, 83.7, 81.1, 78.6, 76.2, 73.9, 70.7, 68.0];
/// Fracción del 1RM que permite `n` repeticiones al fallo (n = reps + RIR).
double pct(num n) {
  final x = math.max(1.0, n.toDouble());
  if (x <= 12) { final i = x.floor(); final f = x - i; final a = _pctTable[i - 1], b = _pctTable[math.min(i, 11)]; return (a + (b - a) * f) / 100; }
  return 0.952 / (1 + x / 30);
}
double e1rm(double kg, int reps, [double rir = 0]) => kg / pct(reps + rir);
double loadFor(double oneRm, int reps, [double rir = 0]) => oneRm * pct(reps + rir);
/// Equivalente aproximado en barra del press con mancuernas (suma de las dos × 1,25).
double barbellEq(double perDumbbell1rm) => perDumbbell1rm * 2 * 1.25;
const benchExercise = 'Press banca plano con mancuernas';

// ── Cargas disponibles según el equipo ──
double _r2(double x) => (x * 100).round() / 100;
const _kettlebells = [4.0, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 28, 32, 36, 40, 44, 48];
/// Pesos que puedes cargar en un ejercicio: tus mancuernas, la barra con discos, la pila de la máquina…
/// (mancuernas: peso de cada una; barra y máquinas: total; peso corporal: lastre añadido).
List<double> loadsFor(Profile p, [Exercise? ex]) {
  final eq = ex?.equipment ?? 'Mancuernas';
  switch (eq) {
    case 'Mancuernas': return p.dumbbells;
    case 'Barra': case 'Barra EZ': case 'Barra hexagonal': case 'Multipower':
      final bar = eq == 'Barra EZ' ? 10.0 : eq == 'Barra hexagonal' ? 25.0 : eq == 'Multipower' ? 0.0 : p.barKg;
      final inc = p.barIncrement <= 0 ? 2.5 : p.barIncrement;
      return [for (var k = bar; k <= 400 + 1e-9; k += inc) _r2(k)];
    case 'Máquina': final inc = p.machineIncrement <= 0 ? 5.0 : p.machineIncrement; return [for (var k = inc; k <= 300 + 1e-9; k += inc) _r2(k)];
    case 'Polea': final inc = p.cableIncrement <= 0 ? 2.5 : p.cableIncrement; return [for (var k = inc; k <= 150 + 1e-9; k += inc) _r2(k)];
    case 'Kettlebell': return [for (final k in _kettlebells) k.toDouble()];
    case 'Disco': return const [1.25, 2.5, 5, 10, 15, 20, 25];
    default: return [for (var k = 0.0; k <= 100 + 1e-9; k += 2.5) _r2(k)];
  }
}
/// La carga disponible más alta que no pase del objetivo (+2 % de tolerancia).
double? roundDown(double kg, Profile p, [double tol = 0.02, Exercise? ex]) {
  final l = loadsFor(p, ex); if (l.isEmpty || kg <= 0) return null;
  var best = l.first; for (final v in l) { if (v <= kg * (1 + tol)) best = v; }
  return best;
}
double stepDb(double kg, Profile p, int dir, [Exercise? ex]) {
  final l = loadsFor(p, ex); if (l.isEmpty) return kg;
  var i = l.indexWhere((v) => v >= kg - 1e-9); if (i < 0) i = l.length - 1;
  return l[(i + dir).clamp(0, l.length - 1)];
}

// ── Series registradas ──
class SetObs {
  final String day, exercise; final double kg, rir, e; final int reps, n; final bool deload;
  const SetObs(this.day, this.exercise, this.kg, this.reps, this.rir, this.n, this.e, this.deload);
}
List<SetObs> flatSets(List<Workout> ws) {
  final out = <SetObs>[];
  for (final w in ws) {
    if (w.status == 'active') continue;
    final perEx = <String, int>{};
    final sets = [...w.sets]..sort((a, b) => a.exOrder != b.exOrder ? a.exOrder.compareTo(b.exOrder) : a.setOrder.compareTo(b.setOrder));
    for (final s in sets) {
      if (!s.done || s.warmup || s.kg <= 0 || s.reps <= 0) continue;
      final n = perEx[s.exercise] = (perEx[s.exercise] ?? 0) + 1; final rir = s.rir ?? (s.rpe != null ? 10 - s.rpe! : 2);
      out.add(SetObs(w.day, s.exercise, s.kg, s.reps, rir, n, e1rm(s.kg, s.reps, rir), w.name.toLowerCase().contains('descarga')));
    }
  }
  out.sort((a, b) => a.day != b.day ? a.day.compareTo(b.day) : a.n.compareTo(b.n));
  return out;
}

class SessionObs { final String day; double z = 0, kg = 0, vol = 0; int reps = 0, kgReps = 0, n = 0; double rir = 0; SessionObs(this.day); }
/// Mejor 1RM estimado de cada sesión corrigiendo la fatiga de las series posteriores (2 % por serie).
List<SessionObs> sessionObs(String ex, Iterable<SetObs> sets) {
  final m = <String, SessionObs>{};
  for (final s in sets) {
    if (s.exercise != ex) continue;
    final z = s.e / (1 - 0.02 * (s.n - 1)); final o = m[s.day] ??= SessionObs(s.day);
    if (z > o.z) { o.z = z; o.reps = s.reps; o.rir = s.rir; }
    if (s.kg > o.kg || (s.kg == o.kg && s.reps > o.kgReps)) { o.kg = s.kg; o.kgReps = s.reps; }
    o.vol += s.kg * s.reps; o.n++;
  }
  return m.values.toList()..sort((a, b) => a.day.compareTo(b.day));
}
/// Ruido relativo de una estimación según las reps hasta el fallo.
double obsNoise(int reps, double rir) => 0.02 + 0.004 * math.max(0, reps + rir - 3) + (rir >= 4 ? 0.01 : 0);

// ── Filtro de Kalman (nivel + tendencia amortiguada) ──
const _tauV = 12.0; // semanas
class _K { double l, v, p00, p01, p11; String day; _K(this.l, this.v, this.p00, this.p01, this.p11, this.day); }
_K _predict(_K s, double dtW) {
  if (dtW <= 0) return s;
  final damp = math.exp(-dtW / _tauV); final detr = dtW > 3 ? 1 - 0.005 * (dtW - 3) : 1.0; final a = _tauV * (1 - damp);
  var p00 = s.p00 + 2 * a * s.p01 + a * a * s.p11; final p01 = damp * (s.p01 + a * s.p11); var p11 = damp * damp * s.p11;
  p00 += math.pow(0.003 * s.l, 2) * dtW; p11 += math.pow(0.002 * s.l, 2) * dtW;
  return _K((s.l + s.v * a) * detr, s.v * damp, p00, p01, p11, s.day);
}
_K _update(_K s, double z, double r) {
  final S = s.p00 + r; final k0 = s.p00 / S, k1 = s.p01 / S; final y = z - s.l;
  return _K(s.l + k0 * y, s.v + k1 * y, (1 - k0) * s.p00, (1 - k0) * s.p01, s.p11 - k1 * s.p01, s.day);
}
class StrengthPoint { final String day; final double level, sd, z; const StrengthPoint(this.day, this.level, this.sd, this.z); }
class Strength {
  final double level, sd, trend, trendSd, cov; final int n; final List<StrengthPoint> series;
  const Strength(this.level, this.sd, this.trend, this.trendSd, this.cov, this.n, this.series);
  /// % de cambio semanal de la fuerza estimada.
  double get weeklyPct => level > 0 ? trend / level * 100 : 0;
  StrengthPoint? at(String day) { StrengthPoint? p; for (final s in series) { if (s.day.compareTo(day) <= 0) p = s; } return p; }
}
Strength? strength(String ex, List<SetObs> sets, {String? today, double? seedKg, int? seedReps}) {
  final hoy = today ?? todayKey();
  final obs = sessionObs(ex, sets.where((s) => s.day.compareTo(hoy) <= 0)).map((o) => (o.day, o.z, o.reps, o.rir)).toList();
  if (obs.isEmpty && seedKg != null && seedKg > 0) obs.add((hoy, e1rm(seedKg, seedReps ?? 1), seedReps ?? 1, 0.0));
  if (obs.isEmpty) return null;
  final z0 = obs.first.$2;
  var st = _K(z0, 0.003 * z0, math.pow(0.06 * z0, 2).toDouble(), 0, math.pow(0.01 * z0, 2).toDouble(), obs.first.$1);
  final series = <StrengthPoint>[];
  for (var i = 0; i < obs.length; i++) {
    final o = obs[i];
    if (i > 0) { st = _predict(st, daysBetween(st.day, o.$1) / 7)..day = o.$1; }
    st = _update(st, o.$2, math.pow(obsNoise(o.$3, o.$4) * st.l, 2).toDouble())..day = o.$1;
    series.add(StrengthPoint(o.$1, st.l, math.sqrt(st.p00), o.$2));
  }
  final now = _predict(st, math.max(0, daysBetween(st.day, hoy) / 7));
  return Strength(now.l, math.sqrt(now.p00), now.v, math.sqrt(now.p11), now.p01, obs.length, series);
}

// ── Disposición del día (diario de 1 a 5) ──
class Readiness { final double mult; final int score; final String label, detail; const Readiness(this.mult, this.score, this.label, this.detail); }
Readiness readiness(Checkin? c) {
  if (c == null) return const Readiness(1, 0, 'Normal', 'Anota cómo has dormido y cómo te sientes para ajustar las cargas del día.');
  final s = (c.sleep - 3) + (c.energy - 3) + (c.soreness - 3) + ((c.joints - 3) / 2).round();
  final m = _clamp(1 + 0.015 * s, 0.95, 1.04);
  if (c.joints <= 2) return Readiness(math.min(m, 0.97), s, 'Cuida las articulaciones', 'Molestias articulares: baja un 3–5 % y elige variantes sin dolor. Si el dolor es agudo, no entrenes esa zona.');
  if (s <= -2) return Readiness(m, s, 'Baja · carga −${((1 - m) * 100).round()} %', 'Hoy estás por debajo de lo normal: mismo trabajo con algo menos de carga. Tu progreso no se resiente.');
  if (s >= 2) return Readiness(m, s, 'Alta · carga +${((m - 1) * 100).round()} %', 'Día bueno: aprovecha para intentar una rep más o un escalón de mancuerna.');
  return Readiness(m, s, 'Normal', 'Entrena según el plan.');
}

// ── Mesociclo ──
class MesoWeek {
  final int week, length; final bool deload; final int rirShift;
  const MesoWeek(this.week, this.length, this.deload, this.rirShift);
  String get label => deload ? 'Descarga' : 'Semana $week de ${length - 1}';
  String get detail => deload
      ? 'Semana de descarga: mitad de series y 2 repeticiones más en reserva. Recuperas y vuelves más fuerte (Bell et al. 2023).'
      : rirShift > 0 ? 'Inicio de bloque: una repetición más en reserva para ajustar cargas.'
      : rirShift < 0 ? 'Última semana dura del bloque: lo más cerca del fallo del ciclo.' : 'Semana de acumulación: sigue progresando.';
}
/// Bloques de N semanas (N según tu nivel) con la última de descarga. El RIR baja a lo largo del bloque.
MesoWeek mesoWeek(String startDay, Level level, [String? today]) {
  final len = levelRx[level]!.deloadEvery; final d = daysBetween(mondayKey(startDay), mondayKey(today ?? todayKey()));
  final w = (d ~/ 7) % len + 1; final deload = w == len;
  return MesoWeek(w, len, deload, deload ? 2 : w == 1 ? 1 : w == len - 1 ? -1 : 0);
}

// ── Prescripción del día ──
class WarmSet { final double kg; final int reps, pct; const WarmSet(this.kg, this.reps, this.pct); }
class Prescription {
  final String exercise; final int sets, repMin, repMax, rir, target, restS; final double? kg; final String reason;
  final List<WarmSet> warmups; final Strength? k; final SessionObs? last;
  const Prescription({required this.exercise, required this.sets, required this.repMin, required this.repMax, required this.rir, required this.target, required this.restS, this.kg, required this.reason, this.warmups = const [], this.k, this.last});
  double? get oneRm => k?.level;
}
int targetReps(int rmin, int rmax) => rmin + (rmax - rmin) ~/ 3;
String _f1(double x) => x.toStringAsFixed(1).replaceAll('.', ',');

/// Ajustes por diferencias individuales (descansos y calentamiento).
int restFor(RoutineExercise re, Profile p) {
  final ex = exerciseByName(re.exercise); var r = re.restS;
  if ((p.age ?? 30) >= 40 && (ex?.compound ?? false)) r += 15; // más edad: recuperación entre series algo más lenta
  if (p.sex == 'm' && !(ex?.compound ?? true)) r -= 15; // las mujeres suelen recuperar antes entre series (Hunter 2014)
  return r.clamp(45, 300);
}

Prescription prescribe(RoutineExercise re, Profile p, List<SetObs> sets, {Readiness? ready, MesoWeek? meso, String? today}) {
  final hoy = today ?? todayKey(); final ex = exerciseByName(re.exercise);
  var nSets = re.sets, rir = re.rir;
  if (meso != null && meso.deload) { nSets = math.max(1, (nSets / 2).round()); rir += 2; }
  else if (meso != null) { rir = math.max(0, rir + meso.rirShift); }
  final tgt = targetReps(re.repMin, re.repMax);
  final seed = re.exercise == benchExercise && p.benchKg != null ? p.benchKg : null;
  final k = strength(re.exercise, sets, today: hoy, seedKg: seed, seedReps: p.benchReps);
  final prev = sessionObs(re.exercise, sets.where((s) => s.day.compareTo(hoy) < 0));
  final last = prev.isEmpty ? null : prev.last;
  final lastReps = last == null ? <int>[] : sets.where((s) => s.exercise == re.exercise && s.day == last.day).map((s) => s.reps).toList();
  final mult = ready?.mult ?? 1;
  double? kg; String why;
  if (k != null && k.n >= 2 && !(meso?.deload ?? false)) {
    kg = roundDown(loadFor(k.level, tgt, rir.toDouble()) * mult, p, 0.02, ex);
    why = '1RM estimado ${_f1(k.level)} kg (±${_f1(1.64 * k.sd)}) · $tgt reps dejando $rir = ${(pct(tgt + rir) * 100).round()} %';
  } else if (last != null) {
    final hit = lastReps.length >= nSets && lastReps.take(nSets).every((r) => r >= re.repMax);
    final miss = lastReps.any((r) => r < re.repMin);
    kg = meso?.deload ?? false ? roundDown(last.kg * 0.9, p, 0.02, ex) : hit ? stepDb(last.kg, p, 1, ex) : miss ? stepDb(last.kg, p, -1, ex) : last.kg;
    why = meso?.deload ?? false ? 'Descarga: un 10 % menos y 2 reps más en reserva.' : hit ? 'Llegaste al máximo de reps en todas las series: sube un escalón.' : miss ? 'Quedaste por debajo del mínimo: baja un escalón.' : 'Mismo peso: intenta sumar repeticiones.';
  } else if (k != null) {
    kg = roundDown(loadFor(k.level, tgt, rir.toDouble()) * mult, p, 0.02, ex);
    why = 'Calculado con tu mejor serie de press: $tgt reps dejando $rir en reserva.';
  } else if (ex != null && !ex.usesLoad) {
    why = ex.timed ? 'Por tiempo: mantén la técnica y suma segundos cada semana.' : 'Peso corporal: busca $tgt reps dejando $rir en reserva; cuando pases de ${re.repMax}, añade lastre o una variante más difícil.';
  } else {
    why = 'Primera vez: elige un peso con el que hagas $tgt reps dejando $rir en reserva. Desde la próxima, lo calculo yo.';
  }
  return Prescription(exercise: re.exercise, sets: nSets, repMin: re.repMin, repMax: re.repMax, rir: rir, target: tgt, restS: restFor(re, p), kg: kg, reason: why,
      warmups: warmups(kg, tgt, p, ex?.compound ?? false, older: (p.age ?? 30) >= 40, ex: ex), k: k, last: last);
}

List<WarmSet> warmups(double? workKg, int reps, Profile p, bool compound, {bool older = false, Exercise? ex}) {
  if (workKg == null || !compound) return const [];
  final steps = reps <= 6 ? [(0.45, 8), (0.65, 4), (0.8, 2), (0.9, 1)] : older ? [(0.4, 10), (0.6, 5), (0.8, 2)] : [(0.5, 8), (0.75, 3)];
  final out = <WarmSet>[]; final seen = <double>{};
  for (final (f, r) in steps) { final kg = roundDown(workKg * f, p, 0.05, ex); if (kg == null || kg >= workKg || seen.contains(kg)) continue; seen.add(kg); out.add(WarmSet(kg, r, (f * 100).round())); }
  return out;
}

/// Carga de la siguiente serie: actualiza la estimación con las series hechas hoy (sin la fatiga) y recalcula.
double? nextSetLoad(Prescription rx, List<WorkoutSet> done, Profile p) {
  final work = done.where((s) => s.done && !s.warmup && s.kg > 0 && s.reps > 0).toList();
  if (work.isEmpty) return rx.kg;
  final s = work.last; final n = work.length; final sRir = s.rir ?? 2;
  final z = e1rm(s.kg, s.reps, sRir) / (1 - 0.02 * (n - 1));
  var l = rx.oneRm ?? z; var pp = (rx.k != null ? math.pow(rx.k!.sd, 2) : math.pow(0.08 * z, 2)) + math.pow(0.04 * l, 2);
  for (var i = 0; i < work.length; i++) {
    final d = work[i]; final zi = e1rm(d.kg, d.reps, d.rir ?? 2) / (1 - 0.02 * i); final r = math.pow(obsNoise(d.reps, d.rir ?? 2) * l, 2);
    final kk = pp / (pp + r); l = l + kk * (zi - l); pp = (1 - kk) * pp;
  }
  final ex = exerciseByName(rx.exercise);
  final ideal = loadFor(l, rx.target, rx.rir.toDouble()) * (1 - 0.02 * n);
  final step = (stepDb(s.kg, p, ideal > s.kg ? 1 : -1, ex) - s.kg).abs();
  if (step == 0 || (ideal - s.kg).abs() < 0.4 * step) return s.kg;
  final cand = roundDown(ideal, p, 0.02, ex) ?? s.kg;
  return cand != s.kg ? cand : stepDb(s.kg, p, ideal > s.kg ? 1 : -1, ex);
}

// ── Volumen semanal por músculo (series efectivas fraccionales) ──
Map<String, double> muscleSets(Iterable<SetObs> sets, String from, String to) {
  final out = {for (final g in muscleGroups) g: 0.0};
  for (final s in sets) {
    if (s.day.compareTo(from) < 0 || s.day.compareTo(to) > 0 || s.rir > 4) continue; // lejos del fallo no cuenta como serie efectiva
    final ex = exerciseByName(s.exercise); if (ex == null) continue;
    if (!out.containsKey(ex.group)) continue;
    out[ex.group] = out[ex.group]! + 1;
    for (final g in ex.secondaryGroups.map(groupOf).toSet()) { if (out.containsKey(g) && g != ex.group) out[g] = out[g]! + 0.5; }
  }
  return out;
}
/// Series planificadas por semana según tus rutinas y cuántas veces haces cada una a la semana.
Map<String, double> plannedSets(List<Routine> routines, double sessionsPerWeek) {
  final out = {for (final g in muscleGroups) g: 0.0};
  if (routines.isEmpty) return out;
  final perRoutine = sessionsPerWeek / routines.length;
  for (final r in routines) {
    for (final e in r.exercises) {
      final ex = exerciseByName(e.exercise); if (ex == null) continue;
      if (!out.containsKey(ex.group)) continue;
      out[ex.group] = out[ex.group]! + e.sets * perRoutine;
      for (final g in ex.secondaryGroups.map(groupOf).toSet()) { if (out.containsKey(g) && g != ex.group) out[g] = out[g]! + 0.5 * e.sets * perRoutine; }
    }
  }
  return out;
}
/// Rango de volumen semanal recomendado por nivel (series efectivas por músculo).
(double, double, double) volumeRange(Level l) => switch (l) { Level.novato => (6, 10, 14), Level.intermedio => (8, 14, 20), Level.avanzado => (10, 18, 24) };
String volumeZone(double n, Level l) { final (lo, _, hi) = volumeRange(l); return n < lo ? 'bajo' : n > hi ? 'alto' : 'óptimo'; }
double sessionsPerWeek(Profile p) => splitById(p.split).everyOtherDay ? 3.5 : p.days.length.toDouble();

// ── Carga interna (sRPE de Foster) ──
double? sessionRpe(Workout w) {
  if (w.srpe != null) return w.srpe;
  final r = w.doneSets.map((s) => s.rpeOrFromRir).toList();
  return r.isEmpty ? null : (r.reduce((a, b) => a + b) / r.length * 2).round() / 2;
}
double? sessionLoad(Workout w) { final rpe = sessionRpe(w); final m = w.minutes; return rpe != null && m > 0 ? rpe * math.min(180, m) : null; }
class LoadWeek { final String start; final double total, mean, sd, monotony, strain; final bool partial; const LoadWeek(this.start, this.total, this.mean, this.sd, this.monotony, this.strain, this.partial); }
List<LoadWeek> loadWeeks(List<Workout> ws, {String? today, int n = 8}) {
  final lun = mondayKey(today ?? todayKey()); final out = <LoadWeek>[];
  final byDay = <String, double>{};
  for (final w in ws) { if (w.status == 'active') continue; final l = sessionLoad(w); if (l != null) byDay[w.day] = (byDay[w.day] ?? 0) + l; }
  for (var i = n - 1; i >= 0; i--) {
    final ini = addDays(lun, -7 * i); final v = [for (var d = 0; d < 7; d++) byDay[addDays(ini, d)] ?? 0.0];
    final mean = v.reduce((a, b) => a + b) / 7; final sd = math.sqrt(v.fold(0.0, (a, x) => a + (x - mean) * (x - mean)) / 7); final total = mean * 7;
    final mono = sd > 0 ? mean / sd : (total > 0 ? 9.99 : 0.0);
    out.add(LoadWeek(ini, total, mean, sd, mono, total * mono, i == 0));
  }
  return out;
}
String loadReading(List<LoadWeek> weeks) {
  final cur = weeks.last; final prev = weeks.sublist(math.max(0, weeks.length - 5), weeks.length - 1).where((w) => w.total > 0).toList();
  if (prev.isEmpty) return 'Necesito unas semanas de entrenos para comparar tu carga.';
  final base = prev.fold(0.0, (a, w) => a + w.total) / prev.length; final ratio = cur.total / base;
  if (cur.monotony >= 2 && cur.total >= base) return 'Semana muy uniforme y cargada: alterna días más suaves para recuperar mejor.';
  if (ratio > 1.3) return 'Esta semana va un ${((ratio - 1) * 100).round()} % por encima de tu media: vigila el sueño y las molestias.';
  if (ratio < 0.6 && !cur.partial) return 'Semana ligera respecto a tu media: perfecta si era descarga.';
  return 'Carga en línea con tu media de las últimas semanas.';
}

// ── Estancamiento ──
class PlateauInfo { final String status, text; final List<String> tips; final double pctWeek; const PlateauInfo(this.status, this.text, [this.tips = const [], this.pctWeek = 0]); }
PlateauInfo plateau(String ex, List<SetObs> sets, {String? today}) {
  final hoy = today ?? todayKey(); final k = strength(ex, sets, today: hoy);
  final obs = sessionObs(ex, sets.where((s) => s.day.compareTo(hoy) <= 0 && s.day.compareTo(addDays(hoy, -56)) >= 0));
  final weeks = obs.map((o) => mondayKey(o.day)).toSet().length;
  if (k == null || weeks < 4) return const PlateauInfo('datos', 'Necesito 4 semanas de datos para valorar tu progreso.');
  final before = k.at(addDays(hoy, -28)); final d4 = before == null ? 0.0 : (k.level - before.level) / before.level * 100;
  final recent = obs.where((o) => o.day.compareTo(addDays(hoy, -21)) >= 0).map((o) => o.z), older = obs.where((o) => o.day.compareTo(addDays(hoy, -21)) < 0).map((o) => o.z);
  final newBest = recent.isEmpty || older.isEmpty || recent.reduce(math.max) > older.reduce(math.max) * 1.01;
  final info = exerciseByName(ex);
  final alt = library.where((e) => e.name != ex && e.group == info?.group && e.compound == info?.compound).toList()..sort((a, b) => b.hypertrophy - a.hypertrophy);
  if (d4 < -2) return PlateauInfo('baja', 'Tu fuerza cae un ${_f1(d4.abs())} % en 4 semanas.', ['Haz una descarga: mitad de series y 2 reps más en reserva durante una semana.', 'Revisa sueño (7–9 h) y proteína (1,6–2,2 g/kg al día).'], d4 / 4);
  if (d4 < 1 && !newBest) {
    return PlateauInfo('estancado', 'Estancado: sin récord en 3 semanas y menos de un 1 % de mejora en 4.', [
      (info?.repMin ?? 8) <= 6 ? 'Cambia a 10–15 reps durante 4 semanas.' : 'Pasa a 5–8 reps con más carga durante 4 semanas.',
      if (alt.isNotEmpty) 'Prueba una variante: ${alt.first.name}.', 'Añade 1–2 series semanales si te recuperas bien.'], d4 / 4);
  }
  return PlateauInfo('sube', 'Últimas 4 semanas: ${d4 >= 0 ? '+' : '−'}${_f1(d4.abs())} % de fuerza estimada.', const [], d4 / 4);
}

// ── Objetivo de press de banca ──
class BenchProjection { final double? current, goal, ratePerWeek; final String? eta; final List<(String, double)> history; const BenchProjection(this.current, this.goal, this.ratePerWeek, this.eta, this.history); }
const barbellBench = 'Press de banca con barra';
BenchProjection benchProjection(List<SetObs> sets, Profile p, {String? today}) {
  final hoy = today ?? todayKey();
  // Con barra registrada se usa la barra (kg reales); si no, el press con mancuernas convertido a barra.
  final useBar = sets.any((s) => s.exercise == barbellBench);
  final f = useBar ? 1.0 : 2.5; double eq(double x) => x * f;
  final k = useBar ? strength(barbellBench, sets, today: hoy) : strength(benchExercise, sets, today: hoy, seedKg: p.benchKg, seedReps: p.benchReps);
  if (k == null) return BenchProjection(null, p.benchGoalKg, null, null, const []);
  final g = (p.benchGoalKg ?? 100) / f; const tau = 26.0;
  String? eta;
  if (k.level >= g) { eta = hoy; } else if (k.trend > 0) { for (var t = 1; t <= 156; t++) { if (k.level + k.trend * tau * (1 - math.exp(-t / tau)) >= g) { eta = addDays(mondayKey(hoy), t * 7); break; } } }
  return BenchProjection(eq(k.level), p.benchGoalKg, eq(k.trend), eta, [for (final s in k.series) (s.day, eq(s.level))]);
}

// ── Peso corporal ──
List<(String, double, double)> weightTrend(List<BodyLog> body) {
  final pts = body.where((b) => (b.weightKg ?? 0) > 0).toList()..sort((a, b) => a.date.compareTo(b.date));
  double? t; String? prev; final out = <(String, double, double)>[];
  for (final b in pts) { if (t == null) { t = b.weightKg!; } else { final a = 1 - math.exp(-math.max(1, daysBetween(prev!, b.date)) / 7); t = t + a * (b.weightKg! - t); } prev = b.date; out.add((b.date, b.weightKg!, t)); }
  return out;
}
(double, String)? weightRate(List<(String, double, double)> tr, String goal) {
  if (tr.length < 2) return null;
  final last = tr.last; final ref = tr.reversed.firstWhere((p) => daysBetween(p.$1, last.$1) >= 14, orElse: () => tr.first);
  final dd = daysBetween(ref.$1, last.$1); if (dd < 7) return null;
  final kgWk = (last.$3 - ref.$3) / dd * 7; final pc = kgWk / last.$3 * 100;
  final advice = goal == 'definicion'
      ? (pc > -0.25 ? 'Bajas muy despacio: quita unas 150–200 kcal al día.' : pc < -1 ? 'Bajas rápido: riesgo de perder músculo. Añade unas 150 kcal al día.' : 'Ritmo ideal para perder grasa sin perder músculo (0,25–1 % por semana).')
      : (pc < 0.1 ? 'Subes muy despacio para ganar músculo: añade unas 150–200 kcal al día.' : pc > 0.6 ? 'Subes rápido: probablemente ganas más grasa de la necesaria. Quita unas 150 kcal al día.' : 'Ritmo ideal para ganar músculo (0,1–0,5 % por semana).');
  return (kgWk, advice);
}

// ── Constancia ──
int weekStreak(List<Workout> ws, int perWeek, {String? today}) {
  final byWeek = <String, int>{};
  for (final w in ws) { if (w.status != 'active') byWeek[mondayKey(w.day)] = (byWeek[mondayKey(w.day)] ?? 0) + 1; }
  var wk = mondayKey(today ?? todayKey()); var run = 0;
  if ((byWeek[wk] ?? 0) >= perWeek) run++;
  wk = addDays(wk, -7);
  while ((byWeek[wk] ?? 0) >= math.max(1, perWeek - 1)) { run++; wk = addDays(wk, -7); }
  return run;
}

// ── Radar muscular: series de las últimas 4 semanas por semana, relativas a tu objetivo ──
Map<String, double> radar(List<SetObs> sets, Level level, {String? today}) {
  final hoy = today ?? todayKey(); final m = muscleSets(sets, addDays(hoy, -27), hoy); final (_, target, _) = volumeRange(level);
  return {for (final g in radarGroups) g: (m[g]! / 4) / target};
}

// ── Recomendaciones del día (lo más importante primero) ──
class Insight { final String title, detail; final bool warn; const Insight(this.title, this.detail, {this.warn = false}); }
List<Insight> insights({required Profile p, required List<Workout> ws, required List<SetObs> sets, required List<Routine> routines, required MesoWeek meso, required Readiness ready, List<BodyLog> body = const []}) {
  final out = <Insight>[]; final hoy = todayKey();
  if (meso.deload) out.add(Insight('Semana de descarga', meso.detail));
  if (ready.score <= -2 || ready.mult < 1) out.add(Insight(ready.label, ready.detail, warn: true));
  final falling = <String>[];
  for (final ex in {for (final s in sets) s.exercise}) { final pl = plateau(ex, sets, today: hoy); if (pl.status == 'baja') falling.add(ex); }
  if (falling.length >= 2 && !meso.deload) out.add(Insight('Toca descargar', 'Tu fuerza baja en ${falling.length} ejercicios. Una semana de descarga ahora te hará progresar más.', warn: true));
  final planned = plannedSets(routines, sessionsPerWeek(p)); final (lo, _, hi) = volumeRange(p.level);
  final low = radarGroups.where((g) => planned[g]! < lo).toList(); final high = radarGroups.where((g) => planned[g]! > hi).toList();
  if (low.isNotEmpty) out.add(Insight('Poco volumen en ${low.take(3).join(', ')}', 'Tu plan da menos de ${lo.round()} series por semana a ${low.length == 1 ? 'ese músculo' : 'esos músculos'}. Añade 2–4 series para crecer mejor.'));
  if (high.isNotEmpty) out.add(Insight('Mucho volumen en ${high.take(3).join(', ')}', 'Más de ${hi.round()} series por semana: si no recuperas, recorta un poco.'));
  final wr = weightRate(weightTrend(body), p.goal); if (wr != null) out.add(Insight('Peso: ${wr.$1 >= 0 ? '+' : '−'}${_f1(wr.$1.abs())} kg por semana', wr.$2));
  if (ws.where((w) => w.status != 'active').isEmpty) out.add(const Insight('Empieza cuando quieras', 'Tu primer entreno calibra las cargas. Desde el segundo, te digo cuánto levantar en cada serie.'));
  return out;
}
