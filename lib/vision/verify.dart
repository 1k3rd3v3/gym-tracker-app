// Verificación de contexto (visión v3): antes de contar, la app comprueba con pruebas independientes que estás
// en el sitio y con el equipo correctos y haciendo el movimiento pedido.
//  1. Postura      — orientación del tronco, apoyo y vista (rep_engine).
//  2. Movimiento   — articulación principal, recorrido, articulaciones fijas, forma DTW (rep_engine).
//  3. Equipo       — clasificador de imagen en las manos (mancuerna/barra, solo web), agarre rígido de barra
//                    (las dos muñecas a distancia constante) y trayectoria guiada (máquinas y poleas repiten el
//                    mismo camino casi exacto rep a rep; el peso libre varía más).
//  4. Lugar        — huella del fondo de la imagen (32×24 en grises, solo los bordes, donde no estás tú)
//                    comparada con la de tu puesto la primera vez que lo usaste con ese ejercicio.
// La certeza (0–100 %) combina las cuatro. Ningún sistema de visión es infalible: con todas en verde la
// confianza es máxima; si una prueba contradice claramente el ejercicio, se pausa el conteo y se explica.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import '../data/library.dart';
import 'pose.dart';
import 'rep_engine.dart';

enum Check { ok, unknown, fail }

/// Huella del lugar: luminancia normalizada de los bordes de una miniatura 32×24.
class SceneFingerprint {
  static const w = 32, h = 24;
  final Float32List v; // valores normalizados (media 0, norma 1) de las celdas de borde
  const SceneFingerprint(this.v);
  static bool _border(int x, int y) => y < 6 || x < 7 || x >= w - 7;
  /// `gray`: 32×24 valores 0–255 (fila a fila).
  static SceneFingerprint? fromGray(List<num> gray) {
    if (gray.length != w * h) return null;
    final vals = <double>[]; for (var y = 0; y < h; y++) { for (var x = 0; x < w; x++) { if (_border(x, y)) vals.add(gray[y * w + x].toDouble()); } }
    final mean = vals.reduce((a, b) => a + b) / vals.length; var norm = 0.0;
    for (var i = 0; i < vals.length; i++) { vals[i] -= mean; norm += vals[i] * vals[i]; }
    norm = math.sqrt(norm); if (norm < 1e-6) return null; // imagen plana (tapada u oscura): no sirve
    return SceneFingerprint(Float32List.fromList([for (final x in vals) x / norm]));
  }
  /// Correlación normalizada (−1…1): 1 = mismo encuadre y lugar.
  double similarity(SceneFingerprint o) { if (o.v.length != v.length) return 0; var s = 0.0; for (var i = 0; i < v.length; i++) { s += v[i] * o.v[i]; } return s; }
  SceneFingerprint blend(SceneFingerprint o, double a) { final out = Float32List(v.length); var n = 0.0; for (var i = 0; i < v.length; i++) { out[i] = v[i] * (1 - a) + o.v[i] * a; n += out[i] * out[i]; } n = math.sqrt(n); for (var i = 0; i < out.length; i++) { out[i] /= n; } return SceneFingerprint(out); }
  String encode() => base64Encode(v.buffer.asUint8List());
  static SceneFingerprint? decode(String? s) { if (s == null) return null; try { return SceneFingerprint(Float32List.view(Uint8List.fromList(base64Decode(s)).buffer)); } catch (_) { return null; } }
}

/// Lo que la cámara ve además de la pose (cuando la plataforma lo da).
class SceneSample { final List<(String, double)> hands; final List<num>? gray; const SceneSample({this.hands = const [], this.gray}); }

class Verifier {
  final Exercise ex; final SceneFingerprint? stored;
  Verifier(this.ex, {this.stored});

  // Estado de cada prueba.
  Check posture = Check.unknown, movement = Check.unknown, equipment = Check.unknown, place = Check.unknown;
  String equipmentNote = '', placeNote = '';
  final _handVotes = <String, double>{}; int _handN = 0;
  final _wristDist = <double>[], _wristDy = <double>[];
  SceneFingerprint? current; double placeSim = 0; int _placeN = 0;

  String get kind => switch (ex.equipment) { 'Mancuernas' || 'Kettlebell' => 'libre', 'Barra' || 'Barra EZ' || 'Barra hexagonal' || 'Multipower' => 'barra', 'Máquina' => 'maquina', 'Polea' => 'polea', _ => 'cuerpo' };

  /// Certeza 0–100 combinando las cuatro pruebas (las desconocidas cuentan a medias).
  int get certainty {
    double sc(Check c, double unk) => c == Check.ok ? 1 : c == Check.unknown ? unk : 0.1;
    final v = 0.32 * sc(posture, 0.4) + 0.32 * sc(movement, 0.5) + 0.18 * sc(equipment, 0.6) + 0.18 * sc(place, 0.6);
    return (v * 100).round().clamp(0, 100);
  }
  /// Si alguna prueba contradice claramente el ejercicio, no se cuenta y se explica por qué.
  String? get blockReason {
    if (equipment == Check.fail) return equipmentNote;
    if (place == Check.fail) return placeNote;
    return null;
  }

