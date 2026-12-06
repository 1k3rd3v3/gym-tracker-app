// Seguimiento y motivación: rachas, objetivo semanal, logros, calendario de calor, mapa muscular y recuperación.
import 'dart:math' as math;
import '../data/library.dart';
import '../data/models.dart';
import 'splits.dart';
import 'training.dart';

/// Días seguidos «sin fallar»: los días de entreno previstos se cumplieron (los de descanso cuentan).
/// Hoy no rompe la racha si aún no has entrenado. Con días alternos, fallas si pasan más de 2 días sin entrenar.
int dayStreak(List<Workout> done, Profile p, {String? today}) {
  final hoy = today ?? todayKey(); final trained = {for (final w in done) w.day};
  if (trained.isEmpty) return 0;
  final first = trained.reduce((a, b) => a.compareTo(b) < 0 ? a : b);
  final eod = splitById(p.split).everyOtherDay;
  var n = 0; var d = hoy; var gap = 0;
  for (var i = 0; i < 400 && d.compareTo(first) >= 0; i++) {
    final wd = parseDay(d).weekday; final did = trained.contains(d);
    if (did) { gap = 0; } else { gap++; }
    final missed = !did && d != hoy && (eod ? gap > 2 : p.days.contains(wd));
    if (missed) break;
    n++; d = addDays(d, -1);
  }
  return n;
}

/// Entrenos de esta semana (lunes a domingo).
int thisWeek(List<Workout> done, {String? today}) { final m = mondayKey(today ?? todayKey()); return done.where((w) => w.day.compareTo(m) >= 0).length; }

/// Volumen diario (kg × reps) de las últimas `weeks` semanas, para el calendario de calor.
Map<String, double> dailyVolume(List<Workout> done) { final out = <String, double>{}; for (final w in done) { out[w.day] = (out[w.day] ?? 0) + math.max(w.volume, w.doneSets.length * 100.0); } return out; }

/// Series de los últimos 7 días por grupo, relativas a tu objetivo semanal (para el mapa muscular).
Map<String, double> muscleHeat(List<SetObs> sets, Level l, {String? today}) {
  final hoy = today ?? todayKey(); final m = muscleSets(sets, addDays(hoy, -6), hoy); final (_, target, _) = volumeRange(l);
  return {for (final e in m.entries) e.key: e.value / target};
}
/// Músculos trabajados fuerte en las últimas 48 h (todavía recuperando).
Set<String> recovering(List<SetObs> sets, {String? today}) {
  final hoy = today ?? todayKey(); final m = muscleSets(sets, addDays(hoy, -1), hoy);
  return {for (final e in m.entries) if (e.value >= 4) e.key};
}

class Achievement { final String id, title, detail, icon; final double progress; const Achievement(this.id, this.title, this.detail, this.icon, this.progress); bool get done => progress >= 1; }

/// Récords de 1RM estimado batidos a lo largo del historial.
int prCount(List<SetObs> sets) {
  final best = <String, double>{}; var n = 0; final seen = <String>{};
  for (final s in sets) {
    final b = best[s.exercise];
    if (b != null && s.e > b * 1.001 && !seen.contains('${s.exercise}${s.day}')) { n++; seen.add('${s.exercise}${s.day}'); }
    if (b == null || s.e > b) best[s.exercise] = s.e;
  }
  return n;
}

List<Achievement> achievements({required List<Workout> done, required List<SetObs> sets, required Profile p, required List<Checkin> checkins, BenchProjection? bench}) {
  final n = done.length; final ton = sets.fold(0.0, (a, s) => a + s.kg * s.reps) / 1000; final ws = weekStreak(done, p.goalPerWeek); final prs = prCount(sets);
  final cam = done.fold(0, (a, w) => a + w.sets.where((s) => s.cam != null).length);
  final early = done.any((w) => w.startedAt.hour < 8); final late = done.any((w) => w.startedAt.hour >= 21);
  final days = checkins.map((c) => c.date).toSet(); var diary = 0; for (var d = todayKey(); days.contains(d); d = addDays(d, -1)) { diary++; }
  double r(num a, num b) => (a / b).clamp(0.0, 1.0).toDouble();
  return [
    Achievement('first', 'Primer paso', 'Termina tu primer entreno', '1', r(n, 1)),
    Achievement('w10', 'Constante', '10 entrenos', '10', r(n, 10)),
    Achievement('w50', 'Disciplina', '50 entrenos', '50', r(n, 50)),
    Achievement('w100', 'Centenario', '100 entrenos', '100', r(n, 100)),
    Achievement('w250', 'Leyenda', '250 entrenos', '250', r(n, 250)),
    Achievement('s4', 'Un mes en racha', '4 semanas cumpliendo tu objetivo', 'flame', r(ws, 4)),
    Achievement('s12', 'Trimestre de hierro', '12 semanas seguidas', 'flame', r(ws, 12)),
    Achievement('s26', 'Medio año', '26 semanas seguidas', 'flame', r(ws, 26)),
    Achievement('t10', '10 toneladas', 'Volumen acumulado', 'ton', r(ton, 10)),
    Achievement('t100', '100 toneladas', 'Volumen acumulado', 'ton', r(ton, 100)),
    Achievement('t500', '500 toneladas', 'Volumen acumulado', 'ton', r(ton, 500)),
    Achievement('pr10', 'Batidor de récords', '10 récords de fuerza', 'trophy', r(prs, 10)),
    Achievement('pr50', 'Imparable', '50 récords de fuerza', 'trophy', r(prs, 50)),
    Achievement('cam1', 'Visión artificial', 'Primera serie medida con la cámara', 'cam', r(cam, 1)),
    Achievement('cam50', 'Técnica medida', '50 series con la cámara', 'cam', r(cam, 50)),
    Achievement('diary7', 'Escucha tu cuerpo', '7 días seguidos con el diario', 'heart', r(diary, 7)),
    Achievement('early', 'Madrugador', 'Entrena antes de las 8:00', 'sun', early ? 1 : 0),
    Achievement('late', 'Nocturno', 'Entrena después de las 21:00', 'moon', late ? 1 : 0),
    Achievement('bench', 'Objetivo de press', 'Alcanza tu objetivo de press de banca', 'target', bench?.current == null ? 0 : r(bench!.current!, bench.goal ?? 100)),
  ];
}

/// Distribución del volumen por grupo (porcentaje), para ver el equilibrio.
Map<String, double> muscleShare(List<SetObs> sets, String from, String to) {
  final m = muscleSets(sets, from, to); final tot = m.values.fold(0.0, (a, b) => a + b);
  return tot <= 0 ? {} : {for (final e in m.entries) if (e.value > 0 && muscleGroups.contains(e.key)) e.key: e.value / tot};
}
