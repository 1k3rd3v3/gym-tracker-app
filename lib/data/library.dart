// Biblioteca de ejercicios de TechLift (generada en exercise_db.dart + los ejercicios que crees tú).
// Cada ejercicio tiene equipo, músculo principal y zona, secundarios, patrón de movimiento, tipo de registro y
// siete puntuaciones basadas en la evidencia (ver tool/gen_library.py). Con ellas se calculan las estrellas
// globales y las estrellas dentro de su músculo, y el plan elige siempre los mejores ejercicios disponibles.
import 'dart:convert';
import 'exercise_db.dart';

class Exercise {
  final String name, group, secondary, bench, reps, why, technique, pattern;
  final bool compound;
  final int dumbbells, stability, hypertrophy;
  /// Equipo, zona concreta del músculo y tipo de registro: peso, corporal, lastre, asistido o tiempo.
  final String equipment, target, kind;
  final int stretch, progression, fatigue, joints, skill;
  final bool custom;
  const Exercise(this.name, this.group, this.secondary, this.compound, this.bench, this.dumbbells, this.reps, this.stability, this.hypertrophy, this.why, this.technique, this.pattern,
      {this.equipment = 'Mancuernas', this.target = '', this.kind = 'peso', this.stretch = 3, this.progression = 3, this.fatigue = 2, this.joints = 4, this.skill = 2, this.custom = false});

  List<String> get secondaryGroups => secondary.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  int get repMin => int.tryParse(reps.split('-').first.trim()) ?? 8;
  int get repMax { final p = reps.split('-'); return p.length > 1 ? (int.tryParse(p[1].replaceAll(RegExp(r'[^0-9]'), '')) ?? repMin) : repMin; }
  bool get unilateral => dumbbells == 1;
  bool get timed => kind == 'tiempo';
  bool get usesLoad => kind == 'peso' || kind == 'lastre' || kind == 'asistido';
  /// Puntuación de 1 a 5 para hipertrofia: estímulo, estiramiento, estabilidad, progresión, articulaciones,
  /// fatiga (inversa) y técnica (inversa).
  double get score => 0.30 * hypertrophy + 0.22 * stretch + 0.14 * stability + 0.12 * progression + 0.10 * joints + 0.07 * (6 - fatigue) + 0.05 * (6 - skill);
  /// Estrellas globales (1–5, medias estrellas).
  double get stars => (((score - 2.2) / 2.6 * 4 + 1).clamp(1.0, 5.0) * 2).round() / 2;
  /// Posición dentro de su músculo (1 = el mejor) y estrellas relativas a sus alternativas.
  int get rankInMuscle => _rank()[name]?.$1 ?? 1;
  int get countInMuscle => _rank()[name]?.$2 ?? 1;
  double get starsInMuscle { final n = countInMuscle; if (n <= 1) return 5; final pct = 1 - (rankInMuscle - 1) / (n - 1); return ((1 + 4 * pct) * 2).round() / 2; }

  Map<String, Object?> toJson() => {'name': name, 'group': group, 'secondary': secondary, 'compound': compound, 'bench': bench, 'dumbbells': dumbbells, 'reps': reps, 'stability': stability, 'hypertrophy': hypertrophy,
    'why': why, 'technique': technique, 'pattern': pattern, 'equipment': equipment, 'target': target, 'kind': kind, 'stretch': stretch, 'progression': progression, 'fatigue': fatigue, 'joints': joints, 'skill': skill};
  static Exercise fromJson(Map<String, dynamic> j) => Exercise(j['name'] as String, j['group'] as String, (j['secondary'] ?? '') as String, (j['compound'] ?? false) as bool, (j['bench'] ?? 'Sin banco') as String,
    (j['dumbbells'] ?? 0) as int, (j['reps'] ?? '8-12') as String, (j['stability'] ?? 3) as int, (j['hypertrophy'] ?? 3) as int, (j['why'] ?? '') as String, (j['technique'] ?? '') as String, (j['pattern'] ?? 'other') as String,
    equipment: (j['equipment'] ?? 'Otro') as String, target: (j['target'] ?? '') as String, kind: (j['kind'] ?? 'peso') as String, stretch: (j['stretch'] ?? 3) as int, progression: (j['progression'] ?? 3) as int,
    fatigue: (j['fatigue'] ?? 2) as int, joints: (j['joints'] ?? 4) as int, skill: (j['skill'] ?? 2) as int, custom: true);
}

