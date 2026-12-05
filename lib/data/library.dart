// Biblioteca de ejercicios con mancuernas y banco, con su perfil biomecánico.
// Campos: nombre, grupo principal, secundarios, compuesto, banco, nº de mancuernas, rango de reps,
// estabilidad (1-5), potencial de hipertrofia (1-5), por qué funciona, técnica y patrón de movimiento.
class Exercise {
  final String name, group, secondary, bench, reps, why, technique, pattern;
  final bool compound;
  final int dumbbells, stability, hypertrophy;
  const Exercise(this.name, this.group, this.secondary, this.compound, this.bench, this.dumbbells, this.reps, this.stability, this.hypertrophy, this.why, this.technique, this.pattern);
  List<String> get secondaryGroups => secondary.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  int get repMin => int.tryParse(reps.split('-').first) ?? 8;
  int get repMax { final p = reps.split('-'); return p.length > 1 ? (int.tryParse(p[1]) ?? repMin) : repMin; }
  bool get unilateral => dumbbells == 1;
}

const muscleGroups = ['Pecho', 'Espalda', 'Hombro', 'Bíceps', 'Tríceps', 'Cuádriceps', 'Isquios', 'Glúteo', 'Gemelo', 'Abdomen', 'Trapecio', 'Antebrazo'];
/// Ejes del gráfico radar (los grupos con más peso en la hipertrofia de un físico completo).
const radarGroups = ['Pecho', 'Espalda', 'Hombro', 'Bíceps', 'Tríceps', 'Cuádriceps', 'Isquios', 'Glúteo'];

