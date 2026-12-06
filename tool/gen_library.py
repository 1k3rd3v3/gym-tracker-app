#!/usr/bin/env python3
"""Genera lib/data/exercise_db.dart: la biblioteca de ejercicios de TechLift.

Cada ejercicio parte de un movimiento base (músculo, patrón, por qué y técnica) y de una variante de equipo.
Las puntuaciones (1–5) resumen la evidencia sobre selección de ejercicios para hipertrofia:
  · estimulo     tensión mecánica en el músculo objetivo y nivel de reclutamiento.
  · estiramiento carga con el músculo largo (Maeo 2021/2023, Pedrosa 2022, Kassiano 2023, Wolf 2023, Warneke 2024).
  · estabilidad  cuanto más estable, más esfuerzo llega al músculo y no al equilibrio (máquinas ≈ libres en
                 hipertrofia: Haugen et al. 2023; la estabilidad mejora la relación estímulo/fatiga).
  · progresion   facilidad de subir carga en pasos pequeños y medir el progreso.
  · fatiga       coste sistémico y articular (más alto = peor).
  · articular    amabilidad con hombros, codos, rodillas y espalda.
  · tecnica      dificultad técnica (más alto = más difícil).
Ejecuta: python3 tool/gen_library.py
"""
import re, json, pathlib

ROOT = pathlib.Path(__file__).resolve().parents[1]

EQUIP_MOD = {  # ajustes por defecto de cada equipo: (estimulo, estiramiento, estabilidad, progresion, fatiga, articular, tecnica)
    'Mancuernas': (0, 0, 0, 0, 0, 1, 0),
    'Barra': (0, 0, 0, 1, 1, -1, 1),
    'Máquina': (0, 0, 1, 0, -1, 1, -1),
    'Polea': (0, 0, 0, 0, -1, 1, -1),
    'Multipower': (0, 0, 1, 1, 0, 0, -1),
    'Peso corporal': (0, 0, 0, -1, 0, 0, 0),
    'Kettlebell': (0, 0, -1, -1, 0, 0, 1),
    'Banda': (-1, -1, 0, -2, -1, 1, -1),
    'Barra EZ': (0, 0, 0, 1, 0, 0, 0),
    'Barra hexagonal': (0, 0, 0, 1, 0, 1, -1),
    'Disco': (0, 0, -1, -1, 0, 0, 0),
    'Otro': (0, 0, 0, 0, 0, 0, 0),
}

BASES = []
def B(key, primary, target, secondary, pattern, compound, reps, scores, why, tech, variants, kind='peso'):
    BASES.append(dict(key=key, primary=primary, target=target, secondary=secondary, pattern=pattern, compound=compound, reps=reps,
                      scores=scores, why=why, tech=tech, variants=variants, kind=kind))
def V(equip, name, d=(0, 0, 0, 0, 0, 0, 0), bench='Sin banco', db=0, note='', kind=None, reps=None):
    return dict(equip=equip, name=name, d=d, bench=bench, db=db, note=note, kind=kind, reps=reps)

# ───────────────────────────── PECHO ─────────────────────────────
B('press_banca', 'Pecho', 'Pectoral medio', 'Tríceps, Hombro', 'press_h', True, '5-10', (5, 4, 3, 5, 4, 3, 3),
  'El press horizontal es el básico del pectoral: mucha carga, gran estiramiento abajo y progresión medible.',
  'Escápulas atrás y abajo, pies firmes, codos a ~45–60° del torso; baja controlado hasta el pecho.', [
    V('Barra', 'Press de banca con barra', bench='Plano'),
    V('Multipower', 'Press de banca en multipower', bench='Plano'),
    V('Máquina', 'Press de pecho en máquina', d=(0, 0, 1, 0, -1, 0, 0), bench='Máquina'),
    V('Máquina', 'Press de pecho convergente (máquina)', d=(0, 1, 1, 0, -1, 1, 0), bench='Máquina', note='La trayectoria convergente sigue la aducción del brazo.'),
    V('Barra', 'Press de banca agarre cerrado', d=(-1, -1, 0, 0, 0, 0, 0), bench='Plano', note='Más tríceps.'),
    V('Barra', 'Press de banca con pausa', d=(0, 0, 0, 0, 0, 0, 1), bench='Plano', reps='3-6'),
    V('Mancuernas', 'Press de suelo con mancuernas', d=(-1, -2, 1, 0, -1, 1, -1), note='Recorrido corto: amable con el hombro.'),
  ])
B('press_inclinado', 'Pecho', 'Pectoral superior', 'Hombro, Tríceps', 'press_i', True, '6-12', (5, 4, 3, 4, 3, 3, 3),
  'Con el banco a 30° se enfatiza la porción clavicular del pectoral sin que el deltoides se lleve el trabajo.',
  'Banco a 30° (no 45°), escápulas fijas, baja a la parte alta del pecho en 2–3 s.', [
    V('Barra', 'Press inclinado con barra', bench='Inclinado 30°'),
    V('Multipower', 'Press inclinado en multipower', bench='Inclinado 30°'),
    V('Máquina', 'Press inclinado en máquina', d=(0, 0, 1, 0, -1, 0, 0), bench='Máquina'),
  ])
B('press_declinado', 'Pecho', 'Pectoral inferior', 'Tríceps', 'press_h', True, '6-12', (4, 3, 3, 4, 3, 3, 3),
  'Porción esternal-abdominal del pectoral con menos estrés para el hombro.', 'Pies bien sujetos, baja a la parte baja del pecho.', [
    V('Barra', 'Press declinado con barra', bench='Declinado'),
    V('Mancuernas', 'Press declinado con mancuernas', bench='Declinado', db=2),
    V('Máquina', 'Press declinado en máquina', d=(0, 0, 1, 0, -1, 0, 0), bench='Máquina'),
  ])
B('fondos', 'Pecho', 'Pectoral inferior', 'Tríceps, Hombro', 'dip', True, '6-12', (5, 5, 2, 3, 3, 2, 3),
  'Gran estiramiento del pectoral y mucha carga con tu propio cuerpo.', 'Torso inclinado al frente, baja hasta notar el estiramiento sin dolor de hombro.', [
    V('Peso corporal', 'Fondos en paralelas', kind='corporal'),
    V('Otro', 'Fondos con lastre', d=(0, 0, 0, 2, 0, 0, 0), kind='lastre'),
    V('Máquina', 'Fondos asistidos en máquina', d=(-1, 0, 2, 1, -1, 1, -1), bench='Máquina', kind='asistido'),
    V('Máquina', 'Fondos en máquina sentado', d=(-1, -1, 2, 1, -1, 1, -2), bench='Máquina'),
  ])
