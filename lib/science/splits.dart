// Divisiones de entrenamiento con sus pros y contras, para quién son y qué dice la evidencia, y el generador de
// rutinas adaptado a tu nivel (novato, intermedio, avanzado).
//
// Evidencia general (ver docs/INVESTIGACION.md):
// · Con el mismo volumen semanal, la frecuencia apenas cambia la hipertrofia (Schoenfeld et al. 2019): elige la
//   división que puedas cumplir. Sin igualar volumen, más frecuencia suele permitir más volumen de calidad.
// · Rendimientos decrecientes por sesión: más allá de ~8–10 series duras por músculo en un mismo día, cada serie
//   aporta menos (evidencia preliminar, Pelland et al. 2024, preprint). Repartir el volumen ayuda.
// · Periodizar no cambia la hipertrofia con volumen igualado (Moesgaard et al. 2022); el volumen, el esfuerzo
//   (cerca del fallo) y la progresión mandan.
import '../data/models.dart';
import '../data/library.dart';

class Slot { final String ex; final int sets; const Slot(this.ex, this.sets); }
class DayTemplate { final String name; final List<Slot> slots; const DayTemplate(this.name, this.slots); }

class SplitTemplate {
  final String id, name, short, freq, sessionMin, bestFor, evidence;
  final List<int> weekdays; // días por defecto (1 = lunes); vacío = días alternos (cada 48 h)
  final List<String> pros, cons;
  final List<DayTemplate> days;
  const SplitTemplate({required this.id, required this.name, required this.short, required this.freq, required this.sessionMin, required this.bestFor, required this.evidence, required this.weekdays, required this.pros, required this.cons, required this.days});
  bool get everyOtherDay => weekdays.isEmpty;
  String get daysLabel => everyOtherDay ? 'Días alternos (3–4 por semana)' : '${weekdays.length} días por semana';
}

const _bench = 'Press banca plano con mancuernas', _incl = 'Press inclinado con mancuernas 30°', _rowCh = 'Remo con pecho apoyado en banco inclinado', _row1 = 'Remo a una mano apoyado en banco';
const _gob = 'Sentadilla goblet con talones elevados', _bulg = 'Sentadilla búlgara con mancuernas', _rdl = 'Peso muerto rumano con mancuernas', _ht = 'Hip thrust con mancuerna en banco';
const _ohp = 'Press militar sentado con mancuernas', _lat = 'Elevaciones laterales con mancuernas', _latLy = 'Elevación lateral tumbado de lado en banco', _rear = 'Pájaros en banco inclinado';
const _curlI = 'Curl inclinado con mancuernas', _ham = 'Curl martillo', _prea = 'Curl predicador sobre el respaldo', _triOH = 'Extensión de tríceps sobre la cabeza', _fr = 'Press francés con mancuernas';
const _fly = 'Aperturas planas con mancuernas', _pull = 'Pullover con mancuerna en banco', _rowHip = 'Remo a una mano hacia la cadera', _legC = 'Curl femoral tumbado con mancuerna', _calf = 'Elevación de talones de pie a una pierna';
const _lunge = 'Zancada inversa con mancuernas', _shrug = 'Encogimientos con mancuernas', _crunch = 'Crunch con mancuerna', _close = 'Press cerrado con mancuernas', _flyI = 'Aperturas inclinadas 30°', _rdlB = 'Peso muerto rumano B-stance';

