// Qué mide la cámara en cada patrón de movimiento y qué tiene que cumplirse para que algo cuente como repetición.
//
// El fallo de la versión anterior: contaba cualquier subida y bajada del punto seguido, así que mover los brazos
// sin hacer el ejercicio sumaba repeticiones. Ahora una repetición exige TODO esto a la vez:
//  1. Postura compatible con el ejercicio (tumbado, sentado, de pie, inclinado…).
//  2. Haber empezado quieto en la posición inicial (calibración de ~0,6 s).
//  3. Que la articulación principal recorra al menos la mitad de su recorrido típico y vuelva al inicio.
//  4. Que las articulaciones que deben quedarse quietas lo estén (p. ej., el brazo en un curl: solo se mueve el antebrazo).
//  5. Que el punto que lleva la carga se desplace de verdad (mano, cadera, hombro…).
//  6. Que el cuerpo no se desplace por la sala (andar, acercarse a la cámara).
//  7. Duración realista (0,5–15 s) y, tras dos reps, una forma parecida a tus primeras reps (DTW).
import '../data/library.dart';

enum Posture { lyingFlat, inclined, upright, standing, bentOver, anyPose }

class Motion {
  final String key, signal, track, placement, signalLabel;
  final double expectedRom; // grados (o unidades del indicador para «mano» y «encogimiento»)
  final int conDir; // +1: la señal AUMENTA en la fase concéntrica; −1: disminuye
  final Posture posture;
  final double torsoMin, torsoMax; // inclinación del tronco respecto a la horizontal (grados)
  final String? stable; final double stableMax;
  final String travelSeg; final double minTravel; // el punto seguido debe moverse ≥ minTravel × segmento
  final bool frontal; // vista de frente: se usan los dos lados
  final double maxShift; // desplazamiento máximo de la cadera (× tronco)
  final double bodyFrac; // fracción de la masa corporal que se mueve (para la potencia)
  const Motion({required this.key, required this.signal, required this.signalLabel, required this.expectedRom, required this.conDir, required this.posture, this.torsoMin = 0, this.torsoMax = 90,
    this.stable, this.stableMax = 180, required this.track, required this.travelSeg, required this.minTravel, this.frontal = false, this.maxShift = 0.4, this.bodyFrac = 0.04, required this.placement});
  double get minRom => expectedRom * 0.5;
  double get startThr => (expectedRom * 0.22).clamp(3.0, 25.0);
}

