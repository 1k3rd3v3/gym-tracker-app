# TechLift

El gym tracker con ciencia y visión artificial, para **Android, iPhone, Windows, macOS, Linux y web** (Flutter).
Planifica y registra como Hevy, sigue tu progreso con rachas, logros y volumen por músculo, y deja que la cámara cuente
**solo** las repeticiones reales tras verificar el sitio, el equipo y el movimiento.

**Pruébalo:** [1k3rd3v3.github.io/gym-tracker-app](https://1k3rd3v3.github.io/gym-tracker-app/) (en iPhone: Safari → Compartir → Añadir a pantalla de inicio).

## Qué hace

**Biblioteca (~300 ejercicios).** Barra, mancuernas, máquinas, poleas, multipower, peso corporal, kettlebell, barra EZ,
hexagonal, bandas, discos y cardio. Búsqueda y filtros por músculo, equipo, tipo (compuesto, aislamiento, por tiempo) y
«solo mi equipo»; orden por estrellas, A–Z o más usados; ejercicios propios.
Cada ejercicio tiene **estrellas globales y su puesto dentro del músculo**, calculados con siete puntuaciones basadas en la
evidencia: estímulo, carga en posición estirada (Maeo 2021/2023, Pedrosa 2022, Kassiano 2023, Wolf 2023), estabilidad,
progresión, articulaciones, fatiga y técnica. Máquinas y peso libre dan hipertrofia parecida (Haugen 2023); la estabilidad
y la baja fatiga mejoran la relación estímulo/fatiga, por eso puntúan alto. Detalle en [`tool/gen_library.py`](tool/gen_library.py).

**Plan.** 10 divisiones (incluida FBEOD) con pros, contras y evidencia; el generador elige para cada hueco **el mejor
ejercicio disponible con tu equipo**. Cargas por Kalman y tabla RIR, redondeadas a lo que puedes cargar (mancuernas, barra
con discos, pila de la máquina, polea, kettlebells, lastre), mesociclos con descarga y volumen fraccional por músculo.

**Entreno como Hevy.** Duración, volumen y series en vivo; barra de «entreno en curso» al minimizar; kilos y reps
editables en la propia tabla (toca «anterior» para copiarlo, mantén pulsado el peso para el selector con discos); rutinas
(crear, editar, duplicar, reordenar, borrar), superseries, notas, tipos de serie (C, D, F), descanso automático con cuenta
atrás sonora, récords al momento, resumen al terminar e historial editable. Modo **Simple** (lo esencial) o **Pro**
(1RM, RIR y el porqué de cada carga). Sonidos suaves sintetizados ([`tool/gen_sounds.py`](tool/gen_sounds.py)).

**Seguimiento.** Racha de semanas y de días sin fallar, objetivo semanal, 19 logros con medallas, calendario de calor,
series semanales por músculo con su rango óptimo, radar, volumen, sRPE, fuerza por ejercicio, objetivo de press y peso.
La pantalla Hoy se puede **personalizar** (ordenar y ocultar tarjetas). Diseño monocromo plano, sin cristal.

**Visión artificial v3.** Antes de contar, cuatro pruebas independientes:
1. **Postura** del cuerpo y apoyo (tumbado, sentado, de pie, inclinado…), vista de frente o de lado.
2. **Equipo**: clasificador de imagen en las manos (mancuerna/barra, EfficientNet-Lite0 en la web), agarre rígido de barra
   y trayectoria guiada de máquinas y poleas.
3. **Lugar**: huella del fondo de tu puesto, aprendida la primera vez y comparada en las siguientes.
4. **Movimiento**: articulación principal, recorrido, articulaciones que deben quedarse quietas, desplazamiento de la
   carga, pose de inicio y forma DTW respecto a tus primeras reps.
Muestra la **certeza** (0–100 %) y, si una prueba contradice el ejercicio, no cuenta y explica por qué.
Mide fases, velocidad, pérdida de velocidad, RIR/RPE estimado y técnica. Todo en el dispositivo; las imágenes no se guardan.
Ningún sistema de visión es infalible: con las cuatro pruebas en verde la confianza es máxima.

## Desarrollo

```bash
flutter pub get
flutter test            # 56 pruebas: ciencia, base de datos y migraciones, biblioteca, verificación y visión
python3 tool/gen_library.py   # regenera la biblioteca
flutter run -d chrome   # o un móvil, macOS, Windows, Linux
```

Con `?demo=1` en la web (sin perfil) se cargan 8 semanas de datos de ejemplo con gimnasio completo.

Licencia [MIT](LICENSE), sin garantías. No es un producto sanitario. [Términos](docs/TERMINOS.md) · [Privacidad](docs/PRIVACIDAD.md) · [Aviso de salud](docs/AVISO-SALUD.md).
