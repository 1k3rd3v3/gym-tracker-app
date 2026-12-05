// Textos legales de la app. Redactados para un uso personal y sin servidor (todo se queda en tu dispositivo).
// No son asesoramiento jurídico: si algún día la publicas para otras personas o la monetizas, haz que los revise
// un abogado (consumo, RGPD y responsabilidad por productos digitales).
const legalVersion = '2026-12-05';

class LegalDoc { final String id, title, summary, body; const LegalDoc(this.id, this.title, this.summary, this.body); }

const terms = LegalDoc('terminos', 'Términos de uso', 'Uso personal, sin garantías, bajo tu responsabilidad.', '''
Última actualización: $legalVersion

1. Qué es Gym Tracker
Gym Tracker es una herramienta personal de registro y planificación de entrenamiento de fuerza con mancuernas y banco. Incluye cálculos basados en literatura científica y, de forma opcional, análisis del movimiento con la cámara. Es software de código abierto distribuido con licencia MIT.

2. No es un servicio médico ni un entrenador profesional
La app no es un producto sanitario ni sustituye el consejo de un médico, fisioterapeuta o entrenador titulado. Las cargas, volúmenes, repeticiones en reserva, velocidades y notas de técnica son estimaciones orientativas que pueden ser inexactas. Tú decides qué peso levantas y cómo entrenas.

3. Tu responsabilidad
Entrenas bajo tu propia responsabilidad. Usa material en buen estado, un espacio despejado y, en ejercicios con carga alta (por ejemplo, press de banca), alguien que te ayude o un método seguro de abandonar la carga. Detén el ejercicio si sientes dolor, mareo, falta de aire o cualquier síntoma anormal. Coloca el móvil en un lugar estable donde no pueda caerse ni estorbar.

4. Sin garantías
La app se ofrece «tal cual» y «según disponibilidad», sin garantías de ningún tipo, expresas o implícitas, incluidas las de exactitud, idoneidad para un fin concreto o ausencia de errores. Puede contener fallos y puede dejar de funcionar o de actualizarse.

5. Limitación de responsabilidad
En la medida máxima permitida por la ley aplicable, los autores no serán responsables de lesiones, daños, pérdidas de datos ni perjuicios directos o indirectos derivados del uso o la imposibilidad de uso de la app. Nada de lo anterior limita la responsabilidad que no pueda limitarse legalmente (por ejemplo, por dolo).

6. Tus datos
Tus datos son tuyos y se guardan en tu dispositivo. Haz copias de seguridad con la exportación: si borras la app o el dispositivo falla, los datos pueden perderse. Consulta la Política de privacidad.

7. Servicios de terceros
Si activas la sincronización, tus datos se guardan en un repositorio privado de tu cuenta de GitHub y se rigen también por los términos y la privacidad de GitHub. La voz usa el motor de síntesis de tu sistema operativo o navegador.

8. Edad
Debes tener al menos 16 años para usar la app.

9. Cambios
Estos términos pueden actualizarse. Si cambian de forma relevante, la app te pedirá aceptarlos de nuevo.

10. Ley aplicable
Se aplica la legislación española y la normativa de la Unión Europea, sin perjuicio de los derechos que te reconozcan las normas imperativas de tu país de residencia como consumidor.
''');

