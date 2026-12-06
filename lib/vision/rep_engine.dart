// Contador de repeticiones robusto (ver motion.dart para las reglas).
// Entrada: fotogramas de pose a cualquier frecuencia (10–60 Hz). Salida: estado en vivo, fase (excéntrica,
// concéntrica, pausa), repeticiones válidas con su recorrido, tiempos, velocidad y potencia, y los movimientos
// descartados con el motivo (para que entiendas por qué algo no ha contado).
import 'dart:math' as math;
import 'filters.dart';
import 'motion.dart';
import 'pose.dart';

enum EngineState { searching, placing, calibrating, counting }
enum Phase { rest, ecc, con, pause }

class RepInfo {
  final int index; final double t0, t1, rom, ecc, con, pause, mcv, peakV, power; final double? dtw; final List<String> flags; final List<double> trace;
  const RepInfo({required this.index, required this.t0, required this.t1, required this.rom, required this.ecc, required this.con, required this.pause, required this.mcv, required this.peakV, required this.power, this.dtw, this.flags = const [], this.trace = const []});
  double get duration => t1 - t0;
  Map<String, dynamic> toJson() => {'i': index, 'rom': _r(rom, 1), 'ecc': _r(ecc, 2), 'con': _r(con, 2), 'pausa': _r(pause, 2), 'mcv': _r(mcv, 3), 'vmax': _r(peakV, 3), 'w': _r(power, 0), 'dtw': dtw == null ? null : _r(dtw!, 3), 'flags': flags};
  static RepInfo fromJson(Map<String, dynamic> j) => RepInfo(index: j['i'] as int, t0: 0, t1: ((j['ecc'] ?? 0) as num).toDouble() + ((j['con'] ?? 0) as num).toDouble() + ((j['pausa'] ?? 0) as num).toDouble(), rom: (j['rom'] as num).toDouble(), ecc: (j['ecc'] as num).toDouble(), con: (j['con'] as num).toDouble(), pause: ((j['pausa'] ?? 0) as num).toDouble(), mcv: ((j['mcv'] ?? 0) as num).toDouble(), peakV: ((j['vmax'] ?? 0) as num).toDouble(), power: ((j['w'] ?? 0) as num).toDouble(), dtw: (j['dtw'] as num?)?.toDouble(), flags: ((j['flags'] as List?) ?? const []).cast<String>());
}
double _r(double x, int d) { final m = math.pow(10, d); return (x * m).round() / m; }

class EngineEvent {
  final String type; // ready, rep, rejected, lost, placing
  final RepInfo? rep; final String? reason;
  const EngineEvent(this.type, {this.rep, this.reason});
}

class _Sample { final double t, sig, e; final double? stable; final Lm track, hipC; final double torso; final bool ok; final double vis; final List<double> dirs;
  const _Sample(this.t, this.sig, this.e, this.stable, this.track, this.hipC, this.torso, this.ok, this.vis, this.dirs); }
double _adiff(double a, double b) { var d = (a - b).abs() % 360; if (d > 180) d = 360 - d; return d; }

class RepEngine {
  final Motion m; final double heightM, loadKg, bodyKg;
  RepEngine(this.m, {this.heightM = 1.75, this.loadKg = 0, this.bodyKg = 75});

  final _smooth = PoseSmoother();
  EngineState state = EngineState.searching;
  Phase phase = Phase.rest;
  String message = 'Busco tu cuerpo…';
  final reps = <RepInfo>[];
  final rejected = <String>[];
  String? lastReject; double _lastRejectT = -9;
  PoseFrame? frame; // último fotograma filtrado (para dibujar)
  double progress = 0; // 0–1: recorrido de la rep en curso respecto al de referencia
  int side = 0;