B('aperturas', 'Pecho', 'Pectoral medio', 'Hombro', 'fly', False, '10-15', (4, 5, 3, 3, 2, 3, 2),
  'Aislamiento con el pectoral estirado y poca fatiga sistémica.', 'Codos semiflexionados y fijos; abre hasta notar el estiramiento.', [
    V('Polea', 'Cruce de poleas medio', d=(0, 0, 1, 0, 0, 1, 0), note='Tensión constante en todo el recorrido.'),
    V('Polea', 'Cruce de poleas de alto a bajo', d=(0, -1, 1, 0, 0, 1, 0), note='Fibras inferiores.'),
    V('Polea', 'Cruce de poleas de bajo a alto', d=(0, -1, 1, 0, 0, 1, 0), note='Fibras superiores.'),
    V('Máquina', 'Contractor de pecho (pec deck)', d=(0, 0, 2, 1, 0, 1, -1), bench='Máquina'),
    V('Polea', 'Aperturas en polea sentado en banco', d=(0, 1, 2, 0, 0, 1, 0), bench='Inclinado 30°'),
  ])
B('flexiones', 'Pecho', 'Pectoral medio', 'Tríceps, Hombro, Abdomen', 'pushup', True, '8-20', (4, 3, 3, 2, 2, 4, 1),
  'Press horizontal sin material, tan eficaz como el banca con la misma cercanía al fallo (Kikuchi 2017).', 'Cuerpo en bloque, codos a ~45°, pecho casi al suelo.', [
    V('Peso corporal', 'Flexiones', kind='corporal'),
    V('Peso corporal', 'Flexiones con déficit', d=(0, 1, 0, 0, 0, 0, 0), kind='corporal'),
    V('Peso corporal', 'Flexiones inclinadas', d=(-1, 0, 1, 0, -1, 1, -1), kind='corporal'),
    V('Peso corporal', 'Flexiones declinadas', d=(0, 0, 0, 0, 0, 0, 1), kind='corporal'),
    V('Disco', 'Flexiones con disco en la espalda', d=(0, 0, 0, 2, 0, 0, 0), kind='lastre'),
  ])
B('svend', 'Pecho', 'Pectoral medio', 'Hombro', 'press_v', False, '12-20', (2, 1, 3, 2, 1, 4, 1),
  'Contracción isométrica del pectoral, útil como finalizador ligero.', 'Aprieta el disco entre las palmas todo el recorrido.', [
    V('Disco', 'Press Svend con disco'),
  ])

# ───────────────────────────── ESPALDA ─────────────────────────────
B('jalon', 'Espalda', 'Dorsal ancho', 'Bíceps, Espalda alta', 'pulldown', True, '8-12', (5, 4, 4, 4, 2, 4, 2),
  'Tirón vertical estable: el dorsal trabaja con estiramiento arriba y se progresa en pasos pequeños.', 'Pecho alto, lleva los codos hacia los bolsillos; arriba deja que el dorsal se estire.', [
    V('Polea', 'Jalón al pecho agarre ancho', bench='Máquina'),
    V('Polea', 'Jalón agarre neutro estrecho', d=(0, 1, 0, 0, 0, 1, 0), bench='Máquina'),
    V('Polea', 'Jalón agarre supino', d=(0, 0, 0, 0, 0, 0, 0), bench='Máquina', note='Más bíceps.'),
    V('Polea', 'Jalón a una mano', d=(0, 1, 0, 0, -1, 1, 0), bench='Máquina'),
    V('Máquina', 'Jalón en máquina convergente', d=(0, 0, 1, 0, 0, 0, -1), bench='Máquina'),
  ])
B('dominadas', 'Espalda', 'Dorsal ancho', 'Bíceps, Espalda alta, Antebrazo', 'pullup', True, '5-12', (5, 4, 3, 3, 3, 3, 3),
  'El tirón vertical clásico: dorsal estirado arriba y todo el cuerpo como carga.', 'Desde brazos estirados, pecho hacia la barra sin balanceo.', [
    V('Peso corporal', 'Dominadas pronas', kind='corporal'),
    V('Peso corporal', 'Dominadas supinas', d=(0, 0, 0, 0, 0, 1, 0), kind='corporal'),
    V('Peso corporal', 'Dominadas agarre neutro', d=(0, 0, 0, 0, 0, 1, 0), kind='corporal'),
    V('Otro', 'Dominadas con lastre', d=(0, 0, 0, 2, 0, 0, 0), kind='lastre'),
    V('Máquina', 'Dominadas asistidas en máquina', d=(-1, 0, 2, 1, -1, 1, -2), bench='Máquina', kind='asistido'),
    V('Banda', 'Dominadas asistidas con banda', d=(0, 0, 0, 0, 0, 0, -1), kind='asistido'),
  ])
B('remo', 'Espalda', 'Espalda alta', 'Dorsal ancho, Bíceps, Trapecio', 'row', True, '6-12', (5, 4, 3, 4, 3, 3, 2),
  'El tirón horizontal construye grosor: dorsal, romboides y trapecio medio.', 'Lleva los codos atrás sin tirar del lumbar; estira las escápulas en cada repetición.', [
    V('Barra', 'Remo con barra inclinado', d=(0, 0, -1, 0, 1, -1, 1)),
    V('Barra', 'Remo Pendlay', d=(0, 0, -1, 0, 1, -1, 1)),
    V('Polea', 'Remo sentado en polea agarre estrecho', d=(0, 1, 1, 0, -1, 1, -1), bench='Máquina'),
    V('Polea', 'Remo sentado en polea agarre ancho', d=(0, 0, 1, 0, -1, 1, -1), bench='Máquina'),
    V('Máquina', 'Remo en máquina con apoyo de pecho', d=(0, 0, 2, 0, -2, 1, -1), bench='Máquina'),
    V('Barra', 'Remo en T con apoyo de pecho', d=(0, 0, 2, 0, -1, 1, -1), bench='Máquina'),
    V('Barra', 'Remo en punta (barra en T)', d=(0, 0, 0, 0, 0, 0, 0)),
    V('Multipower', 'Remo en multipower', d=(0, 0, 1, 0, 0, 0, 0)),
    V('Polea', 'Remo a una mano en polea', d=(0, 1, 0, 0, -1, 1, 0)),
    V('Kettlebell', 'Remo con kettlebell a una mano', bench='Plano'),
    V('Peso corporal', 'Remo invertido', d=(-1, 0, 0, -1, -1, 1, -1), kind='corporal'),
  ])
B('pullover_polea', 'Espalda', 'Dorsal ancho', 'Tríceps', 'pullover', False, '10-15', (4, 4, 3, 3, 1, 4, 2),
  'Aísla el dorsal sin que el bíceps limite; útil para sumar volumen de espalda con poca fatiga.', 'Brazos casi estirados, lleva la barra desde arriba hasta los muslos con el torso fijo.', [
    V('Polea', 'Pullover en polea alta'),
    V('Máquina', 'Pullover en máquina', d=(0, 1, 1, 0, 0, 0, -1), bench='Máquina'),
  ])
B('peso_muerto', 'Espalda', 'Erectores', 'Glúteo, Isquios, Trapecio, Antebrazo', 'hinge', True, '3-8', (4, 3, 3, 5, 5, 2, 4),
  'Mucha carga para toda la cadena posterior; gran fuerza, pero coste de fatiga alto.', 'Barra pegada a las piernas, espalda neutra, empuja el suelo y bloquea con glúteo.', [
    V('Barra', 'Peso muerto convencional'),
    V('Barra', 'Peso muerto sumo', d=(0, 0, 0, 0, 0, 0, 0)),
    V('Barra hexagonal', 'Peso muerto con barra hexagonal', d=(0, 0, 0, 0, -1, 1, -1)),
    V('Barra', 'Rack pull', d=(-1, -2, 1, 1, -1, 1, -1)),
  ])