const privacy = LegalDoc('privacidad', 'Política de privacidad', 'Sin servidores, sin anuncios, sin rastreo. Las imágenes de la cámara nunca se guardan.', '''
Última actualización: $legalVersion

Responsable: tú mismo. Gym Tracker no tiene servidores ni cuentas: no recibimos ni vemos ninguno de tus datos.

1. Qué datos se guardan y dónde
• Perfil: nombre o apodo, sexo, año de nacimiento, estatura, peso, experiencia, mancuernas disponibles y objetivos.
• Entrenamiento: rutinas, entrenos, series, cargas, repeticiones, RPE/RIR y notas.
• Cuerpo y bienestar: peso corporal, cintura, % de grasa, sueño, energía y molestias.
• Datos medidos con la cámara: solo números (repeticiones, recorrido, tiempos, velocidades). Nunca imágenes ni vídeo.
Todo se guarda en una base de datos SQLite en tu dispositivo (en la web, en el almacenamiento del navegador).

2. Datos de salud
Algunos datos (peso, composición corporal, molestias) pueden considerarse datos relativos a la salud. Se tratan solo en tu dispositivo, con tu consentimiento explícito, para calcular tu entrenamiento. Puedes retirarlo en cualquier momento borrando esos registros o todos tus datos.

3. Cámara
La cámara solo se activa cuando tú pulsas «Serie con cámara». Cada fotograma se analiza en el propio dispositivo (Google ML Kit en Android/iOS o MediaPipe en el navegador) para obtener la posición de 33 puntos del cuerpo; la imagen se descarta al instante. No se graba, no se guarda y no se envía a ningún sitio. Puedes retirar el permiso en los ajustes del sistema o del navegador.

4. Sincronización opcional
Si la activas, una copia de tus datos (sin imágenes) se sube cifrada en tránsito (HTTPS) a un repositorio PRIVADO de tu propia cuenta de GitHub, con un token que solo tú creas y que se guarda en el almacenamiento seguro del sistema. GitHub actúa según sus propias condiciones; sus servidores pueden estar fuera de la UE.

5. Lo que NO hacemos
No hay publicidad, analítica, cookies de terceros, perfiles comerciales ni venta de datos. La app no comparte nada con nadie.

6. Tus derechos
Como los datos están en tu poder, puedes acceder, rectificar, exportar (Perfil → Datos → Exportar) y suprimir (Perfil → Datos → Borrar todo) en cualquier momento. Si usas la sincronización, borra también el repositorio de GitHub. Puedes reclamar ante la Agencia Española de Protección de Datos (aepd.es).

7. Menores
La app no está dirigida a menores de 16 años.

8. Seguridad
Protege tu dispositivo con bloqueo de pantalla. Puedes añadir un PIN a la app (Perfil → Seguridad). El PIN se guarda como huella criptográfica con sal, nunca en claro.
''');

const health = LegalDoc('salud', 'Aviso de salud', 'Consulta a un médico si tienes dudas; para si notas dolor.', '''
Antes de empezar un programa de fuerza, consulta a un profesional sanitario si:
• Tienes una enfermedad cardiovascular, hipertensión no controlada, diabetes u otra enfermedad crónica.
• Has tenido dolor en el pecho, mareos o pérdidas de conocimiento con el esfuerzo.
• Tienes una lesión, cirugía reciente, dolor articular persistente o estás embarazada.
• Tomas medicación que afecte a la tensión o al ritmo cardiaco.

Durante el entrenamiento:
• Calienta y progresa de forma gradual. Las cargas propuestas son estimaciones: si un peso te parece excesivo, bájalo.
• Entrenar cerca del fallo es exigente: en ejercicios peligrosos con carga (press de banca y similares) mantén siempre un margen de seguridad o ayuda.
• Para inmediatamente si sientes dolor agudo, dolor en el pecho, mareo, falta de aire o palpitaciones, y busca atención médica si persisten.
• Las estimaciones de la cámara (repeticiones, velocidad, RPE) pueden fallar. Úsalas como orientación.
''');

const cameraConsent = LegalDoc('camara', 'Uso de la cámara', 'Análisis en el dispositivo; nada se graba ni se envía.', '''
Para contar repeticiones y medir la técnica, la app analiza la imagen de la cámara EN TU DISPOSITIVO y obtiene solo la posición de 33 puntos del cuerpo por fotograma. La imagen se descarta al instante: nada se graba, guarda ni envía.

• Asegúrate de que no aparecen otras personas en la imagen sin su permiso.
• Coloca el móvil en un sitio estable, fuera de la zona de movimiento de las mancuernas.
• La detección puede fallar con poca luz, ropa holgada o ángulos raros: la app te avisará y puedes anotar la serie a mano.
''');

const allLegal = [terms, privacy, health, cameraConsent];
