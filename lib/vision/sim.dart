// Cuerpo sintético (33 puntos) que hace un ejercicio con un tempo realista y fatiga, o se mueve al azar.
// Sirve para dos cosas: las pruebas automáticas del contador y la demo «probar sin cámara» de la app.
import 'dart:math' as math;
import 'motion.dart';
import 'pose.dart';

const _hImg = 0.78; // estatura en la imagen (fracción del alto)
const _seg = {'tronco': 0.288 * _hImg, 'brazo': 0.186 * _hImg, 'antebrazo': 0.146 * _hImg, 'muslo': 0.245 * _hImg, 'pierna': 0.246 * _hImg, 'pie': 0.1 * _hImg, 'cabeza': 0.13 * _hImg};
double _rad(double d) => d * math.pi / 180;
(double, double) _go((double, double) p, double dirDeg, double len) => (p.$1 + math.cos(_rad(dirDeg)) * len, p.$2 + math.sin(_rad(dirDeg)) * len); // y hacia arriba

/// Direcciones absolutas (grados, 0 = derecha, 90 = arriba) de cada segmento en una vista lateral.
class Dirs { final double torso, arm, fore, thigh, shank, foot; const Dirs({this.torso = 90, this.arm = -90, this.fore = -90, this.thigh = -90, this.shank = -90, this.foot = 0}); }

/// Construye los 33 puntos de una vista lateral a partir de la cadera y las direcciones.
List<Lm> sideFigure(double hipX, double hipY, Dirs d, {double far = 0.012, double vis = 0.95, bool fromAnkle = false, double ankleX = 0.5, double ankleY = 0.92}) {
  late (double, double) hipP, knee, ankle;
  if (fromAnkle) { ankle = (ankleX, 1 - ankleY); knee = _go(ankle, d.shank + 180, _seg['pierna']!); hipP = _go(knee, d.thigh + 180, _seg['muslo']!); }
  else { hipP = (hipX, 1 - hipY); knee = _go(hipP, d.thigh, _seg['muslo']!); ankle = _go(knee, d.shank, _seg['pierna']!); }
  final shoulder = _go(hipP, d.torso, _seg['tronco']!); final elbow = _go(shoulder, d.arm, _seg['brazo']!); final wrist = _go(elbow, d.fore, _seg['antebrazo']!);
  final hand = _go(wrist, d.fore, 0.03); final foot = _go(ankle, d.foot, _seg['pie']!); final heel = _go(ankle, d.foot + 180, 0.025);
  final head = _go(shoulder, d.torso, _seg['cabeza']!);
  Lm pt((double, double) p, double dx, double v) => Lm(p.$1 + dx, 1 - p.$2, 0, v);
  final out = List<Lm>.filled(33, const Lm(0, 0, 0, 0));
  for (var i = 0; i <= 10; i++) { out[i] = pt(head, 0.01 * (i.isEven ? 1 : -1), vis); }
  void pair(int l, int r, (double, double) p) { out[l] = pt(p, 0, vis); out[r] = pt(p, far, vis * 0.7); }
  pair(11, 12, shoulder); pair(13, 14, elbow); pair(15, 16, wrist); pair(17, 18, hand); pair(19, 20, hand); pair(21, 22, hand);
  pair(23, 24, hipP); pair(25, 26, knee); pair(27, 28, ankle); pair(29, 30, heel); pair(31, 32, foot);
  return out;
}