const motions = <String, Motion>{
  'press_h': Motion(key: 'press_h', signal: 'codo', signalLabel: 'Codo', expectedRom: 70, conDir: 1, posture: Posture.lyingFlat, torsoMax: 40, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de lado, a la altura del banco, a 2–3 m. Que se vean hombro, codo y mano.'),
  'press_i': Motion(key: 'press_i', signal: 'codo', signalLabel: 'Codo', expectedRom: 70, conDir: 1, posture: Posture.inclined, torsoMin: 8, torsoMax: 68, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de lado, a la altura del banco, a 2–3 m.'),
  'press_v': Motion(key: 'press_v', signal: 'codo', signalLabel: 'Codo', expectedRom: 70, conDir: 1, posture: Posture.upright, torsoMin: 50, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de lado o de frente, a 2–3 m. Que se vean los brazos estirados arriba.'),
  'fly': Motion(key: 'fly', signal: 'mano', signalLabel: 'Altura de la mano', expectedRom: 60, conDir: 1, posture: Posture.lyingFlat, torsoMax: 45, stable: 'codo', stableMax: 40, track: 'muneca', travelSeg: 'brazo', minTravel: 0.5, placement: 'Móvil de lado, a la altura del banco.'),
  'row': Motion(key: 'row', signal: 'codo', signalLabel: 'Codo', expectedRom: 60, conDir: -1, posture: Posture.bentOver, torsoMax: 68, stable: 'cadera', stableMax: 25, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de lado, a la altura del banco. Que se vea el brazo que tira.'),
  'pullover': Motion(key: 'pullover', signal: 'hombro', signalLabel: 'Hombro', expectedRom: 70, conDir: -1, posture: Posture.lyingFlat, torsoMax: 40, stable: 'codo', stableMax: 40, track: 'muneca', travelSeg: 'brazo', minTravel: 0.6, placement: 'Móvil de lado, a la altura del banco.'),
  'shrug': Motion(key: 'shrug', signal: 'encogimiento', signalLabel: 'Hombros', expectedRom: 9, conDir: 1, posture: Posture.standing, torsoMin: 60, stable: 'codo', stableMax: 30, track: 'hombro', travelSeg: 'tronco', minTravel: 0.04, frontal: true, placement: 'Móvil de frente, a la altura del pecho, a 2 m.'),
  'raise_lat': Motion(key: 'raise_lat', signal: 'mano', signalLabel: 'Altura de la mano', expectedRom: 75, conDir: 1, posture: Posture.anyPose, stable: 'codo', stableMax: 40, track: 'muneca', travelSeg: 'brazo', minTravel: 0.5, frontal: true, placement: 'Móvil de frente, a 2–3 m. Que se vean los dos brazos enteros.'),
  'raise_rear': Motion(key: 'raise_rear', signal: 'mano', signalLabel: 'Altura de la mano', expectedRom: 60, conDir: 1, posture: Posture.bentOver, torsoMax: 70, stable: 'codo', stableMax: 40, track: 'muneca', travelSeg: 'brazo', minTravel: 0.45, frontal: true, placement: 'Móvil de frente al banco, a 2 m.'),
  'curl': Motion(key: 'curl', signal: 'codo', signalLabel: 'Codo', expectedRom: 100, conDir: -1, posture: Posture.upright, torsoMin: 30, stable: 'hombro', stableMax: 35, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.6, placement: 'Móvil de lado, a la altura de la cintura, a 2 m. Codo y mano a la vista.'),
  'ext_oh': Motion(key: 'ext_oh', signal: 'codo', signalLabel: 'Codo', expectedRom: 80, conDir: 1, posture: Posture.upright, torsoMin: 50, stable: 'hombro', stableMax: 35, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de lado, a 2 m. Que se vean el codo y la mancuerna arriba.'),
  'ext_lying': Motion(key: 'ext_lying', signal: 'codo', signalLabel: 'Codo', expectedRom: 70, conDir: 1, posture: Posture.lyingFlat, torsoMax: 45, stable: 'hombro', stableMax: 35, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de lado, a la altura del banco.'),
  'squat': Motion(key: 'squat', signal: 'rodilla', signalLabel: 'Rodilla', expectedRom: 80, conDir: 1, posture: Posture.standing, torsoMin: 25, track: 'cadera', travelSeg: 'muslo', minTravel: 0.25, bodyFrac: 0.8, placement: 'Móvil de lado, a la altura de la cadera, a 2,5–3 m. Cuerpo entero a la vista.'),
  'lunge': Motion(key: 'lunge', signal: 'rodilla', signalLabel: 'Rodilla', expectedRom: 70, conDir: 1, posture: Posture.standing, torsoMin: 25, track: 'cadera', travelSeg: 'muslo', minTravel: 0.2, maxShift: 0.6, bodyFrac: 0.8, placement: 'Móvil de lado, a la altura de la cadera, a 2,5–3 m. Cuerpo entero a la vista.'),
  'hinge': Motion(key: 'hinge', signal: 'cadera', signalLabel: 'Cadera', expectedRom: 55, conDir: 1, posture: Posture.standing, stable: 'rodilla', stableMax: 35, track: 'muneca', travelSeg: 'tronco', minTravel: 0.25, maxShift: 0.5, bodyFrac: 0.55, placement: 'Móvil de lado, a la altura de la cadera, a 2,5 m.'),
  'hip_thrust': Motion(key: 'hip_thrust', signal: 'cadera', signalLabel: 'Cadera', expectedRom: 55, conDir: 1, posture: Posture.anyPose, torsoMax: 60, track: 'cadera', travelSeg: 'muslo', minTravel: 0.15, bodyFrac: 0.45, placement: 'Móvil de lado, a la altura del banco, a 2,5 m.'),
  'leg_curl': Motion(key: 'leg_curl', signal: 'rodilla', signalLabel: 'Rodilla', expectedRom: 80, conDir: -1, posture: Posture.lyingFlat, torsoMax: 30, stable: 'cadera', stableMax: 25, track: 'tobillo', travelSeg: 'pierna', minTravel: 0.5, placement: 'Móvil de lado, a la altura del banco.'),
  'calf': Motion(key: 'calf', signal: 'tobillo', signalLabel: 'Tobillo', expectedRom: 25, conDir: 1, posture: Posture.standing, torsoMin: 60, stable: 'rodilla', stableMax: 15, track: 'cadera', travelSeg: 'pierna', minTravel: 0.06, bodyFrac: 0.95, placement: 'Móvil de lado, a la altura de los tobillos, a 1,5 m.'),
  'crunch': Motion(key: 'crunch', signal: 'cadera', signalLabel: 'Tronco', expectedRom: 25, conDir: -1, posture: Posture.anyPose, torsoMax: 55, track: 'hombro', travelSeg: 'tronco', minTravel: 0.12, bodyFrac: 0.3, placement: 'Móvil de lado, a la altura del suelo, a 2 m.'),
  'leg_raise': Motion(key: 'leg_raise', signal: 'cadera', signalLabel: 'Cadera', expectedRom: 70, conDir: -1, posture: Posture.lyingFlat, torsoMax: 35, stable: 'rodilla', stableMax: 40, track: 'tobillo', travelSeg: 'pierna', minTravel: 0.5, bodyFrac: 0.3, placement: 'Móvil de lado, a la altura del banco.'),
  // ── Máquinas, poleas, barras y peso corporal (v3) ──
  'press_seat': Motion(key: 'press_seat', signal: 'codo', signalLabel: 'Codo', expectedRom: 70, conDir: 1, posture: Posture.upright, torsoMin: 50, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de lado a la máquina, a 2 m, a la altura del pecho.'),
  'press_stand': Motion(key: 'press_stand', signal: 'codo', signalLabel: 'Codo', expectedRom: 70, conDir: 1, posture: Posture.standing, torsoMin: 45, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de lado, a 2–3 m.'),
  'row_seat': Motion(key: 'row_seat', signal: 'codo', signalLabel: 'Codo', expectedRom: 60, conDir: -1, posture: Posture.upright, torsoMin: 50, stable: 'cadera', stableMax: 25, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de lado a la máquina o polea, a 2 m.'),
  'pulldown': Motion(key: 'pulldown', signal: 'codo', signalLabel: 'Codo', expectedRom: 70, conDir: -1, posture: Posture.upright, torsoMin: 55, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de frente o de lado al jalón, a 2–3 m. Que se vea la barra arriba.'),
  'pullup': Motion(key: 'pullup', signal: 'codo', signalLabel: 'Codo', expectedRom: 80, conDir: -1, posture: Posture.anyPose, torsoMin: 55, track: 'hombro', travelSeg: 'tronco', minTravel: 0.25, maxShift: 0.5, bodyFrac: 1.0, placement: 'Móvil de frente a la barra, a 2–3 m, que se vea el cuerpo entero.'),
  'dip': Motion(key: 'dip', signal: 'codo', signalLabel: 'Codo', expectedRom: 60, conDir: 1, posture: Posture.anyPose, torsoMin: 40, track: 'hombro', travelSeg: 'tronco', minTravel: 0.18, bodyFrac: 1.0, placement: 'Móvil de lado a las paralelas, a 2–3 m.'),
  'pushup': Motion(key: 'pushup', signal: 'codo', signalLabel: 'Codo', expectedRom: 70, conDir: 1, posture: Posture.lyingFlat, torsoMax: 40, track: 'hombro', travelSeg: 'tronco', minTravel: 0.12, bodyFrac: 0.65, placement: 'Móvil de lado, a la altura del suelo, a 2 m.'),
  'pushdown': Motion(key: 'pushdown', signal: 'codo', signalLabel: 'Codo', expectedRom: 70, conDir: 1, posture: Posture.standing, torsoMin: 50, stable: 'hombro', stableMax: 30, track: 'muneca', travelSeg: 'antebrazo', minTravel: 0.5, placement: 'Móvil de lado a la polea, a 2 m.'),
  'raise_front': Motion(key: 'raise_front', signal: 'mano', signalLabel: 'Altura de la mano', expectedRom: 75, conDir: 1, posture: Posture.standing, torsoMin: 60, stable: 'codo', stableMax: 40, track: 'muneca', travelSeg: 'brazo', minTravel: 0.5, placement: 'Móvil de lado, a 2 m.'),
  'upright_row': Motion(key: 'upright_row', signal: 'mano', signalLabel: 'Altura de la mano', expectedRom: 55, conDir: 1, posture: Posture.standing, torsoMin: 60, track: 'muneca', travelSeg: 'brazo', minTravel: 0.4, placement: 'Móvil de frente, a 2 m.'),
  'fly_stand': Motion(key: 'fly_stand', signal: 'manos', signalLabel: 'Separación de las manos', expectedRom: 90, conDir: -1, posture: Posture.upright, torsoMin: 50, stable: 'codo', stableMax: 40, track: 'muneca', travelSeg: 'brazo', minTravel: 0.4, frontal: true, placement: 'Móvil de frente a la máquina o las poleas, a 2–3 m.'),
  'pullover_stand': Motion(key: 'pullover_stand', signal: 'hombro', signalLabel: 'Hombro', expectedRom: 70, conDir: -1, posture: Posture.anyPose, torsoMin: 25, stable: 'codo', stableMax: 35, track: 'muneca', travelSeg: 'brazo', minTravel: 0.5, placement: 'Móvil de lado a la polea, a 2–3 m.'),
  'leg_press': Motion(key: 'leg_press', signal: 'rodilla', signalLabel: 'Rodilla', expectedRom: 70, conDir: 1, posture: Posture.anyPose, torsoMin: 8, torsoMax: 75, track: 'tobillo', travelSeg: 'pierna', minTravel: 0.25, bodyFrac: 0.0, placement: 'Móvil de lado a la prensa, a 2–3 m, que se vean cadera, rodilla y tobillo.'),
  'leg_ext': Motion(key: 'leg_ext', signal: 'rodilla', signalLabel: 'Rodilla', expectedRom: 70, conDir: 1, posture: Posture.upright, torsoMin: 45, stable: 'cadera', stableMax: 22, track: 'tobillo', travelSeg: 'pierna', minTravel: 0.5, bodyFrac: 0.06, placement: 'Móvil de lado a la máquina, a 1,5–2 m.'),
  'leg_curl_seat': Motion(key: 'leg_curl_seat', signal: 'rodilla', signalLabel: 'Rodilla', expectedRom: 70, conDir: -1, posture: Posture.upright, torsoMin: 45, stable: 'cadera', stableMax: 22, track: 'tobillo', travelSeg: 'pierna', minTravel: 0.5, bodyFrac: 0.06, placement: 'Móvil de lado a la máquina, a 1,5–2 m.'),
  'leg_curl_stand': Motion(key: 'leg_curl_stand', signal: 'rodilla', signalLabel: 'Rodilla', expectedRom: 80, conDir: -1, posture: Posture.standing, torsoMin: 45, stable: 'cadera', stableMax: 30, track: 'tobillo', travelSeg: 'pierna', minTravel: 0.5, bodyFrac: 0.06, placement: 'Móvil de lado, a 2 m.'),
  'hip_abd': Motion(key: 'hip_abd', signal: 'rodillas', signalLabel: 'Separación de rodillas', expectedRom: 60, conDir: 1, posture: Posture.upright, torsoMin: 40, track: 'cadera', travelSeg: 'muslo', minTravel: 0.0, frontal: true, placement: 'Móvil de frente a la máquina, a 2 m.'),
  'hip_add': Motion(key: 'hip_add', signal: 'rodillas', signalLabel: 'Separación de rodillas', expectedRom: 60, conDir: -1, posture: Posture.upright, torsoMin: 40, track: 'cadera', travelSeg: 'muslo', minTravel: 0.0, frontal: true, placement: 'Móvil de frente a la máquina, a 2 m.'),
  'crunch_kneel': Motion(key: 'crunch_kneel', signal: 'cadera', signalLabel: 'Tronco', expectedRom: 35, conDir: -1, posture: Posture.anyPose, track: 'hombro', travelSeg: 'tronco', minTravel: 0.12, bodyFrac: 0.3, placement: 'Móvil de lado, a 2 m.'),
};

/// Motor de visión para un ejercicio concreto: el patrón se ajusta según el equipo y la postura (p. ej., el press
/// en máquina se hace sentado, no tumbado; el remo en polea, sentado y erguido).
Motion? motionFor(Exercise e) {
  final n = e.name.toLowerCase(); final machine = e.equipment == 'Máquina'; final cable = e.equipment == 'Polea';
  switch (e.pattern) {
    case 'press_h': case 'press_i': if (machine) return motions['press_seat']; if (cable || e.equipment == 'Banda') return motions['press_stand']; break;
    case 'row': if (machine || cable || n.contains('sentado')) return n.contains('una mano') && !machine && !n.contains('sentado') ? motions['row'] : motions['row_seat']; break;
    case 'fly': if (machine || (cable && !n.contains('banco') && !n.contains('inclinadas'))) return motions['fly_stand']; break;
    case 'pullover': if (cable || machine) return motions['pullover_stand']; break;
    case 'leg_curl': if (n.contains('sentado')) return motions['leg_curl_seat']; if (n.contains('de pie') || cable) return motions['leg_curl_stand']; if (n.contains('nórdico')) return null; break;
    case 'crunch': if (cable || n.contains('rodillas') || machine) return motions['crunch_kneel']; break;
    case 'raise_rear': if (machine) return motions['fly_stand'] == null ? null : Motion(key: 'rear_machine', signal: 'manos', signalLabel: 'Separación de las manos', expectedRom: 90, conDir: 1, posture: Posture.upright, torsoMin: 50, stable: 'codo', stableMax: 40, track: 'muneca', travelSeg: 'brazo', minTravel: 0.4, frontal: true, placement: 'Móvil de frente a la máquina, a 2–3 m.'); break;
    case 'squat': if (n.contains('prensa')) return motions['leg_press']; break;
    case 'calf': if (n.contains('sentado')) return null; break;
    case 'hinge': if (n.contains('hiperextension') || n.contains('lumbar')) return null; break;
  }
  return motions[e.pattern];
}

String postureLabel(Motion m) => switch (m.posture) {
  Posture.lyingFlat => 'tumbado en el banco', Posture.inclined => 'en el banco inclinado', Posture.upright => 'con el tronco erguido',
  Posture.standing => 'de pie', Posture.bentOver => 'con el tronco inclinado o apoyado', Posture.anyPose => 'en la posición inicial',
};
