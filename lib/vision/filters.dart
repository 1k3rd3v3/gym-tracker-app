// Filtros de señal para los puntos de pose.
// · One Euro (Casiraghi et al. 2012): quita el temblor en reposo sin añadir retraso al moverse rápido.
import 'dart:math' as math;
import 'pose.dart';

class OneEuro {
  final double minCutoff, beta, dCutoff;
  double? _x, _dx, _t;
  OneEuro({this.minCutoff = 1.2, this.beta = 0.25, this.dCutoff = 1.0});
  static double _alpha(double cutoff, double dt) { final tau = 1 / (2 * math.pi * cutoff); return 1 / (1 + tau / dt); }
  double filter(double x, double t) {
    if (_x == null || _t == null || t <= _t!) { _x = x; _dx = 0; _t = t; return x; }
    final dt = t - _t!; _t = t;
    final dx = (x - _x!) / dt; final ad = _alpha(dCutoff, dt); _dx = _dx! + ad * (dx - _dx!);
    final a = _alpha(minCutoff + beta * _dx!.abs(), dt); _x = _x! + a * (x - _x!);
    return _x!;
  }
  void reset() { _x = _dx = _t = null; }
}

/// Filtra los 33 puntos (x, y) con One Euro. La visibilidad se suaviza con una media exponencial.
class PoseSmoother {
  final _fx = List.generate(33, (_) => OneEuro()), _fy = List.generate(33, (_) => OneEuro());
  final _v = List<double>.filled(33, 0);
  PoseFrame apply(PoseFrame f) {
    final out = <Lm>[];
    for (var i = 0; i < 33; i++) {
      final p = f.lm[i]; _v[i] = 0.6 * _v[i] + 0.4 * p.v;
      out.add(Lm(_fx[i].filter(p.x, f.t), _fy[i].filter(p.y, f.t), p.z, _v[i]));
    }
    return PoseFrame(f.t, out, f.aspect);
  }
  void reset() { for (final f in [..._fx, ..._fy]) { f.reset(); } _v.fillRange(0, 33, 0); }
}

/// Derivada robusta (regresión lineal en una ventana corta) para velocidades.
double slope(List<double> t, List<double> y) {
  final n = t.length; if (n < 2) return 0;
  final mt = t.reduce((a, b) => a + b) / n, my = y.reduce((a, b) => a + b) / n;
  var num = 0.0, den = 0.0;
  for (var i = 0; i < n; i++) { num += (t[i] - mt) * (y[i] - my); den += (t[i] - mt) * (t[i] - mt); }
  return den > 0 ? num / den : 0;
}
