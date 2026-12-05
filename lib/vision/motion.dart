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
};

String postureLabel(Motion m) => switch (m.posture) {
  Posture.lyingFlat => 'tumbado en el banco', Posture.inclined => 'en el banco inclinado', Posture.upright => 'con el tronco erguido',
  Posture.standing => 'de pie', Posture.bentOver => 'con el tronco inclinado o apoyado', Posture.anyPose => 'en la posición inicial',
};