const splits = <SplitTemplate>[
  SplitTemplate(id: 'fb3', name: 'Full Body 3 días', short: 'Todo el cuerpo en cada sesión, 3 días fijos (L-X-V)', freq: '3× por músculo', sessionMin: '60–75 min', bestFor: 'Novatos e intermedios; también avanzados con poco tiempo',
    evidence: 'Frecuencia alta con volumen repartido: buena eficiencia por sesión y mucha práctica de cada patrón.', weekdays: [1, 3, 5],
    pros: ['Cada músculo 3 veces por semana: volumen repartido, mejor calidad por serie', 'Si fallas un día, no pierdes un grupo muscular entero', 'Mucha práctica técnica de los ejercicios básicos'],
    cons: ['Sesiones largas si buscas mucho volumen', 'Fatiga acumulada: piernas y espalda baja en cada sesión', 'Menos espacio para aislamientos'],
    days: [DayTemplate('Full Body A', [Slot(_bench, 3), Slot(_rowCh, 3), Slot(_gob, 3), Slot(_rdl, 3), Slot(_lat, 3), Slot(_curlI, 2), Slot(_triOH, 2)]),
      DayTemplate('Full Body B', [Slot(_incl, 3), Slot(_row1, 3), Slot(_bulg, 3), Slot(_ht, 3), Slot(_ohp, 2), Slot(_ham, 2), Slot(_fr, 2)])]),
  SplitTemplate(id: 'fbeod', name: 'FBEOD · Full Body en días alternos', short: 'Una sesión de cuerpo completo cada 48 h, alternando A y B', freq: '≈3,5× por músculo', sessionMin: '60–75 min', bestFor: 'Intermedios con horario flexible que recuperan bien',
    evidence: '48 h entre sesiones encaja con la recuperación de la mayor parte del daño muscular de series cerca del fallo; da algo más de frecuencia y volumen que 3 días fijos.', weekdays: [],
    pros: ['Siempre 48 h de recuperación entre sesiones', 'Un poco más de frecuencia y volumen semanal que Full Body 3 días', 'Ritmo constante sin días de «solo pierna» o «solo pecho»'],
    cons: ['El día de entreno cambia cada semana: difícil con horarios fijos', 'Sesiones largas y exigentes', 'Los fines de semana a veces toca entrenar'],
    days: [DayTemplate('FBEOD A', [Slot(_bench, 3), Slot(_rowCh, 3), Slot(_gob, 3), Slot(_rdl, 2), Slot(_latLy, 3), Slot(_curlI, 2), Slot(_triOH, 2)]),
      DayTemplate('FBEOD B', [Slot(_incl, 3), Slot(_row1, 3), Slot(_bulg, 3), Slot(_ht, 2), Slot(_rear, 2), Slot(_ham, 2), Slot(_fr, 2)])]),
  SplitTemplate(id: 'fb2', name: 'Full Body 2 días', short: 'Lo mínimo eficaz: 2 sesiones completas', freq: '2× por músculo', sessionMin: '60–70 min', bestFor: 'Semanas con muy poco tiempo o fases de mantenimiento',
    evidence: 'Con 2 sesiones se consigue un volumen semanal moderado (≈6–8 series por músculo) suficiente para progresar al principio o mantener.', weekdays: [2, 5],
    pros: ['Solo 2 días a la semana', 'Muy fácil de cumplir', 'Útil en épocas de estudio, viajes o lesiones'],
    cons: ['Volumen semanal limitado para avanzados', 'Sesiones densas', 'Progreso más lento si buscas máxima hipertrofia'],
    days: [DayTemplate('Full Body 1', [Slot(_bench, 3), Slot(_rowCh, 3), Slot(_gob, 3), Slot(_rdl, 3), Slot(_lat, 3), Slot(_curlI, 2), Slot(_triOH, 2)]),
      DayTemplate('Full Body 2', [Slot(_incl, 3), Slot(_row1, 3), Slot(_bulg, 3), Slot(_ht, 3), Slot(_ohp, 2), Slot(_ham, 2), Slot(_fr, 2)])]),
  SplitTemplate(id: 'ul4', name: 'Torso / Pierna 4 días', short: 'Torso A, Pierna A, Torso B, Pierna B', freq: '2× por músculo', sessionMin: '55–70 min', bestFor: 'Intermedios y avanzados: el equilibrio más usado',
    evidence: 'Frecuencia 2 con volumen moderado por sesión: buen equilibrio entre estímulo, recuperación y tiempo.', weekdays: [1, 2, 4, 5],
    pros: ['Frecuencia 2 por músculo con sesiones manejables', 'Equilibrado entre torso y pierna', 'Fácil de progresar y de cuadrar en la semana'],
    cons: ['4 días de gimnasio', 'Los días de torso son largos (pecho, espalda, hombro y brazos)', 'Pierna dos veces: exige recuperación'],
    days: [DayTemplate('Torso A', [Slot(_bench, 4), Slot(_row1, 3), Slot(_incl, 3), Slot(_pull, 2), Slot(_latLy, 3), Slot(_triOH, 3)]),
      DayTemplate('Pierna A', [Slot(_rdl, 4), Slot(_gob, 3), Slot(_ht, 3), Slot(_legC, 3), Slot(_calf, 3), Slot(_crunch, 2)]),
      DayTemplate('Torso B', [Slot(_incl, 3), Slot(_rowCh, 4), Slot(_ohp, 3), Slot(_fly, 2), Slot(_rear, 3), Slot(_curlI, 3), Slot(_fr, 2)]),
      DayTemplate('Pierna B', [Slot(_bulg, 3), Slot(_rdlB, 3), Slot(_lunge, 3), Slot(_legC, 3), Slot(_calf, 3)])]),
  SplitTemplate(id: 'phul4', name: 'PHUL 4 días', short: 'Torso y pierna de fuerza + torso y pierna de hipertrofia', freq: '2× por músculo', sessionMin: '60–75 min', bestFor: 'Quien quiere fuerza y músculo (p. ej., objetivo de 100 kg en banca)',
    evidence: 'Periodizar da una pequeña ventaja de fuerza (Moesgaard 2022); combinar días pesados y de volumen la aprovecha sin perder hipertrofia.', weekdays: [1, 2, 4, 5],
    pros: ['Días pesados para la fuerza y días de volumen para el músculo', 'Muy útil si tienes un objetivo de fuerza', 'Variedad de rangos de repeticiones'],
    cons: ['Días de fuerza con cargas altas: más fatiga nerviosa', 'Con mancuernas, la carga máxima puede limitar los días pesados', 'Más complejo de autorregular'],
    days: [DayTemplate('Torso fuerza', [Slot('Press banca con pausa (1 s)', 4), Slot(_row1, 4), Slot(_ohp, 3), Slot(_close, 3)]),
      DayTemplate('Pierna fuerza', [Slot(_bulg, 4), Slot(_rdl, 4), Slot(_ht, 3), Slot(_calf, 3)]),
      DayTemplate('Torso hipertrofia', [Slot(_incl, 3), Slot(_rowCh, 3), Slot(_flyI, 3), Slot(_latLy, 3), Slot(_curlI, 3), Slot(_triOH, 3)]),
      DayTemplate('Pierna hipertrofia', [Slot(_gob, 3), Slot(_lunge, 3), Slot(_legC, 3), Slot(_rdlB, 3), Slot(_calf, 3)])]),
  SplitTemplate(id: 'ppl3', name: 'Empuje / Tirón / Pierna 3 días', short: 'Un día para cada patrón', freq: '1× por músculo', sessionMin: '55–70 min', bestFor: 'Quien prefiere sesiones enfocadas con 3 días',
    evidence: 'Con frecuencia 1, todo el volumen cae en una sesión: por encima de ~8–10 series por músculo rinde menos. Bien para volúmenes moderados.', weekdays: [1, 3, 5],
    pros: ['Sesiones enfocadas y fáciles de entender', 'Buen bombeo y conexión con cada grupo', 'Solo 3 días'],
    cons: ['Cada músculo una vez por semana', 'Mucho volumen por sesión si quieres volumen alto', 'Saltarte un día deja un grupo sin entrenar toda la semana'],
    days: [DayTemplate('Empuje', [Slot(_bench, 4), Slot(_incl, 3), Slot(_ohp, 3), Slot(_lat, 4), Slot(_triOH, 3), Slot(_fr, 2)]),
      DayTemplate('Tirón', [Slot(_rowCh, 4), Slot(_row1, 3), Slot(_pull, 3), Slot(_rear, 3), Slot(_curlI, 3), Slot(_ham, 2)]),
      DayTemplate('Pierna', [Slot(_bulg, 3), Slot(_rdl, 4), Slot(_gob, 3), Slot(_ht, 3), Slot(_legC, 3), Slot(_calf, 3)])]),
  SplitTemplate(id: 'ppl6', name: 'Empuje / Tirón / Pierna 6 días', short: 'PPL dos veces por semana', freq: '2× por músculo', sessionMin: '50–65 min', bestFor: 'Avanzados con mucho tiempo y buena recuperación',
    evidence: 'Mucho volumen semanal repartido en frecuencia 2. El volumen alto da más hipertrofia con rendimientos decrecientes (Schoenfeld 2017).', weekdays: [1, 2, 3, 4, 5, 6],
    pros: ['El mayor volumen semanal de calidad', 'Frecuencia 2 con sesiones enfocadas', 'Ideal para especializarse'],
    cons: ['6 días: exige tiempo, sueño y comida', 'Riesgo de fatiga acumulada y molestias', 'Poco margen si un día no puedes'],
    days: [DayTemplate('Empuje A', [Slot(_bench, 4), Slot(_ohp, 3), Slot(_flyI, 3), Slot(_lat, 4), Slot(_triOH, 3)]),
      DayTemplate('Tirón A', [Slot(_row1, 4), Slot(_pull, 3), Slot(_rear, 3), Slot(_curlI, 3), Slot(_shrug, 2)]),
      DayTemplate('Pierna A', [Slot(_rdl, 4), Slot(_gob, 3), Slot(_legC, 3), Slot(_calf, 3)]),
      DayTemplate('Empuje B', [Slot(_incl, 4), Slot('Press Arnold sentado', 3), Slot(_fly, 3), Slot(_latLy, 3), Slot(_fr, 3)]),
      DayTemplate('Tirón B', [Slot(_rowCh, 4), Slot(_rowHip, 3), Slot('Elevación en Y en banco inclinado', 3), Slot(_ham, 3), Slot(_prea, 2)]),
      DayTemplate('Pierna B', [Slot(_bulg, 4), Slot(_ht, 3), Slot(_rdlB, 3), Slot(_calf, 3), Slot(_crunch, 2)])]),
  SplitTemplate(id: 'ulppl5', name: 'Torso / Pierna + PPL · 5 días', short: 'Torso, Pierna, descanso, Empuje, Tirón, Pierna', freq: '≈2× por músculo', sessionMin: '55–70 min', bestFor: 'Intermedios y avanzados que quieren 5 días',
    evidence: 'Combina frecuencia 2 con sesiones enfocadas; volumen semanal alto sin llegar a 6 días.', weekdays: [1, 2, 4, 5, 6],
    pros: ['Frecuencia ≈2 con un día de descanso en medio', 'Mucho volumen con sesiones razonables', 'Variedad de estímulos'],
    cons: ['5 días de gimnasio', 'Pierna dos veces en la semana', 'Algo más difícil de cuadrar'],
    days: [DayTemplate('Torso', [Slot(_bench, 4), Slot(_row1, 4), Slot(_ohp, 3), Slot(_curlI, 2), Slot(_triOH, 2)]),
      DayTemplate('Pierna A', [Slot(_rdl, 4), Slot(_gob, 3), Slot(_legC, 3), Slot(_calf, 3)]),
      DayTemplate('Empuje', [Slot(_incl, 4), Slot(_flyI, 3), Slot(_lat, 4), Slot(_fr, 3)]),
      DayTemplate('Tirón', [Slot(_rowCh, 4), Slot(_pull, 3), Slot(_rear, 3), Slot(_ham, 3)]),
      DayTemplate('Pierna B', [Slot(_bulg, 3), Slot(_ht, 3), Slot(_rdlB, 3), Slot(_calf, 3), Slot(_crunch, 2)])]),
  SplitTemplate(id: 'arnold6', name: 'Arnold split · 6 días', short: 'Pecho y espalda / Hombro y brazos / Pierna, dos veces', freq: '2× por músculo', sessionMin: '60–75 min', bestFor: 'Avanzados que disfrutan de mucho volumen',
    evidence: 'Antagonistas en la misma sesión (pecho y espalda) permiten superseries y ahorran tiempo sin perder rendimiento.', weekdays: [1, 2, 3, 4, 5, 6],
    pros: ['Superseries de antagonistas: ahorro de tiempo', 'Frecuencia 2 y mucho volumen', 'Muy completo para pecho, espalda y brazos'],
    cons: ['6 días y sesiones exigentes', 'Hombros y brazos con mucha carga articular acumulada', 'No apto para recuperar mal o dormir poco'],
    days: [DayTemplate('Pecho y espalda A', [Slot(_bench, 4), Slot(_row1, 4), Slot(_incl, 3), Slot(_pull, 3)]),
      DayTemplate('Hombro y brazos A', [Slot(_ohp, 3), Slot(_lat, 4), Slot(_curlI, 3), Slot(_triOH, 3), Slot(_ham, 2)]),
      DayTemplate('Pierna A', [Slot(_rdl, 4), Slot(_gob, 3), Slot(_legC, 3), Slot(_calf, 3)]),
      DayTemplate('Pecho y espalda B', [Slot(_incl, 4), Slot(_rowCh, 4), Slot(_flyI, 3), Slot(_rowHip, 3)]),
      DayTemplate('Hombro y brazos B', [Slot('Press Arnold sentado', 3), Slot(_latLy, 3), Slot(_rear, 3), Slot(_prea, 3), Slot(_fr, 3)]),
      DayTemplate('Pierna B', [Slot(_bulg, 4), Slot(_ht, 3), Slot(_rdlB, 3), Slot(_calf, 3)])]),
  SplitTemplate(id: 'bro5', name: 'Weider / «Bro split» · 5 días', short: 'Un grupo muscular por día', freq: '1× por músculo', sessionMin: '50–65 min', bestFor: 'Quien prefiere sesiones muy enfocadas y lo disfruta',
    evidence: 'Con volumen igualado funciona parecido (Schoenfeld 2019), pero concentra mucho volumen en una sesión, que rinde menos por serie.', weekdays: [1, 2, 3, 4, 5],
    pros: ['Sesiones muy enfocadas y fáciles', 'Mucho bombeo por grupo', 'Recuperación completa de cada grupo'],
    cons: ['Cada músculo solo una vez por semana', 'Volumen por sesión alto: rendimientos decrecientes', 'Un día perdido = un grupo sin entrenar'],
    days: [DayTemplate('Pecho', [Slot(_bench, 4), Slot(_incl, 4), Slot(_fly, 3), Slot(_flyI, 2)]),
      DayTemplate('Espalda', [Slot(_rowCh, 4), Slot(_row1, 4), Slot(_pull, 3), Slot(_shrug, 3)]),
      DayTemplate('Hombro', [Slot(_ohp, 4), Slot(_lat, 4), Slot(_latLy, 3), Slot(_rear, 3)]),
      DayTemplate('Pierna', [Slot(_bulg, 4), Slot(_rdl, 4), Slot(_gob, 3), Slot(_legC, 3), Slot(_calf, 3)]),
      DayTemplate('Brazos', [Slot(_curlI, 4), Slot(_triOH, 4), Slot(_ham, 3), Slot(_fr, 3), Slot(_prea, 2)])]),
];