B('hiperextension', 'Espalda', 'Erectores', 'Glúteo, Isquios', 'hinge', False, '10-15', (3, 3, 4, 3, 2, 4, 1),
  'Fortalece lumbares y glúteo con poca carga axial.', 'Bisagra desde la cadera; sube hasta alinear el cuerpo, sin hiperextender.', [
    V('Peso corporal', 'Hiperextensiones a 45°', kind='corporal'),
    V('Disco', 'Hiperextensiones con disco', d=(0, 0, 0, 1, 0, 0, 0), kind='lastre'),
    V('Máquina', 'Extensión lumbar en máquina', d=(0, 0, 1, 1, 0, 0, -1), bench='Máquina'),
  ])
B('encogimientos', 'Trapecio', 'Trapecio superior', 'Antebrazo', 'shrug', False, '10-15', (3, 3, 4, 4, 2, 4, 1),
  'Trapecio superior con carga alta y estable.', 'Sube hacia las orejas, pausa 1 s, sin rodar los hombros.', [
    V('Barra', 'Encogimientos con barra'),
    V('Máquina', 'Encogimientos en máquina', d=(0, 0, 1, 0, -1, 0, -1), bench='Máquina'),
    V('Multipower', 'Encogimientos en multipower'),
    V('Barra hexagonal', 'Encogimientos con barra hexagonal'),
  ])
B('face_pull', 'Hombro', 'Deltoides posterior', 'Trapecio, Espalda alta', 'raise_rear', False, '12-20', (3, 3, 3, 3, 1, 5, 2),
  'Deltoides posterior y rotadores externos: hombros sanos y equilibrados.', 'Cuerda a la altura de la cara, separa las manos y rota hacia fuera.', [
    V('Polea', 'Face pull en polea'),
    V('Banda', 'Face pull con banda'),
  ])

# ───────────────────────────── HOMBRO ─────────────────────────────
B('press_militar', 'Hombro', 'Deltoides anterior', 'Tríceps, Trapecio', 'press_v', True, '5-10', (4, 3, 3, 5, 4, 2, 3),
  'Empuje vertical: deltoides anterior y lateral con mucha carga.', 'Glúteo y abdomen firmes, barra en línea con el pie, cabeza atrás al subir.', [
    V('Barra', 'Press militar de pie con barra'),
    V('Barra', 'Press militar sentado con barra', d=(0, 0, 1, 0, -1, 0, -1), bench='Respaldo 80-90°'),
    V('Multipower', 'Press militar en multipower', bench='Respaldo 80-90°'),
    V('Máquina', 'Press de hombro en máquina', d=(0, 0, 1, 0, -1, 1, -1), bench='Máquina'),
    V('Kettlebell', 'Press de hombro con kettlebell'),
  ])
B('laterales', 'Hombro', 'Deltoides lateral', 'Trapecio', 'raise_lat', False, '12-20', (5, 3, 3, 3, 1, 4, 2),
  'El deltoides lateral da anchura y apenas trabaja en los press: necesita aislamiento.', 'Ligera inclinación al frente, guía con el codo, sin balanceo.', [
    V('Polea', 'Elevación lateral en polea', d=(0, 2, 1, 0, 0, 1, 0), note='Tensión con el deltoides estirado, donde la mancuerna no carga.'),
    V('Polea', 'Elevación lateral en polea por detrás', d=(0, 2, 1, 0, 0, 1, 0)),
    V('Máquina', 'Elevación lateral en máquina', d=(0, 1, 2, 1, 0, 1, -1), bench='Máquina'),
    V('Banda', 'Elevación lateral con banda'),
  ])
B('posteriores', 'Hombro', 'Deltoides posterior', 'Espalda alta', 'raise_rear', False, '12-20', (4, 3, 3, 3, 1, 5, 2),
  'Deltoides posterior aislado: equilibrio y salud del hombro.', 'Brazos casi rectos, abre en arco hacia fuera sin juntar escápulas en exceso.', [
    V('Máquina', 'Pájaros en máquina (contractor inverso)', d=(0, 0, 2, 1, 0, 0, -1), bench='Máquina'),
    V('Polea', 'Pájaros cruzados en polea', d=(0, 1, 1, 0, 0, 0, 0)),
  ])
B('frontales', 'Hombro', 'Deltoides anterior', 'Pecho', 'raise_front', False, '10-15', (2, 2, 3, 3, 1, 4, 1),
  'El deltoides anterior ya trabaja mucho en los press: rara vez hace falta aislarlo.', 'Sube hasta la altura del hombro sin balancear.', [
    V('Mancuernas', 'Elevaciones frontales con mancuernas', db=2),
    V('Polea', 'Elevación frontal en polea'),
    V('Disco', 'Elevación frontal con disco'),
  ])
B('remo_al_menton', 'Hombro', 'Deltoides lateral', 'Trapecio', 'upright_row', True, '10-15', (3, 2, 3, 4, 2, 2, 2),
  'Deltoides lateral y trapecio con carga alta si se hace con agarre ancho.', 'Agarre ancho, sube los codos hasta la altura del hombro, no más.', [
    V('Barra', 'Remo al mentón agarre ancho'),
    V('Polea', 'Remo al mentón en polea', d=(0, 0, 0, 0, 0, 1, 0)),
    V('Mancuernas', 'Remo al mentón con mancuernas', db=2, d=(0, 0, 0, 0, 0, 1, 0)),
  ])

# ───────────────────────────── BRAZOS ─────────────────────────────
B('curl_biceps', 'Bíceps', 'Bíceps', 'Antebrazo', 'curl', False, '8-15', (4, 3, 3, 4, 1, 4, 1),
  'Flexión de codo con carga: base del volumen de bíceps.', 'Codos fijos junto al cuerpo, sube sin balancear y baja en 2–3 s.', [
    V('Barra', 'Curl con barra'),
    V('Barra EZ', 'Curl con barra EZ', d=(0, 0, 0, 0, 0, 1, 0)),
    V('Polea', 'Curl en polea baja', d=(0, 0, 1, 0, 0, 1, 0)),
    V('Polea', 'Curl bayesiano en polea', d=(1, 2, 1, 0, 0, 0, 0), note='Hombro extendido: bíceps estirado (más estímulo en posición larga).'),
    V('Máquina', 'Curl en máquina', d=(0, 0, 2, 1, 0, 0, -1), bench='Máquina'),
    V('Barra EZ', 'Curl predicador con barra EZ', d=(1, 1, 2, 0, 0, 0, 0), bench='Banco Scott'),
    V('Máquina', 'Curl predicador en máquina', d=(1, 1, 2, 1, 0, 0, -1), bench='Máquina'),
    V('Barra', 'Curl arrastre', d=(0, -1, 0, 0, 0, 0, 0)),
    V('Banda', 'Curl con banda'),
  ])