/// Vista frontal (para elevaciones laterales): brazos abiertos `abd` grados desde abajo.
List<Lm> frontFigure(double cx, double abdL, double abdR, {double vis = 0.95}) {
  final shW = 0.23 * _hImg, hipW = 0.17 * _hImg; final shY = 0.30, hipY = shY + 0.288 * _hImg;
  final kneeY = hipY + 0.245 * _hImg, ankY = kneeY + 0.246 * _hImg;
  Lm p(double x, double y) => Lm(x, y, 0, vis);
  final out = List<Lm>.filled(33, const Lm(0, 0, 0, 0));
  for (var i = 0; i <= 10; i++) { out[i] = p(cx + (i.isEven ? 0.01 : -0.01), shY - 0.1); }
  final shL = (cx - shW / 2, shY), shR = (cx + shW / 2, shY);
  (double, double) arm((double, double) s, double abd, int sign, double len) => (s.$1 + sign * math.sin(_rad(abd)) * len, s.$2 + math.cos(_rad(abd)) * len);
  final elL = arm(shL, abdL, -1, _seg['brazo']!), elR = arm(shR, abdR, 1, _seg['brazo']!);
  final wrL = arm(elL, abdL, -1, _seg['antebrazo']!), wrR = arm(elR, abdR, 1, _seg['antebrazo']!);
  out[11] = p(shL.$1, shL.$2); out[12] = p(shR.$1, shR.$2); out[13] = p(elL.$1, elL.$2); out[14] = p(elR.$1, elR.$2); out[15] = p(wrL.$1, wrL.$2); out[16] = p(wrR.$1, wrR.$2);
  for (final i in [17, 19, 21]) { out[i] = out[15]; } for (final i in [18, 20, 22]) { out[i] = out[16]; }
  out[23] = p(cx - hipW / 2, hipY); out[24] = p(cx + hipW / 2, hipY); out[25] = p(cx - hipW / 2, kneeY); out[26] = p(cx + hipW / 2, kneeY);
  out[27] = p(cx - hipW / 2, ankY); out[28] = p(cx + hipW / 2, ankY); out[29] = out[27]; out[30] = out[28]; out[31] = p(cx - hipW / 2 - 0.02, ankY + 0.01); out[32] = p(cx + hipW / 2 + 0.02, ankY + 0.01);
  return out;
}

/// Progreso 0–1 de una repetición con tempo: pausa, fase 1, pausa, fase 2. La fase concéntrica se hace más lenta con la fatiga.
class Tempo {
  final double con, ecc, pause; final int reps; final double fatigue; final bool conFirst;
  const Tempo({this.con = 1.0, this.ecc = 2.0, this.pause = 0.35, this.reps = 8, this.fatigue = 0.07, this.conFirst = false});
  double conAt(int i) => con * (1 + fatigue * i);
  double repDur(int i) => pause * 2 + ecc + conAt(i);
  /// Devuelve (progreso, índice de rep); progreso 0 = posición inicial.
  (double, int) at(double t) {
    var tt = t - 1.5; if (tt < 0) return (0, -1); // 1,5 s quieto al principio (calibración)
    for (var i = 0; i < reps; i++) {
      final d = repDur(i); if (tt > d) { tt -= d; continue; }
      final first = conFirst ? conAt(i) : ecc, second = conFirst ? ecc : conAt(i);
      double e(double x) => 0.5 - 0.5 * math.cos(math.pi * x.clamp(0.0, 1.0));
      if (tt < pause) return (0, i);
      if (tt < pause + first) return (e((tt - pause) / first), i);
      if (tt < pause * 2 + first) return (1, i);
      return (1 - e((tt - pause * 2 - first) / second), i);
    }
    return (0, reps);
  }
  double total() { var s = 1.5; for (var i = 0; i < reps; i++) { s += repDur(i); } return s + 1; }
}
const conFirstKeys = {'curl', 'row', 'raise_lat', 'raise_rear', 'shrug', 'leg_curl', 'hip_thrust', 'calf'};