  /// Muestras de escena (clasificador en las manos y miniatura del fondo).
  void addScene(SceneSample s) {
    if (s.hands.isNotEmpty) {
      _handN++;
      for (final (name, score) in s.hands) { if (name == 'dumbbell' || name == 'barbell') _handVotes[name] = (_handVotes[name] ?? 0) * 0.8 + score; }
      _updateEquipment();
    }
    if (s.gray != null) {
      final fp = SceneFingerprint.fromGray(s.gray!); if (fp == null) return;
      current = current == null ? fp : current!.blend(fp, 0.3); _placeN++;
      if (stored == null) { place = Check.unknown; placeNote = 'Primera vez aquí: guardaré este puesto para reconocerlo.'; }
      else {
        placeSim = current!.similarity(stored!);
        if (_placeN >= 3) {
          place = placeSim >= 0.72 ? Check.ok : placeSim < 0.35 ? Check.fail : Check.unknown;
          placeNote = place == Check.ok ? 'Mismo puesto que la última vez' : place == Check.fail ? 'No parece el puesto de este ejercicio: ¿estás en otra máquina o moviste el móvil?' : 'Lugar parecido; acerca el móvil a la posición habitual';
        }
      }
    }
  }

  /// Fotograma de pose: agarre (barra) y postura viva.
  void addPose(PoseFrame f, RepEngine e) {
    posture = e.state == EngineState.counting || e.state == EngineState.calibrating ? Check.ok : e.state == EngineState.placing ? Check.fail : Check.unknown;
    final l = f.p(L.wrL), r = f.p(L.wrR), sl = f.p(L.shL), sr = f.p(L.shR);
    if (f.lm[L.wrL].v > 0.6 && f.lm[L.wrR].v > 0.6 && e.counting) {
      final sw = math.max(1e-6, dist(sl, sr));
      _wristDist.add(dist(l, r) / sw); _wristDy.add((l.y - r.y).abs() / sw);
      if (_wristDist.length > 120) { _wristDist.removeAt(0); _wristDy.removeAt(0); }
      _updateEquipment();
    }
  }

  /// Tras cada repetición: movimiento y trayectoria (máquinas y poleas repiten el camino).
  void addRep(RepEngine e) {
    movement = e.reps.isEmpty ? Check.unknown : Check.ok;
    _updateEquipment(engine: e);
  }
  void addReject() { if (movement != Check.ok) movement = Check.unknown; }

  void _updateEquipment({RepEngine? engine}) {
    // 1) Clasificador (web): mayoría clara durante varias muestras.
    final db = _handVotes['dumbbell'] ?? 0, bb = _handVotes['barbell'] ?? 0;
    if (_handN >= 4 && (db > 0.6 || bb > 0.6)) {
      final seen = db >= bb ? 'libre' : 'barra';
      if (kind == 'libre' || kind == 'barra') {
        if (seen == kind) { equipment = Check.ok; equipmentNote = seen == 'libre' ? 'Mancuerna detectada en las manos' : 'Barra detectada en las manos'; return; }
        if ((seen == 'barra' ? bb : db) > 2.0 && (seen == 'barra' ? db : bb) < 0.3) { equipment = Check.fail; equipmentNote = seen == 'barra' ? 'Veo una barra, pero el ejercicio es con ${ex.equipment.toLowerCase()}' : 'Veo mancuernas, pero el ejercicio es con barra'; return; }
      }
    }
    // 2) Agarre rígido: con barra, las muñecas guardan la distancia y la altura.
    if (_wristDist.length >= 40 && kind == 'barra') {
      final m = _wristDist.reduce((a, b) => a + b) / _wristDist.length;
      final cv = math.sqrt(_wristDist.fold(0.0, (a, x) => a + (x - m) * (x - m)) / _wristDist.length) / math.max(1e-6, m);
      final dy = _wristDy.reduce((a, b) => a + b) / _wristDy.length;
      if (cv < 0.08 && dy < 0.2) { equipment = Check.ok; equipmentNote = 'Agarre de barra: las manos se mueven juntas'; return; }
      if (cv > 0.25) { equipment = Check.fail; equipmentNote = 'Las manos se mueven por separado: no parece una barra'; return; }
    }
    // 3) Trayectoria guiada: máquinas y poleas repiten el mismo camino.
    if (engine != null && engine.reps.length >= 3 && (kind == 'maquina' || kind == 'polea')) {
      final d = engine.reps.skip(1).map((r) => r.dtw ?? 0).toList(); final mean = d.reduce((a, b) => a + b) / d.length;
      if (mean < 0.08) { equipment = Check.ok; equipmentNote = 'Trayectoria guiada y repetible, típica de ${kind == 'maquina' ? 'máquina' : 'polea'}'; return; }
    }
    if (kind == 'cuerpo' && engine != null && engine.reps.isNotEmpty) { equipment = Check.ok; equipmentNote = 'Peso corporal'; }
    if (equipment == Check.unknown) equipmentNote = switch (kind) { 'barra' => 'Comprobando el agarre de la barra…', 'maquina' || 'polea' => 'Comprobando la trayectoria guiada…', _ => 'Comprobando el equipo…' };
  }
}