B('curl_martillo', 'Bíceps', 'Braquial', 'Antebrazo', 'curl', False, '8-15', (4, 3, 3, 4, 1, 4, 1),
  'Braquial y braquiorradial: grosor del brazo con agarre neutro.', 'Agarre neutro, codos fijos.', [
    V('Polea', 'Curl martillo en polea con cuerda', d=(0, 0, 1, 0, 0, 0, 0)),
    V('Barra', 'Curl inverso con barra', d=(-1, 0, 0, 0, 0, 0, 0), note='Pronado: más braquiorradial.'),
    V('Barra EZ', 'Curl inverso con barra EZ', d=(-1, 0, 0, 0, 0, 1, 0)),
  ])
B('triceps_polea', 'Tríceps', 'Cabeza lateral', 'Antebrazo', 'pushdown', False, '10-15', (4, 2, 4, 4, 1, 4, 1),
  'Extensión de codo estable y fácil de progresar.', 'Codos pegados, extiende del todo y vuelve hasta 90° o algo más.', [
    V('Polea', 'Extensión de tríceps en polea con cuerda'),
    V('Polea', 'Extensión de tríceps en polea con barra', d=(0, 0, 0, 1, 0, 0, 0)),
    V('Polea', 'Extensión de tríceps en polea a una mano', d=(0, 0, 0, 0, 0, 1, 0)),
    V('Máquina', 'Extensión de tríceps en máquina', d=(0, 1, 1, 0, 0, 0, -1), bench='Máquina'),
    V('Banda', 'Extensión de tríceps con banda'),
  ])
B('triceps_overhead', 'Tríceps', 'Cabeza larga', '', 'ext_oh', False, '10-15', (5, 5, 3, 3, 1, 3, 2),
  'Con el brazo por encima de la cabeza la cabeza larga se estira: ~40 % más hipertrofia que con el brazo pegado (Maeo et al. 2023).', 'Codos apuntando al frente, baja detrás de la cabeza hasta el estiramiento y extiende.', [
    V('Polea', 'Extensión de tríceps sobre la cabeza en polea', d=(0, 0, 1, 1, 0, 0, 0)),
    V('Barra EZ', 'Extensión de tríceps sobre la cabeza con barra EZ', bench='Respaldo 80-90°'),
    V('Máquina', 'Extensión de tríceps sobre la cabeza en máquina', d=(0, 0, 2, 1, 0, 0, -1), bench='Máquina'),
  ])
B('press_frances', 'Tríceps', 'Cabeza larga', '', 'ext_lying', False, '8-15', (4, 4, 3, 4, 2, 2, 2),
  'Tríceps completo con carga alta y estiramiento de la cabeza larga.', 'Codos al techo, baja junto a la frente o por detrás de la cabeza.', [
    V('Barra EZ', 'Press francés con barra EZ', bench='Plano'),
    V('Barra', 'Press francés con barra', bench='Plano', d=(0, 0, 0, 0, 0, -1, 0)),
    V('Polea', 'Press francés en polea', bench='Plano', d=(0, 0, 0, 0, 0, 1, 0)),
  ])
B('fondos_triceps', 'Tríceps', 'Tríceps', 'Pecho, Hombro', 'dip', True, '8-15', (4, 3, 3, 3, 2, 2, 2),
  'Compuesto de tríceps con todo el peso corporal.', 'Torso vertical y codos atrás para cargar el tríceps.', [
    V('Peso corporal', 'Fondos de tríceps en banco', d=(-1, 0, 0, -1, -1, -1, -1), bench='Plano', kind='corporal'),
    V('Peso corporal', 'Fondos de tríceps en paralelas', kind='corporal'),
  ])
B('muneca', 'Antebrazo', 'Flexores', '', 'wrist', False, '12-20', (3, 3, 4, 3, 1, 4, 1),
  'Antebrazos y agarre: útil si el agarre te limita en los tirones.', 'Antebrazos apoyados, recorrido completo, ligero.', [
    V('Barra', 'Curl de muñeca con barra', bench='Plano'),
    V('Polea', 'Curl de muñeca en polea'),
    V('Barra', 'Extensión de muñeca con barra', bench='Plano'),
  ])
B('paseo_granjero', 'Antebrazo', 'Agarre', 'Trapecio, Abdomen, Glúteo', 'carry', True, '20-40 m', (3, 2, 2, 3, 3, 4, 1),
  'Agarre, trapecio y core a la vez; muy funcional.', 'Camina erguido, pasos cortos, hombros atrás.', [
    V('Mancuernas', 'Paseo del granjero con mancuernas', db=2, kind='tiempo'),
    V('Kettlebell', 'Paseo del granjero con kettlebells', kind='tiempo'),
    V('Barra hexagonal', 'Paseo del granjero con barra hexagonal', kind='tiempo'),
  ])

# ───────────────────────────── PIERNA ─────────────────────────────
B('sentadilla', 'Cuádriceps', 'Cuádriceps', 'Glúteo, Aductores, Lumbar', 'squat', True, '5-10', (5, 4, 3, 5, 5, 3, 4),
  'La sentadilla carga cuádriceps, glúteo y aductores con el músculo largo y mucha carga.', 'Pies a la anchura de los hombros, rodillas en línea con los pies, baja hasta romper el paralelo con la espalda neutra.', [
    V('Barra', 'Sentadilla trasera con barra'),
    V('Barra', 'Sentadilla frontal con barra', d=(0, 0, 0, 0, 0, 0, 1), note='Más cuádriceps y torso vertical.'),
    V('Multipower', 'Sentadilla en multipower', d=(0, 0, 1, 0, -1, 0, -1)),
    V('Barra', 'Sentadilla con barra de seguridad (SSB)', d=(0, 0, 1, 0, 0, 1, -1)),
    V('Kettlebell', 'Sentadilla goblet con kettlebell', d=(-1, 0, 1, -1, -2, 1, -2)),
    V('Peso corporal', 'Sentadilla con peso corporal', d=(-2, 0, 1, -2, -3, 1, -2), kind='corporal'),
  ])
B('hack', 'Cuádriceps', 'Cuádriceps', 'Glúteo', 'squat', True, '6-12', (5, 5, 5, 4, 3, 3, 1),
  'Máquina guiada: el cuádriceps trabaja a fondo y estirado sin límite de equilibrio ni de lumbar.', 'Espalda pegada al respaldo, baja hasta el fondo controlado, rodillas por delante de los pies.', [
    V('Máquina', 'Sentadilla hack en máquina', bench='Máquina'),
    V('Máquina', 'Sentadilla péndulo', d=(0, 0, 0, 0, 0, 1, 0), bench='Máquina'),
    V('Máquina', 'Sentadilla en máquina belt squat', d=(0, 0, 0, 0, -1, 1, 0), bench='Máquina'),
    V('Multipower', 'Sentadilla hack en multipower', d=(0, 0, -1, 0, 0, 0, 1)),
  ])
B('prensa', 'Cuádriceps', 'Cuádriceps', 'Glúteo, Aductores', 'leg_press', True, '8-15', (5, 4, 5, 5, 3, 3, 1),
  'Mucha carga de pierna con la espalda apoyada y poca técnica.', 'Pies a media altura, baja hasta que la pelvis empiece a despegarse; no bloquees las rodillas.', [
    V('Máquina', 'Prensa de piernas 45°', bench='Máquina'),
    V('Máquina', 'Prensa de piernas horizontal', d=(0, 0, 0, 0, 0, 0, 0), bench='Máquina'),
    V('Máquina', 'Prensa a una pierna', d=(0, 0, -1, 0, -1, 0, 0), bench='Máquina'),
  ])