/// Grupos musculares (para filtrar y para el volumen semanal).
const muscleGroups = ['Pecho', 'Espalda', 'Hombro', 'Bíceps', 'Tríceps', 'Antebrazo', 'Cuádriceps', 'Isquios', 'Glúteo', 'Aductores', 'Gemelo', 'Abdomen', 'Trapecio', 'Cuello'];
/// Ejes del radar muscular.
const radarGroups = ['Pecho', 'Espalda', 'Hombro', 'Bíceps', 'Tríceps', 'Cuádriceps', 'Isquios', 'Glúteo'];
/// Equipos disponibles.
const equipmentList = ['Barra', 'Mancuernas', 'Máquina', 'Polea', 'Multipower', 'Peso corporal', 'Kettlebell', 'Barra EZ', 'Barra hexagonal', 'Banda', 'Disco', 'Otro'];
const equipmentPresets = <String, List<String>>{
  'Gimnasio completo': equipmentList,
  'Mancuernas y banco': ['Mancuernas', 'Peso corporal', 'Disco'],
  'Casa': ['Mancuernas', 'Peso corporal', 'Banda', 'Kettlebell', 'Disco'],
  'Solo peso corporal': ['Peso corporal', 'Banda'],
};
/// Músculos secundarios con nombre fino → grupo para contar volumen.
const _groupAlias = {'Espalda alta': 'Espalda', 'Dorsal ancho': 'Espalda', 'Erectores': 'Espalda', 'Lumbar': 'Espalda', 'Deltoides posterior': 'Hombro', 'Core': 'Abdomen'};
String groupOf(String muscle) => _groupAlias[muscle] ?? muscle;

final List<Exercise> _custom = [];
List<Exercise> get library => [...exerciseDb, ..._custom];
Map<String, Exercise>? _byNameCache;
Map<String, (int, int)>? _rankCache;
Map<String, Exercise> get _byName => _byNameCache ??= {for (final e in library) e.name: e};
Exercise? exerciseByName(String name) => _byName[name];

/// Ejercicios creados por ti (se guardan en la base de datos).
void setCustomExercises(Iterable<Exercise> l) { _custom..clear()..addAll(l); _byNameCache = null; _rankCache = null; }
List<Exercise> get customExercises => List.unmodifiable(_custom);
String customToJson(Exercise e) => jsonEncode(e.toJson());

Map<String, (int, int)> _rank() => _rankCache ??= () {
  final out = <String, (int, int)>{}; final by = <String, List<Exercise>>{};
  for (final e in library) { if (e.group == 'Cardio') continue; (by[e.group] ??= []).add(e); }
  for (final l in by.values) { l.sort((a, b) => b.score.compareTo(a.score)); for (var i = 0; i < l.length; i++) { out[l[i].name] = (i + 1, l.length); } }
  return out;
}();

/// Los mejores ejercicios de un músculo con tu equipo (la selección predefinida basada en la evidencia).
List<Exercise> bestFor(String group, Set<String> equipment, {int n = 5, String? pattern, bool? compound}) {
  final l = library.where((e) => e.group == group && equipment.contains(e.equipment) && !e.timed && (pattern == null || e.pattern == pattern) && (compound == null || e.compound == compound)).toList()
    ..sort((a, b) => b.score.compareTo(a.score));
  return l.take(n).toList();
}

/// Nombre legible del patrón de movimiento.
const patternLabels = {
  'press_h': 'Press horizontal', 'press_i': 'Press inclinado', 'press_v': 'Press vertical', 'fly': 'Aperturas', 'dip': 'Fondos', 'pushup': 'Flexiones', 'row': 'Remo', 'pulldown': 'Jalón',
  'pullup': 'Dominadas', 'pullover': 'Pullover', 'shrug': 'Encogimientos', 'raise_lat': 'Elevación lateral', 'raise_rear': 'Elevación posterior', 'raise_front': 'Elevación frontal',
  'upright_row': 'Remo al mentón', 'curl': 'Curl', 'pushdown': 'Extensión en polea', 'ext_oh': 'Extensión sobre la cabeza', 'ext_lying': 'Extensión tumbado', 'squat': 'Sentadilla',
  'leg_press': 'Prensa', 'leg_ext': 'Extensión de rodilla', 'lunge': 'Zancada', 'hinge': 'Bisagra de cadera', 'hip_thrust': 'Empuje de cadera', 'leg_curl': 'Curl femoral',
  'hip_abd': 'Abducción', 'hip_add': 'Aducción', 'kickback': 'Patada', 'calf': 'Gemelo', 'crunch': 'Flexión de tronco', 'leg_raise': 'Elevación de piernas', 'rollout': 'Rueda',
  'plank': 'Core', 'twist': 'Rotación', 'carry': 'Acarreo', 'wrist': 'Muñeca', 'swing': 'Swing', 'power': 'Potencia', 'neck': 'Cuello', 'cardio': 'Cardio', 'other': 'Otro',
};