  double _t = 0, _stillSince = -1, _badSince = -1, _lostSince = -1, _r0 = 0;
  double _armRef = 0, _torsoRef = 0, _shRef = 0, _hipRef = 0;
  /// Puerta externa (verificación de equipo y lugar): si devuelve un motivo, la repetición no cuenta.
  String? Function()? gate;
  final _vt = <double>[], _vs = <double>[];
  final _scales = <double>[];
  List<_Sample>? _rep; int _dir = 0; double _peak = 0;
  final _pre = <_Sample>[]; // muestras recientes en reposo (para fechar bien el inicio de la rep)
  List<double>? _pose0; // configuración del cuerpo en la posición inicial calibrada
  bool _returning = false; double _minE = 0, _retSince = 0;
  List<_Sample>? _tail; int _tailIdx = -1; // cola de la última rep (para medir bien la fase final)
  List<double>? _template; double? _templateRom;

  double get scale { if (_scales.isEmpty) return 0; final s = [..._scales]..sort(); return s[s.length ~/ 2]; }
  bool get counting => state == EngineState.counting;
  double get velocity => slope(_vt, _vs);
  bool get rejectVisible => lastReject != null && _t - _lastRejectT < 2.5;

  // ── Señales ──
  double? _jointAngle(String j, PoseFrame f, int s) => switch (j) {
    'codo' => angle(f.p(sh(s)), f.p(el(s)), f.p(wr(s))),
    'hombro' => angle(f.p(hip(s)), f.p(sh(s)), f.p(el(s))),
    'rodilla' => angle(f.p(hip(s)), f.p(kn(s)), f.p(an(s))),
    'cadera' => angle(f.p(sh(s)), f.p(hip(s)), f.p(kn(s))),
    'tobillo' => angle(f.p(kn(s)), f.p(an(s)), f.p(ft(s))),
    _ => null,
  };
  List<int> _ids(String j, int s) => switch (j) {
    'codo' || 'mano' => [sh(s), el(s), wr(s)], 'hombro' => [hip(s), sh(s), el(s)], 'rodilla' => [hip(s), kn(s), an(s)],
    'cadera' => [sh(s), hip(s), kn(s)], 'tobillo' => [kn(s), an(s), ft(s)], 'encogimiento' => [L.shL, L.shR, L.hipL, L.hipR],
    'manos' => [L.shL, L.shR, L.wrL, L.wrR], 'rodillas' => [L.hipL, L.hipR, L.knL, L.knR], _ => const [],
  };
  double _signal(PoseFrame f, int s) {
    switch (m.signal) {
      case 'mano':
        final arm = dist(f.p(sh(s)), f.p(el(s))) + dist(f.p(el(s)), f.p(wr(s))); _armRef = math.max(_armRef * 0.999, arm);
        return (f.p(sh(s)).y - f.p(wr(s)).y) / math.max(1e-6, _armRef) * 100;
      case 'manos':
        final sw = dist(f.p(L.shL), f.p(L.shR)); _shRef = math.max(_shRef * 0.999, sw);
        return dist(f.p(L.wrL), f.p(L.wrR)) / math.max(1e-6, _shRef) * 100;
      case 'rodillas':
        final hw = dist(f.p(L.hipL), f.p(L.hipR)); _hipRef = math.max(_hipRef * 0.999, hw);
        return dist(f.p(L.knL), f.p(L.knR)) / math.max(1e-6, _hipRef) * 100;
      case 'encogimiento':
        final shC = mid(f.p(L.shL), f.p(L.shR)), hipC = mid(f.p(L.hipL), f.p(L.hipR));
        return (hipC.y - shC.y) / math.max(1e-6, _torsoRef) * 100;
      default: return _jointAngle(m.signal, f, s) ?? 0;
    }
  }
  double _sig(PoseFrame f) {
    if (!m.frontal) return _signal(f, side);
    final vl = visOf(f, _ids(m.signal, 0)), vr = visOf(f, _ids(m.signal, 1));
    if (vl > 0.5 && vr > 0.5) return (_signal(f, 0) + _signal(f, 1)) / 2;
    return _signal(f, vl >= vr ? 0 : 1);
  }
  double _seg(PoseFrame f, String seg, int s) => switch (seg) {
    'brazo' => dist(f.p(sh(s)), f.p(el(s))) + dist(f.p(el(s)), f.p(wr(s))), 'antebrazo' => dist(f.p(el(s)), f.p(wr(s))),
    'muslo' => dist(f.p(hip(s)), f.p(kn(s))), 'pierna' => dist(f.p(kn(s)), f.p(an(s))), _ => _torsoRef,
  };
  Lm _trackPoint(PoseFrame f, int s) => switch (m.track) {
    'cadera' => mid(f.p(L.hipL), f.p(L.hipR)), 'hombro' => mid(f.p(L.shL), f.p(L.shR)), 'tobillo' => f.p(an(s)), _ => f.p(wr(s)),
  };