B('extension_cuadriceps', 'Cuádriceps', 'Recto femoral', '', 'leg_ext', False, '10-15', (4, 3, 5, 4, 1, 3, 1),
  'Único ejercicio que carga el recto femoral acortado en la cadera... y si te reclinas, estirado: más hipertrofia (Maeo 2021, Pedrosa 2022).', 'Recuéstate un poco, extiende del todo y baja en 2–3 s.', [
    V('Máquina', 'Extensión de cuádriceps en máquina', bench='Máquina'),
    V('Máquina', 'Extensión de cuádriceps reclinado', d=(0, 2, 0, 0, 0, 0, 0), bench='Máquina', note='Respaldo reclinado: recto femoral estirado.'),
    V('Máquina', 'Extensión de cuádriceps a una pierna', d=(0, 0, 0, 0, 0, 0, 0), bench='Máquina'),
  ])
B('zancadas', 'Cuádriceps', 'Cuádriceps', 'Glúteo, Aductores', 'lunge', True, '8-12', (4, 4, 3, 3, 3, 3, 3),
  'Trabajo unilateral de cuádriceps y glúteo con gran estiramiento.', 'Paso largo, rodilla trasera casi al suelo, torso firme.', [
    V('Barra', 'Zancada con barra'),
    V('Multipower', 'Zancada en multipower', d=(0, 0, 1, 0, 0, 0, -1)),
    V('Barra', 'Sentadilla búlgara con barra', d=(0, 1, 0, 0, 0, 0, 1)),
    V('Multipower', 'Sentadilla búlgara en multipower', d=(0, 1, 1, 0, 0, 0, 0)),
    V('Peso corporal', 'Zancadas caminando', d=(-1, 0, 0, -1, 0, 0, 0), kind='corporal'),
    V('Kettlebell', 'Zancada con kettlebells'),
  ])
B('peso_muerto_rumano', 'Isquios', 'Isquios', 'Glúteo, Erectores', 'hinge', True, '6-12', (5, 5, 3, 5, 4, 3, 3),
  'Isquios estirados con carga alta: de lo más eficaz para la parte posterior del muslo.', 'Cadera atrás, rodillas algo flexionadas, espalda neutra; baja hasta notar tensión en los isquios.', [
    V('Barra', 'Peso muerto rumano con barra'),
    V('Multipower', 'Peso muerto rumano en multipower', d=(0, 0, 1, 0, 0, 0, -1)),
    V('Barra', 'Buenos días con barra', d=(-1, 0, -1, 0, 1, -1, 1)),
    V('Barra', 'Peso muerto piernas rígidas', d=(0, 1, 0, 0, 0, -1, 1)),
    V('Kettlebell', 'Peso muerto rumano con kettlebell'),
    V('Polea', 'Pull through en polea', d=(-1, -1, 0, -1, -2, 1, -1), note='Más glúteo.'),
  ])
B('curl_femoral', 'Isquios', 'Isquios', 'Gemelo', 'leg_curl', False, '10-15', (5, 4, 5, 4, 1, 4, 1),
  'Flexión de rodilla: los isquios crecen más sentados (cadera flexionada = estirados) que tumbados (Maeo 2021).', 'Controla la bajada, sin levantar la cadera.', [
    V('Máquina', 'Curl femoral sentado', d=(0, 1, 0, 0, 0, 0, 0), bench='Máquina', note='Isquios estirados: ~mejor que tumbado.'),
    V('Máquina', 'Curl femoral tumbado', bench='Máquina'),
    V('Máquina', 'Curl femoral de pie a una pierna', bench='Máquina'),
    V('Peso corporal', 'Curl nórdico', d=(1, 1, -1, -2, 1, -1, 2), kind='corporal', note='Excéntrico muy intenso: empieza con poco volumen.'),
    V('Polea', 'Curl femoral en polea', d=(-1, 0, -1, -1, 0, 0, 1)),
  ])
B('hip_thrust', 'Glúteo', 'Glúteo mayor', 'Isquios', 'hip_thrust', True, '8-12', (4, 2, 4, 5, 2, 4, 2),
  'Máxima tensión de glúteo en la contracción, con mucha carga y poco estrés lumbar.', 'Barbilla al pecho, costillas abajo, pausa arriba sin hiperextender.', [
    V('Barra', 'Hip thrust con barra', bench='Plano'),
    V('Máquina', 'Hip thrust en máquina', d=(0, 0, 1, 0, -1, 0, -1), bench='Máquina'),
    V('Multipower', 'Hip thrust en multipower', bench='Plano'),
    V('Barra', 'Puente de glúteo con barra', d=(-1, -1, 0, 0, -1, 0, -1)),
    V('Peso corporal', 'Puente de glúteo', d=(-2, -1, 0, -2, -1, 0, -1), kind='corporal'),
  ])
B('abduccion', 'Glúteo', 'Glúteo medio', '', 'hip_abd', False, '12-20', (3, 3, 5, 4, 1, 5, 1),
  'Glúteo medio y menor: estabilidad de cadera y rodilla.', 'Inclínate un poco al frente para más glúteo; controla la vuelta.', [
    V('Máquina', 'Abducción de cadera en máquina', bench='Máquina'),
    V('Polea', 'Abducción de cadera en polea'),
    V('Banda', 'Abducción de cadera con banda'),
  ])
B('aduccion', 'Aductores', 'Aductores', '', 'hip_add', False, '12-20', (3, 4, 5, 4, 1, 4, 1),
  'Los aductores son mucha masa de muslo y ayudan en la sentadilla.', 'Abre hasta notar el estiramiento y cierra controlado.', [
    V('Máquina', 'Aducción de cadera en máquina', bench='Máquina'),
    V('Polea', 'Aducción de cadera en polea'),
  ])
B('patada_gluteo', 'Glúteo', 'Glúteo mayor', 'Isquios', 'kickback', False, '12-15', (3, 3, 3, 3, 1, 4, 1),
  'Extensión de cadera aislada para sumar volumen de glúteo.', 'Torso fijo, empuja con el talón hacia atrás.', [
    V('Polea', 'Patada de glúteo en polea'),
    V('Máquina', 'Patada de glúteo en máquina', d=(0, 0, 1, 1, 0, 0, -1), bench='Máquina'),
  ])
B('gemelo', 'Gemelo', 'Gastrocnemio', '', 'calf', False, '10-15', (4, 5, 4, 4, 1, 4, 1),
  'Los gemelos crecen sobre todo en la parte estirada: pausa abajo (Kassiano 2023).', 'Baja al máximo, pausa 1–2 s y sube a la punta.', [
    V('Máquina', 'Elevación de talones de pie en máquina', bench='Máquina'),
    V('Máquina', 'Elevación de talones sentado en máquina', d=(0, 0, 0, 0, 0, 0, 0), bench='Máquina', note='Rodilla flexionada: sóleo.'),
    V('Máquina', 'Elevación de talones en prensa', bench='Máquina'),
    V('Multipower', 'Elevación de talones en multipower'),
    V('Peso corporal', 'Elevación de talones con peso corporal', d=(-1, 0, 0, -2, 0, 0, 0), kind='corporal'),
  ])