const library = <Exercise>[
  Exercise("Press banca plano con mancuernas", "Pecho", "Tríceps, Hombro", true, "Plano", 2, "5-10", 4, 5, "Más recorrido que la barra y gran estiramiento del pectoral. Base del objetivo 100 kg.", "Escápulas atrás y abajo, codos a ~45°, baja hasta estirar el pecho.", "press_h"),
  Exercise("Press inclinado con mancuernas 30°", "Pecho", "Hombro, Tríceps", true, "Inclinado 30°", 2, "6-12", 4, 5, "A 30° se carga el pectoral superior sin que el hombro se lleve el trabajo.", "Banco a 30°, no a 45°. Baja en 2-3 s.", "press_i"),
  Exercise("Press banca con pausa (1 s)", "Pecho", "Tríceps, Hombro", true, "Plano", 2, "4-8", 4, 4, "Fuerza en el punto más débil. Transfiere directo al objetivo de 100 kg.", "Pausa real de 1 s con el pecho estirado, sin rebote.", "press_h"),
  Exercise("Press plano agarre neutro", "Pecho", "Tríceps, Hombro", true, "Plano", 2, "8-12", 5, 4, "Más amable con el hombro y más tríceps.", "Palmas enfrentadas, codos a ~30° del torso.", "press_h"),
  Exercise("Aperturas planas con mancuernas", "Pecho", "Hombro", false, "Plano", 2, "10-15", 4, 4, "Tensión máxima con el pectoral estirado.", "Codos semiflexionados y fijos; abre hasta notar el estiramiento.", "fly"),
  Exercise("Aperturas inclinadas 30°", "Pecho", "Hombro", false, "Inclinado 30°", 2, "10-15", 4, 4, "Pectoral superior en posición estirada.", "No juntes las mancuernas arriba: mantén la tensión.", "fly"),
  Exercise("Remo a una mano apoyado en banco", "Espalda", "Bíceps, Trapecio", true, "Plano", 2, "6-12", 5, 5, "Apoyo de mano y rodilla: muy estable, cargas altas y gran recorrido.", "Tira del codo hacia la cadera; abajo estira sin girar el torso.", "row"),
  Exercise("Remo con pecho apoyado en banco inclinado", "Espalda", "Bíceps, Hombro", true, "Inclinado 30°", 2, "8-12", 5, 5, "Elimina la trampa lumbar: todo el estímulo va a la espalda.", "Pecho pegado al banco; junta escápulas al final.", "row"),
  Exercise("Remo pecho apoyado codos abiertos", "Espalda", "Hombro, Trapecio", true, "Inclinado 30°", 2, "10-15", 5, 4, "Trapecio medio, romboides y deltoide posterior.", "Codos a 60-75° del torso, pausa arriba.", "row"),
  Exercise("Pullover con mancuerna en banco", "Espalda", "Pecho, Tríceps", false, "Plano", 1, "10-15", 4, 4, "El único tirón vertical posible sin barra: dorsal muy estirado.", "Codos algo flexionados; baja detrás de la cabeza.", "pullover"),
  Exercise("Remo a una mano hacia la cadera", "Espalda", "Bíceps", true, "Plano", 2, "10-15", 5, 4, "Trayectoria en arco que prioriza el dorsal ancho.", "Codo pegado, lleva la mancuerna al bolsillo trasero.", "row"),
  Exercise("Encogimientos con mancuernas", "Trapecio", "Antebrazo", false, "Sin banco", 2, "10-15", 5, 4, "Trapecio superior con carga alta y estable.", "Sube hacia las orejas, pausa 1 s, sin rodar hombros.", "shrug"),
  Exercise("Press militar sentado con mancuernas", "Hombro", "Tríceps", true, "Respaldo 80-90°", 2, "6-12", 5, 4, "El respaldo da estabilidad y deja el trabajo al deltoide.", "Espalda apoyada; baja hasta la altura de las orejas.", "press_v"),
  Exercise("Elevaciones laterales con mancuernas", "Hombro", "Trapecio", false, "Sin banco", 2, "12-20", 4, 5, "El mejor aislamiento para el deltoide lateral.", "Ligera inclinación al frente, guía con el codo, sin balanceo.", "raise_lat"),
  Exercise("Elevación lateral tumbado de lado en banco", "Hombro", "", false, "Inclinado 45°", 2, "12-20", 5, 5, "Carga el deltoide estirado, donde la versión de pie no tiene tensión.", "De lado sobre banco a 45°; sube hasta la horizontal.", "raise_lat"),
  Exercise("Pájaros en banco inclinado", "Hombro", "Espalda", false, "Inclinado 30°", 2, "12-20", 5, 4, "Pecho apoyado: deltoide posterior aislado.", "Brazos casi rectos, abre en arco hacia fuera.", "raise_rear"),
  Exercise("Elevación en Y en banco inclinado", "Hombro", "Trapecio", false, "Inclinado 30°", 2, "12-20", 5, 3, "Deltoide lateral y posterior con el hombro protegido.", "Pulgares arriba, sube formando una Y.", "raise_rear"),
  Exercise("Press Arnold sentado", "Hombro", "Tríceps", true, "Respaldo 80-90°", 2, "8-12", 4, 3, "Más recorrido para el deltoide anterior.", "Gira de palmas hacia ti a palmas al frente.", "press_v"),
  Exercise("Curl inclinado con mancuernas", "Bíceps", "Antebrazo", false, "Inclinado 45°", 2, "8-15", 5, 5, "Bíceps en posición estirada.", "Brazos colgando por detrás del torso; no adelantes los codos.", "curl"),
  Exercise("Curl martillo", "Bíceps", "Antebrazo", false, "Sin banco", 2, "8-15", 5, 4, "Braquial y braquiorradial: grosor del brazo.", "Agarre neutro, codos fijos.", "curl"),
  Exercise("Curl predicador sobre el respaldo", "Bíceps", "Antebrazo", false, "Inclinado 45°", 2, "8-15", 5, 5, "Muy estable; máxima carga con el codo extendido.", "Axila sobre el respaldo; baja hasta casi extender.", "curl"),
  Exercise("Curl araña en banco inclinado", "Bíceps", "Antebrazo", false, "Inclinado 45°", 2, "10-15", 5, 4, "Sin balanceo posible.", "Pecho apoyado, brazos verticales.", "curl"),
  Exercise("Curl concentrado", "Bíceps", "", false, "Plano", 2, "10-15", 5, 3, "Codo bloqueado contra el muslo.", "Sube sin mover el codo, baja en 3 s.", "curl"),
  Exercise("Extensión de tríceps sobre la cabeza", "Tríceps", "", false, "Respaldo 80-90°", 1, "10-15", 4, 5, "Cabeza larga estirada: más hipertrofia que con el brazo pegado (Maeo 2023).", "Sentado con respaldo; baja la mancuerna detrás de la nuca.", "ext_oh"),
  Exercise("Press francés con mancuernas", "Tríceps", "", false, "Plano", 2, "8-15", 4, 4, "Tríceps completo con carga alta.", "Codos al techo; baja junto a las sienes.", "ext_lying"),
  Exercise("Extensión de tríceps en banco inclinado", "Tríceps", "", false, "Inclinado 30°", 2, "10-15", 4, 5, "Carga y estiramiento de la cabeza larga.", "Baja las mancuernas por detrás de la cabeza.", "ext_lying"),
  Exercise("Press cerrado con mancuernas", "Tríceps", "Pecho", true, "Plano", 2, "8-12", 5, 4, "Compuesto de tríceps; ayuda al bloqueo del press.", "Mancuernas juntas, apretándose todo el recorrido.", "press_h"),
  Exercise("Sentadilla búlgara con mancuernas", "Cuádriceps", "Glúteo", true, "Plano", 2, "6-12", 3, 5, "Gran estímulo de cuádriceps y glúteo sin barra.", "Torso vertical = más cuádriceps; inclinado = más glúteo.", "lunge"),
  Exercise("Sentadilla goblet con talones elevados", "Cuádriceps", "Glúteo", true, "Sin banco", 1, "8-15", 5, 4, "Rodillas adelantadas = cuádriceps a fondo; muy estable.", "Mancuerna al pecho, talones sobre un disco.", "squat"),
  Exercise("Sentadilla goblet", "Cuádriceps", "Glúteo", true, "Sin banco", 1, "8-15", 5, 4, "Patrón de sentadilla estable y fácil de progresar.", "Codos entre las rodillas abajo, pecho alto.", "squat"),
  Exercise("Zancada inversa con mancuernas", "Cuádriceps", "Glúteo", true, "Sin banco", 2, "8-12", 4, 4, "Más estable y amable con la rodilla que hacia delante.", "Paso atrás largo; rodilla trasera casi al suelo.", "lunge"),
  Exercise("Subida al banco con mancuernas", "Cuádriceps", "Glúteo", true, "Plano", 2, "8-12", 3, 4, "Cuádriceps y glúteo unilateral.", "Empuja solo con la pierna de arriba; baja lento.", "lunge"),
  Exercise("Sentadilla split estática", "Cuádriceps", "Glúteo", true, "Sin banco", 2, "8-12", 4, 4, "Versión más estable de la búlgara.", "Ambos pies en el suelo; baja vertical.", "lunge"),
  Exercise("Peso muerto rumano con mancuernas", "Isquios", "Glúteo, Espalda", true, "Sin banco", 2, "6-12", 5, 5, "Isquios estirados con carga alta.", "Cadera atrás, espalda neutra, baja hasta notar tensión.", "hinge"),
  Exercise("Peso muerto rumano B-stance", "Isquios", "Glúteo", true, "Sin banco", 2, "8-12", 4, 4, "Casi unilateral pero estable.", "80 % del peso en la pierna delantera.", "hinge"),
  Exercise("Curl femoral tumbado con mancuerna", "Isquios", "Gemelo", false, "Plano", 1, "10-15", 3, 4, "La única flexión de rodilla posible con mancuernas.", "Mancuerna entre los pies; baja en 3 s.", "leg_curl"),
  Exercise("Hip thrust con mancuerna en banco", "Glúteo", "Isquios", true, "Plano", 1, "8-15", 4, 4, "Máxima tensión de glúteo en la contracción.", "Barbilla al pecho; pausa 1 s arriba.", "hip_thrust"),
  Exercise("Hip thrust a una pierna en banco", "Glúteo", "Isquios", true, "Plano", 2, "10-15", 4, 4, "Mucho estímulo con poca carga.", "Pelvis nivelada; sube con el talón.", "hip_thrust"),
  Exercise("Sentadilla sumo con mancuerna", "Glúteo", "Cuádriceps", true, "Sin banco", 1, "8-15", 5, 3, "Glúteo y aductores con mucha estabilidad.", "Pies anchos, puntas fuera.", "squat"),
  Exercise("Elevación de talones de pie a una pierna", "Gemelo", "", false, "Sin banco", 2, "10-15", 4, 4, "Rango completo sobre un escalón.", "Baja al máximo y pausa 2 s abajo.", "calf"),
  Exercise("Elevación de talones sentado", "Gemelo", "", false, "Plano", 2, "12-20", 5, 3, "Rodilla flexionada = sóleo.", "Mancuernas sobre las rodillas, puntas sobre un disco.", "calf"),
  Exercise("Crunch con mancuerna", "Abdomen", "", false, "Sin banco", 1, "10-15", 5, 4, "El abdomen crece con carga y progresión, como cualquier músculo.", "Enrolla la columna; no tires del cuello.", "crunch"),
  Exercise("Elevación de piernas en banco con mancuerna", "Abdomen", "", false, "Plano", 1, "10-15", 4, 3, "Abdomen inferior y flexores de cadera.", "Agárrate al banco; despega la pelvis arriba.", "leg_raise"),
  Exercise("Curl de muñeca sobre banco", "Antebrazo", "", false, "Plano", 2, "12-20", 5, 3, "Flexores del antebrazo: mejor agarre.", "Antebrazos apoyados, recorrido completo.", "wrist"),
  Exercise("Extensión de muñeca sobre banco", "Antebrazo", "", false, "Plano", 2, "12-20", 5, 3, "Extensores: equilibrio y codos sanos.", "Palmas abajo, carga ligera.", "wrist"),
];