  /// Direcciones absolutas de los segmentos que definen la pose (tronco, brazo, antebrazo o muslo y pierna).
  List<double> _dirs(PoseFrame f) {
    double d(Lm a, Lm b) => math.atan2(-(b.y - a.y), b.x - a.x) * 180 / math.pi;
    final upper = const {'codo', 'hombro', 'mano', 'encogimiento', 'manos'}.contains(m.signal) || m.track == 'muneca';
    final sides = m.frontal ? [0, 1] : [side];
    return [
      d(mid(f.p(L.hipL), f.p(L.hipR)), mid(f.p(L.shL), f.p(L.shR))),
      for (final s in sides) ...(upper ? [d(f.p(sh(s)), f.p(el(s))), d(f.p(el(s)), f.p(wr(s)))] : [d(f.p(hip(s)), f.p(kn(s))), d(f.p(kn(s)), f.p(an(s)))]),
    ];
  }
  /// Segmentos que no deberían moverse en la repetición (para comparar el final con la posición inicial).
  List<double> _fixed(List<double> d) => switch (m.signal) {
    _ when m.stable == 'hombro' => [d[0], for (var i = 1; i < d.length; i += 2) d[i]], // curl y extensiones: tronco y brazos quietos
    'cadera' => const [], // en la bisagra se mueve el tronco
    _ => [d[0]],
  };
  bool _sameAsStart(List<double> a, List<double> b, [double tol = 32]) { for (var i = 0; i < math.min(a.length, b.length); i++) { if (_adiff(a[i], b[i]) > tol) return false; } return true; }

  bool _postureOk(PoseFrame f, double tilt) {
    final shC = mid(f.p(L.shL), f.p(L.shR)), hipC = mid(f.p(L.hipL), f.p(L.hipR));
    if (tilt < m.torsoMin - 1e-9 || tilt > m.torsoMax + 1e-9) return false;
    // Ejercicios de vista frontal: los dos hombros tienen que verse separados (estás de frente a la cámara).
    if (m.frontal && dist(f.p(L.shL), f.p(L.shR)) < 0.45 * dist(mid(f.p(L.shL), f.p(L.shR)), mid(f.p(L.hipL), f.p(L.hipR)))) return false;
    final torso = dist(shC, hipC); final headUp = shC.y < hipC.y + 0.25 * torso;
    switch (m.posture) {
      case Posture.lyingFlat: return true;
      case Posture.inclined: return headUp;
      case Posture.upright: return headUp;
      case Posture.bentOver: return true;
      case Posture.anyPose: return true;
      case Posture.standing:
        final s = side; final leg = dist(f.p(hip(s)), f.p(kn(s))) + dist(f.p(kn(s)), f.p(an(s)));
        final ank = mid(f.p(L.anL), f.p(L.anR));
        return headUp && ank.y > hipC.y + 0.3 * leg && f.lm[an(s)].v > 0.4;
    }
  }

  void _reject(String why) { rejected.add(why); lastReject = why; _lastRejectT = _t; }