B('tibial', 'Gemelo', 'Tibial anterior', '', 'calf', False, '15-25', (2, 3, 3, 2, 1, 5, 1),
  'Tibial anterior: rodillas y tobillos más resistentes.', 'Apoya la espalda en la pared y sube las puntas.', [
    V('Peso corporal', 'Elevación de puntas (tibial)', kind='corporal'),
  ])

# ───────────────────────────── CORE ─────────────────────────────
B('crunch_polea', 'Abdomen', 'Recto abdominal', '', 'crunch', False, '10-15', (4, 3, 4, 4, 1, 4, 2),
  'El abdomen crece con carga y progresión como cualquier músculo.', 'Enrolla la columna llevando las costillas a la pelvis; no tires con los brazos.', [
    V('Polea', 'Crunch en polea alta de rodillas'),
    V('Máquina', 'Crunch en máquina', d=(0, 0, 1, 0, 0, 0, -1), bench='Máquina'),
    V('Peso corporal', 'Crunch', d=(-1, -1, 0, -2, 0, 0, -1), kind='corporal'),
    V('Disco', 'Crunch con disco', d=(0, 0, 0, 0, 0, 0, -1)),
    V('Peso corporal', 'Crunch en balón', d=(0, 1, -1, -1, 0, 0, 0), kind='corporal'),
  ])
B('elevacion_piernas', 'Abdomen', 'Recto abdominal', 'Flexores de cadera', 'leg_raise', False, '8-15', (4, 3, 3, 3, 1, 3, 3),
  'Abdomen inferior y flexores de cadera con el cuerpo como carga.', 'Retroversión de pelvis al final; sin balanceo.', [
    V('Peso corporal', 'Elevación de piernas colgado', kind='corporal'),
    V('Peso corporal', 'Elevación de rodillas colgado', d=(-1, 0, 0, 0, 0, 0, -1), kind='corporal'),
    V('Peso corporal', 'Elevación de piernas en silla romana', d=(0, 0, 1, 0, 0, 0, -1), kind='corporal'),
  ])
B('rueda', 'Abdomen', 'Recto abdominal', 'Dorsal ancho', 'rollout', False, '6-12', (4, 5, 2, 2, 2, 3, 3),
  'Anti-extensión con gran estiramiento del abdomen.', 'Pelvis en retroversión, avanza hasta donde mantengas la espalda neutra.', [
    V('Otro', 'Rueda abdominal', kind='corporal'),
  ])
B('plancha', 'Abdomen', 'Core', 'Hombro, Glúteo', 'plank', False, '30-60 s', (2, 1, 4, 2, 1, 5, 1),
  'Resistencia del core; útil, pero poco estímulo de hipertrofia.', 'Cuerpo en línea, glúteo y abdomen apretados.', [
    V('Peso corporal', 'Plancha frontal', kind='tiempo'),
    V('Peso corporal', 'Plancha lateral', kind='tiempo'),
  ])
B('oblicuos', 'Abdomen', 'Oblicuos', 'Core', 'twist', False, '10-15', (3, 3, 3, 3, 1, 4, 2),
  'Rotación y anti-rotación para los oblicuos.', 'Gira desde el tronco con la cadera fija.', [
    V('Polea', 'Leñador en polea'),
    V('Polea', 'Press Pallof', d=(-1, -1, 1, 0, 0, 1, -1)),
    V('Mancuernas', 'Inclinación lateral con mancuerna', db=1),
    V('Peso corporal', 'Russian twist', d=(-1, 0, 0, -1, 0, -1, 0), kind='corporal'),
  ])


# ───────────────────────────── AMPLIACIÓN ─────────────────────────────
B('press_unilateral_polea', 'Pecho', 'Pectoral medio', 'Tríceps, Hombro', 'press_h', True, '8-12', (4, 4, 3, 3, 2, 4, 2),
  'Press con tensión constante y recorrido libre: buen complemento con poca fatiga.', 'Da un paso al frente, empuja en línea con el pecho y vuelve hasta notar el estiramiento.', [
    V('Polea', 'Press de pecho en polea a una mano'),
    V('Polea', 'Press de pecho en polea de pie'),
    V('Banda', 'Press de pecho con banda'),
  ])
B('aperturas_inclinadas_polea', 'Pecho', 'Pectoral superior', 'Hombro', 'fly', False, '10-15', (4, 5, 4, 3, 1, 4, 2),
  'Pectoral superior estirado con tensión constante.', 'Banco a 30° entre dos poleas bajas; abre hasta el estiramiento.', [
    V('Polea', 'Aperturas inclinadas en polea', bench='Inclinado 30°'),
    V('Máquina', 'Contractor de pecho alto', bench='Máquina'),
  ])
B('jalon_brazos_rectos', 'Espalda', 'Dorsal ancho', 'Tríceps', 'pullover', False, '12-15', (4, 4, 3, 3, 1, 4, 2),
  'Aísla el dorsal sin bíceps; ideal para sentir la espalda o como pre-agotamiento.', 'Brazos rectos, cadera atrás, baja la barra hasta los muslos con el dorsal.', [
    V('Polea', 'Jalón con brazos rectos'),
    V('Polea', 'Jalón con brazos rectos con cuerda'),
  ])
B('remo_apoyado', 'Espalda', 'Espalda alta', 'Dorsal ancho, Bíceps, Hombro', 'row', True, '8-12', (5, 4, 5, 4, 2, 4, 1),
  'Remo con el pecho apoyado: cero trampas y cero carga lumbar.', 'Pecho pegado al banco, estira abajo y junta escápulas arriba.', [
    V('Barra', 'Remo Seal (en banco alto)', bench='Plano'),
    V('Barra', 'Remo Meadows (landmine)', d=(0, 1, -1, 0, 0, 0, 1)),
    V('Mancuernas', 'Remo Kroc', db=1, d=(0, 1, -2, 0, 1, -1, 1), note='Muchas reps pesadas con algo de impulso.'),
    V('Máquina', 'Remo bajo en máquina a una mano', bench='Máquina'),
  ])
B('remo_dorsal', 'Espalda', 'Dorsal ancho', 'Bíceps', 'row', True, '8-12', (5, 5, 4, 4, 2, 4, 2),
  'Tirón en arco hacia la cadera: prioriza el dorsal estirado.', 'Codo pegado, tira hacia el bolsillo trasero y deja estirar arriba.', [
    V('Polea', 'Remo en polea hacia la cadera a una mano'),
    V('Máquina', 'Remo dorsal en máquina (Iso)', bench='Máquina'),
  ])
B('hombro_y', 'Hombro', 'Deltoides lateral', 'Trapecio, Deltoides posterior', 'raise_lat', False, '12-20', (4, 3, 3, 3, 1, 5, 2),
  'Variantes para el deltoides lateral y la parte baja del trapecio con el hombro protegido.', 'Pulgares arriba, sube en Y sin encoger.', [
    V('Polea', 'Elevación en Y en polea'),
    V('Mancuernas', 'Elevación en Y con mancuernas', db=2),
    V('Mancuernas', 'Elevación lateral inclinado (Lu raise)', db=2, d=(0, 1, 0, 0, 0, 0, 0)),
    V('Polea', 'Remo de deltoides posterior en polea', d=(0, 0, 0, 0, 0, 0, 0)),
  ])
