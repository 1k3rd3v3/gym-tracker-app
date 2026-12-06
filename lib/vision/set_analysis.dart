// Análisis de la serie medida con la cámara: pérdida de velocidad (VL), repeticiones en reserva estimadas,
// RPE automático y notas de técnica.
// · La VL dentro de la serie refleja la fatiga y la cercanía al fallo (González-Badillo y Sánchez-Medina 2010).
// · Con vídeo de móvil la velocidad absoluta es aproximada; por eso se usan sobre todo cambios relativos.
import 'dart:math' as math;
import 'rep_engine.dart';

double? _med(List<double> a) { if (a.isEmpty) return null; final s = [...a]..sort(); final n = s.length; return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2; }
(double, double) theilSen(List<double> y) {
  final sl = <double>[]; for (var i = 0; i < y.length; i++) { for (var j = i + 1; j < y.length; j++) { sl.add((y[j] - y[i]) / (j - i)); } }
  final b = _med(sl) ?? 0; final a = _med([for (var i = 0; i < y.length; i++) y[i] - b * i]) ?? 0; return (a, b);
}

class SetAnalysis {
  final int n; final double? best, last, vl, rir, rirLo, rirHi, romCv, eccMean, conMean, powerMean; final double conf;
  final List<String> notes; final List<RepInfo> reps; final Map<String, dynamic>? verification;
  const SetAnalysis({this.verification, required this.n, this.best, this.last, this.vl, this.rir, this.rirLo, this.rirHi, this.romCv, this.eccMean, this.conMean, this.powerMean, this.conf = 0, this.notes = const [], this.reps = const []});
  double? get rpe => rir == null ? null : (10 - rir!).clamp(5.0, 10.0);
  Map<String, dynamic> toJson() => {'n': n, 'vl': vl, 'rir': rir, 'rpe': rpe, 'conf': conf, 'reps': [for (final r in reps) r.toJson()], 'notas': notes, 'verificacion': ?verification};
}

SetAnalysis analyzeSet(List<RepInfo> reps, {required bool compound, int rirTarget = 1, Map<String, dynamic>? verification}) {
  final n = reps.length;
  if (n == 0) return SetAnalysis(n: 0, notes: const ['No se ha contado ninguna repetición válida.'], verification: verification);
  final v = reps.map((r) => r.mcv).where((x) => x > 0).toList();
  final notes = <String>[];
  double? best, last, vl, rir, lo, hi; var conf = 0.0;
  if (v.length >= 2) {
    best = v.take(math.min(3, v.length)).reduce(math.max); last = v.last; vl = ((best - last) / best).clamp(0.0, 1.0);
    final vFail = best * (1 - (compound ? 0.45 : 0.55)); // velocidad aproximada al fallo (pérdida típica al fallo)
    final ys = v.length >= 4 ? v.sublist(1) : v;
    if (ys.length >= 3) {
      final (a, b) = theilSen(ys); final now = a + b * (ys.length - 1);
      if (b < -1e-4) { rir = (vFail - math.min(now, last)) / b; conf = (0.35 + 0.08 * ys.length).clamp(0.35, 0.8); }
      else { rir = math.max(3, (last - vFail) / math.max(0.01, best * 0.05)); conf = 0.3; }
    } else {
      final frac = ((best - last) / math.max(0.02, best - vFail)).clamp(0.02, 1.0); rir = v.length / frac - v.length; conf = 0.3;
    }
    rir = rir.clamp(0.0, 15.0); final spread = 1 + (1 - conf) * 2; lo = math.max(0, rir - spread); hi = rir + spread;
  }
  final roms = reps.map((r) => r.rom).toList(); final romMean = roms.reduce((a, b) => a + b) / n;
  final romCv = n >= 2 ? math.sqrt(roms.fold(0.0, (a, x) => a + (x - romMean) * (x - romMean)) / n) / romMean : 0.0;
  final ecc = reps.map((r) => r.ecc).where((x) => x > 0).toList(); final con = reps.map((r) => r.con).where((x) => x > 0).toList();
  final eccMean = ecc.isEmpty ? null : ecc.reduce((a, b) => a + b) / ecc.length; final conMean = con.isEmpty ? null : con.reduce((a, b) => a + b) / con.length;
  final pw = reps.map((r) => r.power).where((x) => x > 0).toList(); final powerMean = pw.isEmpty ? null : pw.reduce((a, b) => a + b) / pw.length;
  // Notas de técnica (lo más útil primero).
  if (n >= 3 && reps.last.rom < 0.8 * reps.take(3).map((r) => r.rom).reduce((a, b) => a + b) / 3) notes.add('Las últimas repeticiones se acortaron: es el final técnico de la serie.');
  if (romCv > 0.12) notes.add('Recorrido irregular entre repeticiones (±${(romCv * 100).round()} %). Busca el mismo punto abajo y arriba.');
  if (eccMean != null && eccMean < 0.8) notes.add('Bajas muy rápido (${eccMean.toStringAsFixed(1).replaceAll('.', ',')} s). Controla 1–3 s: más seguro y la misma hipertrofia o más.');
  if (reps.where((r) => r.flags.contains('Forma distinta')).length >= 2) notes.add('Varias repeticiones con una forma distinta a las primeras: revisa la técnica o baja algo la carga.');
  if (vl != null && vl < 0.1 && n >= 6) notes.add('Velocidad casi constante: probablemente te quedaban bastantes repeticiones. Sube carga o acércate más al fallo.');
  if (vl != null && vl >= 0.4) notes.add('Gran caída de velocidad (−${(vl * 100).round()} %): muy cerca del fallo. Bien para hipertrofia; vigila la técnica.');
  if (notes.isEmpty) notes.add('Repeticiones consistentes. Buena serie.');
  return SetAnalysis(n: n, best: best, last: last, vl: vl, rir: rir, rirLo: lo, rirHi: hi, romCv: romCv, eccMean: eccMean, conMean: conMean, powerMean: powerMean, conf: conf, notes: notes, reps: reps, verification: verification);
}

/// Consejo en vivo tras cada repetición: «sigue», «cerca» o «para» según la pérdida de velocidad y el recorrido.
(String, String)? liveCue(List<RepInfo> reps, {required bool compound, int rirTarget = 1}) {
  final v = reps.map((r) => r.mcv).where((x) => x > 0).toList(); if (v.length < 3) return null;
  final best = v.take(3).reduce(math.max); final vl = (best - v.last) / best;
  final stop = (compound ? 0.42 : 0.5) - 0.05 * math.max(0, rirTarget - 1);
  final romRef = reps.take(3).map((r) => r.rom).reduce((a, b) => a + b) / 3;
  if (reps.last.rom < 0.8 * romRef) return ('parar', 'Recorrido corto: para aquí');
  if (vl >= stop) return ('parar', 'Para aquí');
  if (vl >= stop - 0.1) return ('cerca', 'Una o dos más');
  return null;
}