  /// Procesa un fotograma. Devuelve un evento si ha pasado algo (rep contada, descartada, listo, perdido).
  EngineEvent? push(PoseFrame raw) {
    final f = _smooth.apply(raw); frame = f; _t = f.t;
    // Lado más visible (con histéresis para no saltar de un lado a otro).
    final bs = bestSide(f); if (bs != side) { double vis(int s) => _ids(m.signal, s).fold(0.0, (a, i) => a + f.lm[i].v); if (vis(bs) > vis(side) + 0.3) side = bs; }
    final ids = [..._ids(m.signal, side), if (m.stable != null) ..._ids(m.stable!, side), L.shL, L.shR, L.hipL, L.hipR];
    final vis = m.frontal ? math.max(visOf(f, _ids(m.signal, 0)), visOf(f, _ids(m.signal, 1))) : visOf(f, ids.toSet().toList());
    final shC = mid(f.p(L.shL), f.p(L.shR)), hipC = mid(f.p(L.hipL), f.p(L.hipR));
    final torso = dist(shC, hipC); if (vis > 0.5) _torsoRef = _torsoRef == 0 ? torso : math.max(_torsoRef * 0.995, torso);
    // Escala métrica: el segmento menos acortado por la perspectiva da la mejor estimación de la estatura en imagen.
    if (vis > 0.5) {
      final s = side; final h = [dist(f.p(sh(s)), f.p(el(s))) / segFrac['brazo']!, dist(f.p(el(s)), f.p(wr(s))) / segFrac['antebrazo']!, dist(f.p(hip(s)), f.p(kn(s))) / segFrac['muslo']!, dist(f.p(kn(s)), f.p(an(s))) / segFrac['pierna']!, torso / segFrac['tronco']!].reduce(math.max);
      if (h > 0) { _scales.add(heightM / h); if (_scales.length > 90) _scales.removeAt(0); }
    }
    final tilt = tiltFromHorizontal(shC, hipC);
    final ok = vis >= 0.5 && _postureOk(f, tilt);
    final sig = _sig(f);
    _vt.add(f.t); _vs.add(sig); while (_vt.length > 6) { _vt.removeAt(0); _vs.removeAt(0); }
    final v = velocity; final still = v.abs() < math.max(12.0, m.expectedRom * 0.35);

    // Perder a la persona o salir de la postura detiene el conteo (sin borrar lo contado).
    if (vis < 0.4) {
      if (_lostSince < 0) _lostSince = f.t;
      if (f.t - _lostSince > 0.7 && state != EngineState.searching) { state = EngineState.searching; _rep = null; phase = Phase.rest; progress = 0; message = reps.isEmpty ? 'Busco tu cuerpo…' : 'No te veo bien: vuelve al encuadre'; return const EngineEvent('lost'); }
      if (state == EngineState.searching) { message = 'Busco tu cuerpo: que se vea ${m.signalLabel.toLowerCase()} entero'; }
      return null;
    }
    _lostSince = -1;
    if (!ok) {
      if (_badSince < 0) _badSince = f.t;
      if (state != EngineState.counting || f.t - _badSince > 1.2) {
        final was = state; state = EngineState.placing; _rep = null; phase = Phase.rest; progress = 0; _stillSince = -1;
        message = m.frontal ? 'Ponte de frente a la cámara, ${postureLabel(m)}' : 'Colócate ${postureLabel(m)}';
        if (was == EngineState.counting) return const EngineEvent('placing');
        return null;
      }
    } else { _badSince = -1; }

    if (state == EngineState.searching || state == EngineState.placing) { state = EngineState.calibrating; _stillSince = -1; }
    if (state == EngineState.calibrating) {
      message = 'Quieto en la posición inicial…';
      if (still && ok) { if (_stillSince < 0) _stillSince = f.t; } else { _stillSince = -1; }
      final need = reps.isEmpty ? 0.6 : 0.35;
      if (_stillSince >= 0 && f.t - _stillSince >= need) {
        _r0 = sig; _pose0 = _dirs(f); state = EngineState.counting; phase = Phase.rest; message = reps.isEmpty ? '¡Listo! Empieza cuando quieras' : 'Sigue';
        return const EngineEvent('ready');
      }
      return null;
    }

    // ── Contando ──
    final e = sig - _r0;
    final ref = _templateRom ?? m.expectedRom;
    final stableVal = m.stable == null ? null : _jointAngle(m.stable!, f, side);
    final dirs = _dirs(f);
    _Sample smp(double ee) => _Sample(f.t, sig, ee, stableVal, _trackPoint(f, side), hipC, torso, ok, vis, dirs);
    if (_rep == null) {
      progress = 0; phase = Phase.rest;
      // Vuelta al inicio tras una rep: se sigue midiendo (cola) y no se puede empezar otra hasta volver
      // cerca del reposo o hasta que el movimiento cambie claramente de sentido.
      if (_returning) {
        final ex0 = e * _dir; _tail?.add(smp(ex0)); if (ex0 < _minE) _minE = ex0;
        if (e.abs() < m.startThr * 0.5 && (still || e.abs() < 0.05 * m.expectedRom)) { _returning = false; _finishTail(); }
        else if (ex0 > _minE + m.startThr) {
          _returning = false; final t = _tail ?? const <_Sample>[]; _finishTail(); _peak = 0;
          final k = t.isEmpty ? 0 : t.indexWhere((x) => x.e <= _minE + 1e-9);
          _rep = t.isEmpty ? [smp(ex0)] : [...t.sublist(math.max(0, k))];
        } else if (still && f.t - _retSince > 0.8) { _returning = false; _finishTail(); _r0 = sig; _pose0 = dirs; }
        if (_rep == null) { message = '${reps.length} ${reps.length == 1 ? 'rep' : 'reps'}'; return null; }
      } else {
        if (still && e.abs() < m.startThr * 0.5) { _r0 += 0.08 * e; if (_pose0 != null) { for (var i = 0; i < math.min(_pose0!.length, dirs.length); i++) { if (_adiff(_pose0![i], dirs[i]) < 20) _pose0![i] += 0.05 * ((dirs[i] - _pose0![i] + 540) % 360 - 180); } } }
        _pre.add(smp(e)); while (_pre.length > 45) { _pre.removeAt(0); }
        if (e.abs() >= m.startThr) {
          _dir = e.sign.toInt(); _peak = 0;
          // Fecha el inicio en el último instante cerca del reposo (no cuando cruzó el umbral).
          var k = _pre.length - 1; while (k > 0 && (_pre[k - 1].e * _dir) > 0.06 * m.expectedRom && f.t - _pre[k - 1].t < 2) { k--; }
          _rep = [for (final x in _pre.sublist(k)) _Sample(x.t, x.sig, x.e * _dir, x.stable, x.track, x.hipC, x.torso, x.ok, x.vis, x.dirs)];
          _pre.clear();
        } else { message = reps.isEmpty ? '¡Listo! Empieza cuando quieras' : '${reps.length} ${reps.length == 1 ? 'rep' : 'reps'}'; return null; }
      }
    }
    final ex = e * _dir;
    if (_rep!.isEmpty || _rep!.last.t < f.t) _rep!.add(smp(ex));
    if (ex > _peak) _peak = ex;
    progress = (ex / ref).clamp(0.0, 1.2);
    final vThr = math.max(8.0, m.expectedRom * 0.12);
    phase = v * m.conDir > vThr ? Phase.con : v * m.conDir < -vThr ? Phase.ecc : Phase.pause;
    final dur = f.t - _rep!.first.t;
    if (ex < -m.startThr) { _rep = null; _r0 = sig; return null; } // oscilación alrededor del reposo: no es una rep
    if (dur > 15) { _reject('Demasiado lenta: ¿te has parado a mitad?'); _rep = null; if (still) _r0 = sig; return EngineEvent('rejected', reason: lastReject); }
    if (_peak >= m.startThr && ex <= math.max(0.3 * _peak, m.startThr * 0.6)) {
      final samples = _rep!; _rep = null; phase = Phase.rest; progress = 0;
      _returning = true; _minE = ex; _retSince = f.t;
      return _evaluate(samples, f);
    }
    return null;
  }

