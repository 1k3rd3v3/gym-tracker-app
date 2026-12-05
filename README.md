# Gym Tracker

App de hipertrofia con mancuernas y banco para **Android, iPhone, Windows, macOS, Linux y web**, hecha en Flutter.
Planifica con ciencia, registra como Hevy y usa **visión artificial en el dispositivo** para contar solo las repeticiones reales, medir la velocidad y decirte cuándo parar.

## Instalar

Descarga la última versión en **[Releases](../../releases/latest)**:

| Sistema | Archivo | Cómo |
|---|---|---|
| Android | `GymTracker-android.apk` | Ábrelo en el móvil y permite «instalar apps de esta fuente». |
| iPhone / iPad | — | Abre la [versión web](https://1k3rd3v3.github.io/gym-tracker-app/) en Safari → Compartir → **Añadir a pantalla de inicio**. Apple no permite instalar apps sin firmar desde GitHub; el `.ipa` sin firmar solo sirve con AltStore o Sideloadly. |
| Windows | `GymTracker-windows.zip` | Descomprime y ejecuta `gym_tracker.exe`. |
| macOS | `GymTracker-macos.zip` | Descomprime; la primera vez, clic derecho → Abrir (no está firmada por Apple). |
| Linux | `GymTracker-linux-x64.tar.gz` | Descomprime y ejecuta `bundle/gym_tracker` (necesita `libsqlite3` y `libsecret`). |
| Web | [1k3rd3v3.github.io/gym-tracker-app](https://1k3rd3v3.github.io/gym-tracker-app/) | Funciona en cualquier navegador moderno. |

La cámara con IA funciona en Android, iPhone (web) y en la versión web; en el ordenador puedes ver la demo.

## Qué hace

- **Plan**: 10 divisiones (Full Body 2/3, **FBEOD**, Torso/Pierna, PHUL, PPL 3/6, Torso/Pierna + PPL, Arnold, Weider) con pros, contras y evidencia, adaptadas a tu nivel (novato, intermedio, avanzado), edad y sexo.
- **Cargas automáticas**: 1RM estimado con filtro de Kalman, % del 1RM según repeticiones en reserva, redondeo a tus mancuernas y reajuste serie a serie.
- **Mesociclos** con RIR que baja semana a semana y **descarga** (Bell et al. 2023). Volumen **fraccional** por músculo (Pelland et al. 2024).
- **Registro tipo Hevy**: rutinas (crear, editar, duplicar, reordenar, borrar), tabla de series con lo anterior, descanso, historial editable.
- **Cámara**: cuenta repeticiones con 7 filtros (postura, calibración, recorrido, articulaciones fijas, desplazamiento del punto de carga, cuerpo quieto, forma DTW). Mover los brazos al azar **no** cuenta. Fases concéntrica/excéntrica, velocidad, pérdida de velocidad, RPE estimado y notas de técnica. Voz natural y breve.
- **Progreso**: radar muscular, volumen, carga interna (sRPE, monotonía), fuerza por ejercicio, objetivo de press con fecha estimada y peso corporal con tendencia.
- **Datos**: SQLite en tu dispositivo, PIN opcional, exportar/importar (incluida la versión web anterior) y sincronización opcional con un repositorio **privado** de GitHub.

## Privacidad y legal

Sin servidores, sin cuentas, sin anuncios ni analítica. Las imágenes de la cámara se procesan en el dispositivo y se descartan al instante.
Lee los [Términos](docs/TERMINOS.md), la [Privacidad](docs/PRIVACIDAD.md), el [Aviso de salud](docs/AVISO-SALUD.md) y el [uso de la cámara](docs/CAMARA.md). Licencia [MIT](LICENSE), sin garantías.
**No es un producto sanitario**: consulta a un profesional si tienes dudas sobre tu salud.

## Desarrollo

```bash
flutter pub get
flutter test          # ciencia, base de datos y visión (incluye «mover los brazos no cuenta»)
flutter run -d chrome # o -d macos, -d windows, un móvil conectado…
```

Con `?demo=1` en la versión web (sin perfil creado) se cargan 8 semanas de datos de ejemplo.
Cada push a `main` compila todo con GitHub Actions; cada etiqueta `v*` publica una Release.

La investigación en la que se basa está en [docs/INVESTIGACION.md](docs/INVESTIGACION.md).