B('press_landmine', 'Hombro', 'Deltoides anterior', 'Pecho, Tríceps, Abdomen', 'press_v', True, '8-12', (4, 3, 3, 4, 2, 5, 2),
  'Empuje en diagonal muy amable con el hombro.', 'Barra en una esquina, empuja hacia arriba y al frente.', [
    V('Barra', 'Press landmine a una mano'),
    V('Barra', 'Press landmine de rodillas'),
  ])
B('press_arnold', 'Hombro', 'Deltoides anterior', 'Tríceps', 'press_v', True, '8-12', (4, 3, 3, 3, 3, 3, 2),
  'Empuje vertical con rotación: recorrido largo del deltoides anterior.', 'Gira de palmas hacia ti a palmas al frente.', [
    V('Mancuernas', 'Press de hombro de pie con mancuernas', db=2, d=(0, 0, -1, 0, 1, 0, 1)),
    V('Kettlebell', 'Press de hombro de rodillas con kettlebell'),
  ])
B('curl_estirado', 'Bíceps', 'Bíceps', 'Antebrazo', 'curl', False, '8-15', (5, 5, 4, 3, 1, 4, 1),
  'Curls con el bíceps largo (hombro extendido) y estables: los más eficaces.', 'Codo fijo detrás del torso o sobre el apoyo; baja hasta casi extender.', [
    V('Barra', 'Curl araña con barra', bench='Inclinado 45°', d=(0, -2, 0, 1, 0, 0, 0)),
    V('Polea', 'Curl concentrado en polea'),
    V('Mancuernas', 'Curl martillo cruzado', db=2, d=(-1, -2, 0, 0, 0, 0, 0)),
  ])
B('triceps_extra', 'Tríceps', 'Tríceps', '', 'pushdown', False, '10-15', (3, 2, 3, 3, 1, 4, 2),
  'Variantes de extensión de codo para variar el estímulo.', 'Codo fijo, extiende del todo.', [
    V('Mancuernas', 'Patada de tríceps con mancuerna', db=1, d=(-1, -1, 0, -1, 0, 0, 0)),
    V('Polea', 'Patada de tríceps en polea', d=(0, 0, 1, 0, 0, 0, 0)),
    V('Barra', 'Press JM', d=(1, 1, 0, 1, 1, -1, 2), bench='Plano'),
    V('Mancuernas', 'Press Tate', db=2, bench='Plano'),
    V('Peso corporal', 'Flexiones diamante', kind='corporal', d=(0, 0, 0, -1, 0, -1, 0)),
  ])
B('sissy', 'Cuádriceps', 'Recto femoral', '', 'leg_ext', False, '10-15', (4, 5, 2, 2, 1, 2, 3),
  'Cuádriceps (incluido el recto femoral) muy estirado con el propio peso.', 'Sujétate, lleva las rodillas al frente y el cuerpo en línea hacia atrás.', [
    V('Peso corporal', 'Sentadilla sissy', kind='corporal'),
    V('Máquina', 'Sentadilla sissy en máquina', d=(0, 0, 2, 2, 0, 1, -2), bench='Máquina'),
    V('Peso corporal', 'Nórdico inverso', kind='corporal', d=(0, 0, 0, 0, 0, 0, 0)),
  ])
B('step', 'Cuádriceps', 'Cuádriceps', 'Glúteo', 'lunge', True, '8-12', (4, 3, 3, 3, 3, 4, 2),
  'Trabajo unilateral muy transferible y amable con las rodillas.', 'Empuja solo con la pierna de arriba; baja lento.', [
    V('Barra', 'Subida al banco con barra', bench='Plano'),
    V('Peso corporal', 'Sentadilla cosaca', kind='corporal', d=(-1, 1, -1, -1, 0, 0, 1)),
    V('Mancuernas', 'Zancada lateral con mancuerna', db=1),
    V('Mancuernas', 'Zancada cruzada (curtsy)', db=2),
  ])
B('rumano_unilateral', 'Isquios', 'Isquios', 'Glúteo', 'hinge', True, '8-12', (4, 5, 2, 3, 2, 4, 3),
  'Bisagra a una pierna: isquios y glúteo estirados con poca carga.', 'Cadera cuadrada, baja con la espalda neutra.', [
    V('Mancuernas', 'Peso muerto rumano a una pierna', db=1),
    V('Kettlebell', 'Peso muerto rumano a una pierna con kettlebell'),
    V('Máquina', 'Glute ham raise', bench='Máquina', d=(1, 0, 2, -1, 1, 0, 1), kind='corporal'),
  ])
B('gluteo_extra', 'Glúteo', 'Glúteo mayor', 'Isquios', 'hip_thrust', True, '10-20', (3, 2, 3, 3, 1, 5, 1),
  'Glúteo con poca carga y muchas repeticiones.', 'Pausa arriba apretando el glúteo.', [
    V('Peso corporal', 'Frog pumps', kind='corporal'),
    V('Mancuernas', 'Hip thrust con mancuerna en el suelo', db=1, d=(0, 0, 0, 0, 0, 0, 0)),
    V('Banda', 'Hip thrust con banda'),
  ])
B('swing', 'Glúteo', 'Glúteo mayor', 'Isquios, Erectores, Hombro', 'swing', True, '10-20', (3, 2, 2, 3, 3, 4, 3),
  'Bisagra explosiva: potencia de cadera y acondicionamiento.', 'Bisagra (no sentadilla), proyecta la kettlebell con la cadera.', [
    V('Kettlebell', 'Swing con kettlebell'),
    V('Mancuernas', 'Swing con mancuerna', db=1),
  ])
B('potencia', 'Cuerpo completo', 'Cuerpo completo', 'Cuádriceps, Glúteo, Hombro, Trapecio', 'power', True, '1-5', (3, 2, 2, 4, 5, 2, 5),
  'Ejercicios de potencia: fuerza explosiva y técnica; poco eficientes para hipertrofia.', 'Aprende la técnica con poco peso y prioriza la velocidad.', [
    V('Barra', 'Cargada de potencia'),
    V('Barra', 'Arrancada de potencia'),
    V('Barra', 'Thruster con barra'),
    V('Mancuernas', 'Thruster con mancuernas', db=2),
    V('Barra', 'Push press'),
    V('Peso corporal', 'Burpees', kind='corporal'),
    V('Peso corporal', 'Saltos al cajón', kind='corporal'),
  ])
B('core_extra', 'Abdomen', 'Core', 'Flexores de cadera', 'plank', False, '8-15', (3, 3, 3, 2, 1, 5, 2),
  'Control del core y la pelvis.', 'Mantén la zona lumbar pegada al suelo.', [
    V('Peso corporal', 'Dead bug', kind='corporal'),
    V('Peso corporal', 'Hollow hold', kind='tiempo'),
    V('Peso corporal', 'Abdominales en banco declinado', kind='corporal', d=(1, 1, 0, 0, 0, -1, 0), bench='Declinado'),
    V('Polea', 'Crunch en polea de pie'),
    V('Peso corporal', 'Limpiaparabrisas colgado', kind='corporal', d=(1, 0, 0, 0, 0, -1, 2)),
    V('Peso corporal', 'Mountain climbers', kind='tiempo', d=(-1, -1, 0, 0, 1, 0, 0)),
  ])