  /// Tiempos de cada fase a partir de la trayectoria: fase 1 hasta llegar al 95 % del recorrido, pausa arriba y fase 2.
  (double, double, double, int, int) _phases(List<_Sample> s, double rom) {
    final hi = 0.97 * rom, lo = 0.03 * rom;
    var a = 0; while (a < s.length - 1 && s[a].e <= lo) { a++; } a = math.max(0, a - 1);
    var b = a; while (b < s.length - 1 && s[b].e < hi) { b++; }
    var c = b; while (c < s.length - 1 && s[c].e >= hi) { c++; }
    var d = s.length - 1; while (d > c && s[d].e <= lo) { d--; } d = math.min(s.length - 1, d + 1);
    final p1 = s[b].t - s[a].t, top = s[c].t - s[b].t, p2 = s[d].t - s[c].t;
    final firstIsCon = _dir == m.conDir;
    return firstIsCon ? (p1, p2, top, a, b) : (p2, p1, top, c, d); // (con, ecc, pausa, inicio con, fin con)
  }

  void _finishTail() {
    final t = _tail; if (t == null) return; _tail = null;
    if (_tailIdx < 0 || _tailIdx >= reps.length) return;
    final r = reps[_tailIdx]; final full = [..._repSamples, ...t];
    reps[_tailIdx] = _measure(full, r.rom, r.index, r.dtw, r.flags, r.trace);
  }
  List<_Sample> _repSamples = const [];