SplitTemplate splitById(String id) => splits.firstWhere((s) => s.id == id, orElse: () => splits[3]);

/// Prescripción por nivel (lo que cambia entre un novato y un avanzado). Basado en la relación dosis-respuesta del
/// volumen, la cercanía al fallo y la recuperación; los novatos progresan con menos volumen y más margen técnico.
class LevelRx {
  final double setMult; final int rirCompound, rirIsolation, weeklyTarget, deloadEvery;
  final String why;
  const LevelRx(this.setMult, this.rirCompound, this.rirIsolation, this.weeklyTarget, this.deloadEvery, this.why);
}
const levelRx = {
  Level.novato: LevelRx(0.75, 3, 2, 10, 8, 'Menos series y 2–3 repeticiones en reserva en los compuestos: progresas igual de rápido mientras aprendes la técnica, con menos riesgo y agujetas.'),
  Level.intermedio: LevelRx(1.0, 2, 1, 14, 6, 'Volumen medio (≈14 series por músculo y semana) y 1–2 en reserva: el punto de mejor relación estímulo/fatiga.'),
  Level.avanzado: LevelRx(1.25, 1, 0, 18, 5, 'Más volumen y muy cerca del fallo (0–1 en reserva): un avanzado necesita más estímulo para seguir creciendo; descarga más frecuente.'),
};