B('cuello', 'Cuello', 'Cuello', 'Trapecio', 'neck', False, '15-25', (3, 3, 4, 2, 1, 3, 1),
  'Cuello más fuerte y grueso; empieza muy ligero.', 'Movimiento lento y controlado, sin tirones.', [
    V('Disco', 'Flexión de cuello con disco', bench='Plano'),
    V('Disco', 'Extensión de cuello con disco', bench='Plano'),
    V('Otro', 'Extensión de cuello con arnés'),
    V('Máquina', 'Cuello en máquina 4 direcciones', bench='Máquina'),
  ])
B('cardio', 'Cardio', 'Corazón', 'Cuádriceps, Glúteo', 'cardio', False, '10-40 min', (1, 1, 5, 3, 2, 4, 1),
  'Salud cardiovascular. Hasta ~20–30 min, 2–3 veces por semana, no frena la hipertrofia (Schumann 2022).', 'Mantén una intensidad en la que puedas hablar en frases cortas (zona 2).', [
    V('Máquina', 'Cinta de correr', kind='tiempo', bench='Máquina'),
    V('Máquina', 'Bicicleta estática', kind='tiempo', bench='Máquina'),
    V('Máquina', 'Remo ergómetro', kind='tiempo', bench='Máquina'),
    V('Máquina', 'Elíptica', kind='tiempo', bench='Máquina'),
    V('Máquina', 'Escaladora', kind='tiempo', bench='Máquina'),
    V('Peso corporal', 'Comba', kind='tiempo'),
    V('Otro', 'Empuje de trineo', kind='tiempo'),
    V('Peso corporal', 'Caminar en inclinación', kind='tiempo'),
  ])

def clamp(x): return max(1, min(5, x))

def load_old():
    """Convierte la biblioteca antigua (mancuernas y banco) conservando sus nombres exactos (copia en tool/legacy.json)."""
    cache = ROOT / 'tool/legacy.json'
    if cache.exists():
        return [dict(r, scores=tuple(r['scores'])) for r in json.loads(cache.read_text())]
    src = (ROOT / 'lib/data/library.dart').read_text()
    out = []
    rx = re.compile(r'Exercise\("([^"]+)", "([^"]+)", "([^"]*)", (true|false), "([^"]+)", (\d), "([^"]+)", (\d), (\d), "([^"]*)", "([^"]*)", "([^"]+)"\)')
    tgt = {'Pecho': 'Pectoral medio', 'Espalda': 'Espalda alta', 'Hombro': 'Deltoides lateral', 'Bíceps': 'Bíceps', 'Tríceps': 'Cabeza larga', 'Cuádriceps': 'Cuádriceps',
           'Isquios': 'Isquios', 'Glúteo': 'Glúteo mayor', 'Gemelo': 'Gastrocnemio', 'Abdomen': 'Recto abdominal', 'Trapecio': 'Trapecio superior', 'Antebrazo': 'Flexores'}
    for m in rx.finditer(src):
        name, group, sec, comp, bench, db, reps, stab, hyp, why, tech, pat = m.groups()
        n = name.lower()
        stretch = 5 if any(k in n for k in ['inclinado con manc', 'aperturas', 'pullover', 'rumano', 'sobre la cabeza', 'tumbado de lado', 'curl inclinado', 'búlgara', 'talones', 'déficit']) else 3
        target = tgt.get(group, group)
        if 'inclinad' in n and group == 'Pecho': target = 'Pectoral superior'
        if group == 'Hombro' and ('pájaros' in n or 'en y' in n): target = 'Deltoides posterior'
        if group == 'Hombro' and ('press' in n): target = 'Deltoides anterior'
        if group == 'Espalda' and ('cadera' in n or 'pullover' in n): target = 'Dorsal ancho'
        if group == 'Bíceps' and 'martillo' in n: target = 'Braquial'
        if group == 'Tríceps' and ('cerrado' in n): target = 'Tríceps'
        comp_b = comp == 'true'
        fatigue = 3 if comp_b else 1
        if 'peso muerto' in n or 'búlgara' in n: fatigue = 4
        prog = 3 if int(db) == 2 else 3
        joint = 4
        skill = 3 if comp_b and int(stab) <= 3 else 2 if comp_b else 1
        out.append(dict(name=name, equip='Mancuernas' if 'mancuerna' in n or int(db) >= 1 else 'Peso corporal', primary=group, target=target, secondary=sec, pattern=pat, compound=comp_b,
                        bench=bench, db=int(db), reps=reps, kind='peso', scores=(int(hyp), stretch, int(stab), prog, fatigue, joint, skill), why=why, tech=tech))
    cache.write_text(json.dumps(out, ensure_ascii=False, indent=0))
    return out

def build():
    rows = load_old()
    seen = {r['name'] for r in rows}
    for b in BASES:
        for v in b['variants']:
            if v['name'] in seen: continue
            seen.add(v['name'])
            em = EQUIP_MOD[v['equip']]
            sc = tuple(clamp(b['scores'][i] + em[i] + v['d'][i]) for i in range(7))
            why = b['why'] + (' ' + v['note'] if v['note'] else '')
            rows.append(dict(name=v['name'], equip=v['equip'], primary=b['primary'], target=b['target'], secondary=b['secondary'], pattern=b['pattern'], compound=b['compound'],
                             bench=v['bench'], db=v['db'], reps=v['reps'] or b['reps'], kind=v['kind'] or b['kind'], scores=sc, why=why, tech=b['tech']))
    return rows

def dart_str(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('$', '\\$') + '"'

def main():
    rows = build()
    lines = ['// GENERADO por tool/gen_library.py — no editar a mano.', '// Biblioteca de TechLift: ejercicio, equipo, músculo, patrón y puntuaciones basadas en la evidencia.', "import 'library.dart';", '', 'const exerciseDb = <Exercise>[']
    for r in rows:
        s = r['scores']
        lines.append('  Exercise(%s, %s, %s, %s, %s, %d, %s, %d, %d, %s, %s, %s, equipment: %s, target: %s, kind: %s, stretch: %d, progression: %d, fatigue: %d, joints: %d, skill: %d),' % (
            dart_str(r['name']), dart_str(r['primary']), dart_str(r['secondary']), 'true' if r['compound'] else 'false', dart_str(r['bench']), r['db'], dart_str(r['reps']),
            s[2], s[0], dart_str(r['why']), dart_str(r['tech']), dart_str(r['pattern']), dart_str(r['equip']), dart_str(r['target']), dart_str(r['kind']), s[1], s[3], s[4], s[5], s[6]))
    lines.append('];')
    (ROOT / 'lib/data/exercise_db.dart').write_text('\n'.join(lines) + '\n')
    eq = {}
    for r in rows: eq[r['equip']] = eq.get(r['equip'], 0) + 1
    print(len(rows), 'ejercicios', json.dumps(eq, ensure_ascii=False))

if __name__ == '__main__':
    main()