  RepInfo _measure(List<_Sample> s, double rom, int index, double? dtw, List<String> flags0, List<double> trace) {
    final (con, ecc, pause, cs, ce) = _phases(s, rom);
    final sc = scale; double mcv = 0, peakV = 0, vert = 1;
    if (sc > 0 && ce > cs) {
      final a = s[cs].track, b = s[ce].track; final d = dist(a, b) * sc; mcv = d / math.max(0.05, s[ce].t - s[cs].t);
      vert = d > 0 ? ((a.y - b.y).abs() * sc / d) : 1;
      for (var i = cs + 1; i <= ce; i++) { final dt = s[i].t - s[i - 1].t; if (dt > 0) peakV = math.max(peakV, dist(s[i].track, s[i - 1].track) * sc / dt); }
    }
    final power = (loadKg + m.bodyFrac * bodyKg) * 9.81 * mcv * vert;
    final flags = [...flags0.where((x) => x != 'Bajada sin control')];
    if (ecc > 0 && ecc < 0.6) flags.add('Bajada sin control');
    return RepInfo(index: index, t0: s.first.t, t1: s.last.t, rom: rom, ecc: ecc, con: con, pause: pause, mcv: mcv, peakV: peakV, power: power, dtw: dtw, flags: flags, trace: trace);
  }