final Map<String, Exercise> _byName = {for (final e in library) e.name: e};
Exercise? exerciseByName(String name) => _byName[name];

/// Patrón de movimiento: orientación del cuerpo, vista recomendada de la cámara, punto que se mide,
/// articulación principal, velocidad media al fallo de referencia (m/s) y sesgo de longitud muscular.
class Pattern {
  final String label, orient, view, track, sesgo;
  final String? romJoint;
  final double? mvt;
  const Pattern(this.label, this.orient, this.view, this.track, this.romJoint, this.mvt, this.sesgo);
  bool get lying => const {'supino', 'prono', 'inclinado', 'lateral'}.contains(orient);
}

const patterns = <String, Pattern>{
  "press_h": Pattern("Press horizontal", "supino", "lateral", "muneca", "codo", 0.17, "largo"),
  "press_i": Pattern("Press inclinado", "inclinado", "lateral", "muneca", "codo", 0.17, "largo"),
  "press_v": Pattern("Press vertical", "sentado", "lateral", "muneca", "codo", 0.19, "largo"),
  "fly": Pattern("Aperturas", "supino", "lateral", "muneca", "hombro", null, "largo"),
  "row": Pattern("Remo", "bisagra", "lateral", "muneca", "codo", 0.4, "medio"),
  "pullover": Pattern("Pullover", "supino", "lateral", "muneca", "hombro", null, "largo"),
  "shrug": Pattern("Encogimiento", "de pie", "frontal", "hombro", null, null, "corto"),
  "raise_lat": Pattern("Elevación lateral", "de pie", "frontal", "muneca", "hombro", null, "corto"),
  "raise_rear": Pattern("Elevación posterior", "prono", "lateral", "muneca", "hombro", null, "corto"),
  "curl": Pattern("Curl de bíceps", "de pie", "lateral", "muneca", "codo", 0.25, "medio"),
  "ext_oh": Pattern("Extensión sobre la cabeza", "sentado", "lateral", "muneca", "codo", null, "largo"),
  "ext_lying": Pattern("Extensión tumbado", "supino", "lateral", "muneca", "codo", null, "medio"),
  "squat": Pattern("Sentadilla", "de pie", "lateral", "cadera", "rodilla", 0.3, "largo"),
  "lunge": Pattern("Zancada / split", "de pie", "lateral", "cadera", "rodilla", 0.3, "largo"),
  "hinge": Pattern("Bisagra de cadera", "bisagra", "lateral", "muneca", "cadera", 0.3, "largo"),
  "hip_thrust": Pattern("Empuje de cadera", "supino", "lateral", "cadera", "cadera", null, "corto"),
  "leg_curl": Pattern("Curl femoral", "prono", "lateral", "tobillo", "rodilla", null, "medio"),
  "calf": Pattern("Gemelo", "de pie", "lateral", "cadera", "tobillo", null, "largo"),
  "crunch": Pattern("Flexión de tronco", "supino", "lateral", "hombro", "cadera", null, "medio"),
  "leg_raise": Pattern("Elevación de piernas", "supino", "lateral", "tobillo", "cadera", null, "largo"),
  "wrist": Pattern("Muñeca", "sentado", "lateral", "muneca", null, null, "medio"),
};
Pattern patternOf(String exercise) => patterns[exerciseByName(exercise)?.pattern ?? 'press_h'] ?? patterns['press_h']!;