/// Elige para un hueco del plan el mejor ejercicio disponible con tu equipo: mismo patrón y músculo, prioridad a
/// la misma zona (p. ej., pectoral superior) y a la puntuación basada en la evidencia; evita repetir en el bloque.
Exercise? pickExercise(Exercise base, Profile p, Set<String> used) {
  final gear = p.gear;
  double rank(Exercise e) => e.score + (e.target == base.target ? 0.5 : 0) + (e.compound == base.compound ? 0.3 : -1) + (used.contains(e.name) ? -0.8 : 0);
  final pool = library.where((e) => e.pattern == base.pattern && e.group == base.group && !e.timed && gear.contains(e.equipment)).toList()..sort((a, b) => rank(b).compareTo(rank(a)));
  if (pool.isNotEmpty) return pool.first;
  final alt = library.where((e) => e.group == base.group && e.compound == base.compound && !e.timed && gear.contains(e.equipment)).toList()..sort((a, b) => rank(b).compareTo(rank(a)));
  return alt.isEmpty ? null : alt.first;
}

/// Genera las rutinas de una división ajustadas a tu nivel (series, RIR, descansos y rangos de repeticiones)
/// y a tu equipo (elige el mejor ejercicio disponible para cada hueco).
List<Routine> generateRoutines(SplitTemplate t, Profile p) {
  final rx = levelRx[p.level]!; final out = <Routine>[]; final used = <String>{};
  for (var i = 0; i < t.days.length; i++) {
    final d = t.days[i]; final r = Routine(name: d.name, position: i); final inDay = <String>{};
    for (var j = 0; j < d.slots.length; j++) {
      final s = d.slots[j]; final base = exerciseByName(s.ex); if (base == null) continue;
      final ex = pickExercise(base, p, {...used, ...inDay}); if (ex == null || inDay.contains(ex.name)) continue;
      used.add(ex.name); inDay.add(ex.name);
      final sets = (s.sets * rx.setMult).round().clamp(2, 5);
      // Novatos: rango alto en los compuestos (más técnica y menos carga); avanzados: el rango completo del ejercicio.
      final lo = p.level == Level.novato && ex.compound ? (ex.repMin + 2).clamp(6, 12) : ex.repMin;
      final hi = p.level == Level.novato && ex.compound ? (ex.repMax + 2).clamp(lo + 2, 15) : ex.repMax;
      r.exercises.add(RoutineExercise(routineId: r.id, exercise: ex.name, position: j, sets: sets, repMin: lo, repMax: hi, rir: ex.compound ? rx.rirCompound : rx.rirIsolation, restS: ex.compound ? (p.level == Level.novato ? 120 : 150) : 90));
    }
    out.add(r);
  }
  return out;
}