  EngineEvent _evaluate(List<_Sample> s, PoseFrame f) {
    final t0 = s.first.t, t1 = s.last.t, dur = t1 - t0, rom = _peak;
    String? why;
    final okFrac = s.where((x) => x.ok).length / s.length;
    final stab = s.map((x) => x.stable).whereType<double>().toList();
    final stabRange = stab.isEmpty ? 0.0 : stab.reduce(math.max) - stab.reduce(math.min);
    final segLen = _seg(f, m.travelSeg, side);
    final travel = s.map((x) => dist(x.track, s.first.track)).reduce(math.max);
    final hx = s.map((x) => x.hipC.x); final shift = (hx.reduce(math.max) - hx.reduce(math.min)) / math.max(1e-6, _torsoRef);
    final tl = s.map((x) => x.torso); final zoom = tl.reduce(math.max) / math.max(1e-6, tl.reduce(math.min));
    final trace = _resample(s.map((x) => x.e / math.max(1e-6, rom)).toList(), 32);
    final dtw = _template == null ? null : dtwDistance(trace, _template!);
    if (dur < 0.5) { why = 'Demasiado rápida para ser una repetición'; }
    else if (okFrac < 0.75) { why = 'Postura distinta: colócate ${postureLabel(m)}'; }
    else if (rom < m.minRom) { why = rom >= m.minRom * 0.6 ? 'Rep parcial: recorrido corto' : 'Movimiento pequeño: no cuenta'; }
    else if (_templateRom != null && rom < 0.6 * _templateRom!) { why = 'Rep parcial: ${(rom / _templateRom! * 100).round()} % de tu recorrido'; }
    else if (m.stable != null && stabRange > m.stableMax) {
      why = switch (m.stable) { 'hombro' => 'Se ha movido el brazo: mueve solo el antebrazo', 'codo' => 'Mantén el codo fijo durante el movimiento', 'cadera' => 'No balancees el tronco', 'rodilla' => 'Mantén las rodillas casi fijas', _ => 'Movimiento distinto al ejercicio' };
    }
    else if (travel < m.minTravel * segLen) { why = 'La carga apenas se ha movido'; }
    else if (shift > m.maxShift || zoom > 1.3) { why = 'Te has desplazado: quédate en el sitio'; }
    else if (_pose0 != null && !_sameAsStart(s.first.dirs, _pose0!)) { why = 'No empezaste en la posición inicial'; }
    else if (_pose0 != null && !_sameAsStart(_fixed(s.last.dirs), _fixed(_pose0!), 35)) { why = 'Has cambiado de posición durante la repetición'; }
    else if (!_shapeOk(s)) { why = 'Eso no parece ${m.signalLabel == 'Codo' ? 'este ejercicio' : 'este ejercicio'}: revisa la posición'; }
    else if (dtw != null && dtw > 0.3 && rom < 0.75 * (_templateRom ?? rom)) { why = 'Movimiento distinto a tus primeras repeticiones'; }
    if (why == null && gate != null) why = gate!();
    if (why != null) { _reject(why); return EngineEvent('rejected', reason: why); }

    final flags = <String>[];
    if (dtw != null && dtw > 0.2) flags.add('Forma distinta');
    if (_templateRom != null && rom < 0.8 * _templateRom!) flags.add('Recorrido algo corto');
    final rep = _measure(s, rom, reps.length + 1, dtw, flags, trace);
    _repSamples = s; _tail = []; _tailIdx = reps.length;
    reps.add(rep);
    if (reps.length == 2) { _template = [for (var i = 0; i < 32; i++) (reps[0].trace[i] + reps[1].trace[i]) / 2]; _templateRom = (reps[0].rom + reps[1].rom) / 2; }
    message = '${reps.length} ${reps.length == 1 ? 'rep' : 'reps'}';
    return EngineEvent('rep', rep: rep);
  }