/// Fotograma de un ejercicio simulado (vista adecuada al patrón).
List<Lm> exerciseFigure(Motion m, double p) {
  double lerp(double a, double b) => a + (b - a) * p;
  switch (m.key) {
    case 'squat': case 'lunge':
      return sideFigure(0, 0, Dirs(torso: lerp(88, 55), thigh: lerp(-92, -10), shank: lerp(-90, -125), arm: lerp(-70, -40), fore: 60, foot: 0), fromAnkle: true);
    case 'hinge':
      return sideFigure(0.5, 0.45, Dirs(torso: lerp(88, 15), thigh: -95, shank: -88, arm: lerp(-90, -95), fore: lerp(-90, -95)));
    case 'press_h': case 'press_i': case 'fly': case 'pullover': case 'ext_lying': case 'leg_curl': case 'leg_raise':
      final torso = m.key == 'press_i' ? 30.0 : 3.0;
      return sideFigure(0.38, 0.55, Dirs(torso: torso, arm: lerp(88, -55), fore: lerp(90, 90), thigh: 200, shank: -90, foot: 0));
    case 'raise_lat': case 'raise_rear': case 'shrug':
      return frontFigure(0.5, lerp(8, 85), lerp(8, 85));
    case 'press_seat': case 'press_stand': case 'row_seat':
      // Sentado y erguido; la mano va y viene en horizontal a la altura del hombro (cinemática inversa).
      final a = _seg['brazo']!, b = _seg['antebrazo']!, reach = a + b;
      final d = (m.key == 'row_seat' ? lerp(0.96, 0.3) : lerp(0.96, 0.3)) * reach;
      final th = math.acos(((a * a + d * d - b * b) / (2 * a * d)).clamp(-1.0, 1.0));
      final ex = a * math.cos(-th), ey = a * math.sin(-th);
      final arm = -th * 180 / math.pi, fore = math.atan2(0 - ey, d - ex) * 180 / math.pi;
      return sideFigure(0.42, 0.52, Dirs(torso: 88, arm: arm, fore: fore, thigh: 0, shank: -90));
    case 'curl': case 'row': case 'ext_oh': case 'press_v': default:
      final torso = m.posture == Posture.bentOver ? 30.0 : 88.0;
      final arm = m.key == 'row' ? -90.0 : -88.0;
      // Curl: el antebrazo sube; en los patrones de empuje se empieza con el codo estirado y se flexiona.
      return sideFigure(0.5, 0.5, Dirs(torso: torso, arm: arm, fore: lerp(-91, 45), thigh: -90, shank: -90));
  }
}

/// Generador de fotogramas con ruido gaussiano (σ en fracción de imagen) y, opcionalmente, movimientos al azar.
class Simulator {
  final Motion m; final Tempo tempo; final double noise, fps; final math.Random rnd;
  Simulator(this.m, {Tempo? tempo, this.noise = 0.003, this.fps = 30, int seed = 7, int reps = 8}) : tempo = tempo ?? Tempo(reps: reps, conFirst: conFirstKeys.contains(m.key)), rnd = math.Random(seed);
  double _g() { final u = 1 - rnd.nextDouble(), v = rnd.nextDouble(); return math.sqrt(-2 * math.log(u)) * math.cos(2 * math.pi * v); }
  List<Lm> jitter(List<Lm> l) => [for (final p in l) Lm(p.x + _g() * noise, p.y + _g() * noise, p.z, p.v)];
  PoseFrame frameAt(double t) => PoseFrame(t, jitter(exerciseFigure(m, tempo.at(t).$1)), 1.0);
  Iterable<PoseFrame> frames() sync* { for (var t = 0.0; t < tempo.total(); t += 1 / fps) { yield frameAt(t); } }
}

/// Persona de pie moviendo los brazos al azar (lo que antes contaba 60 «repeticiones»).
Iterable<PoseFrame> armWaving({double seconds = 40, double fps = 30, int seed = 3, double walk = 0}) sync* {
  final r = math.Random(seed); final f = [for (var i = 0; i < 6; i++) 0.3 + r.nextDouble() * 1.4]; final ph = [for (var i = 0; i < 6; i++) r.nextDouble() * 6.28];
  for (var t = 0.0; t < seconds; t += 1 / fps) {
    final arm = -90 + 80 * math.sin(f[0] * t + ph[0]) + 40 * math.sin(f[1] * t + ph[1]);
    final fore = arm + 70 + 70 * math.sin(f[2] * t + ph[2]);
    final hipX = 0.5 + walk * math.sin(0.25 * t);
    final l = sideFigure(hipX, 0.5, Dirs(torso: 88 + 4 * math.sin(f[3] * t), arm: arm, fore: fore));
    yield PoseFrame(t, [for (final p in l) Lm(p.x + (r.nextDouble() - 0.5) * 0.006, p.y + (r.nextDouble() - 0.5) * 0.006, 0, p.v)], 1.0);
  }
}

/// Persona andando por la sala con los brazos colgando y las rodillas flexionándose al caminar.
Iterable<PoseFrame> walking({double seconds = 30, double fps = 30}) sync* {
  for (var t = 0.0; t < seconds; t += 1 / fps) {
    final s = math.sin(2 * math.pi * 0.9 * t);
    final l = sideFigure(0.2 + 0.6 * (0.5 + 0.5 * math.sin(0.2 * t)), 0.5, Dirs(torso: 88, arm: -90 + 25 * s, fore: -80 + 30 * s, thigh: -90 + 25 * s, shank: -90 + 35 * math.max(0, s)));
    yield PoseFrame(t, l, 1.0);
  }
}