  /// Comprobaciones de forma propias de cada patrón (para no confundir el ejercicio con otro gesto).
  bool _shapeOk(List<_Sample> s) {
    final f = frame!; final sd = side;
    final arm = dist(f.p(sh(sd)), f.p(el(sd))) + dist(f.p(el(sd)), f.p(wr(sd)));
    final st = s.map((x) => x.stable).whereType<double>().toList(); final stMean = st.isEmpty ? null : st.reduce((a, b) => a + b) / st.length;
    switch (m.key) {
      case 'curl': return stMean == null || stMean <= 75; // brazo junto al cuerpo (o apoyado delante como en el predicador)
      case 'ext_oh': return stMean == null || stMean >= 110; // brazo por encima de la cabeza
      case 'ext_lying': return stMean == null || (stMean >= 45 && stMean <= 135);
      case 'raise_lat': case 'raise_rear': case 'fly': case 'fly_stand': case 'raise_front': return stMean == null || stMean >= 120; // codo casi estirado
      case 'pushdown': return stMean == null || stMean <= 50; // brazo pegado al cuerpo
      case 'press_seat': case 'press_stand':
        // Empujar al frente: la mano viaja sobre todo en horizontal y cerca de la altura del hombro.
        final top = s.reduce((a, b) => (b.e > a.e) ? b : a); final start = s.first;
        final dx = (top.track.x - start.track.x).abs(), dy = (top.track.y - start.track.y).abs();
        final shY = f.p(sh(sd)).y; final nearShoulder = s.every((x) => (x.track.y - shY).abs() < 0.55 * arm);
        return dx >= 0.6 * math.sqrt(dx * dx + dy * dy) && nearShoulder;
      case 'pulldown': case 'pullup': return s.map((x) => x.track.y).reduce(math.min) < mid(f.p(L.shL), f.p(L.shR)).y + (m.key == 'pullup' ? 0.3 : 0.0) * arm || m.key == 'pullup'; // manos por encima de los hombros
      case 'dip': return s.first.track.y < mid(f.p(L.hipL), f.p(L.hipR)).y; // cuerpo erguido sobre las manos
      case 'press_v':
        // Arriba, la mano por encima del hombro; el recorrido de la mano, sobre todo vertical.
        final top = s.reduce((a, b) => (b.e > a.e) ? b : a); final start = s.first;
        final dy = (top.track.y - start.track.y).abs(), dx = (top.track.x - start.track.x).abs();
        final shY = mid(f.p(L.shL), f.p(L.shR)).y;
        return dy >= 0.6 * math.sqrt(dx * dx + dy * dy) && math.min(top.track.y, start.track.y) < shY - 0.35 * arm;
      default: return true;
    }
  }

  void reset() { _returning = false; _tail = null; _pre.clear(); reps.clear(); rejected.clear(); _template = null; _templateRom = null; _rep = null; state = EngineState.searching; phase = Phase.rest; _smooth.reset(); _scales.clear(); _vt.clear(); _vs.clear(); }
}

List<double> _resample(List<double> y, int n) {
  if (y.isEmpty) return List.filled(n, 0);
  if (y.length == 1) return List.filled(n, y.first);
  return [for (var i = 0; i < n; i++) () { final x = i * (y.length - 1) / (n - 1); final a = x.floor(), b = math.min(a + 1, y.length - 1); final f = x - a; return y[a] * (1 - f) + y[b] * f; }()];
}

/// Distancia DTW media entre dos trayectorias normalizadas (banda de Sakoe-Chiba del 20 %).
double dtwDistance(List<double> a, List<double> b) {
  final n = a.length, m = b.length, w = math.max((0.2 * math.max(n, m)).round(), (n - m).abs());
  final inf = double.infinity; var prev = List.filled(m + 1, inf), cur = List.filled(m + 1, inf); prev[0] = 0;
  final steps = List.generate(n + 1, (_) => List.filled(m + 1, 0));
  for (var i = 1; i <= n; i++) {
    cur = List.filled(m + 1, inf);
    for (var j = math.max(1, i - w); j <= math.min(m, i + w); j++) {
      final c = (a[i - 1] - b[j - 1]).abs();
      final best = math.min(prev[j], math.min(cur[j - 1], prev[j - 1]));
      cur[j] = c + best;
      steps[i][j] = 1 + (best == prev[j - 1] ? steps[i - 1][j - 1] : best == prev[j] ? steps[i - 1][j] : steps[i][j - 1]);
    }
    prev = cur;
  }
  return prev[m] / math.max(1, steps[n][m]);
}
