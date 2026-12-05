// Geometría del cuerpo a partir de los 33 puntos de pose (BlazePose: igual en ML Kit y en MediaPipe).
// Coordenadas normalizadas de imagen (0–1, y hacia abajo). Para ángulos y distancias se corrige la relación de
// aspecto (x × ancho/alto) y así un grado es un grado aunque la imagen no sea cuadrada.
import 'dart:math' as math;

class Lm {
  final double x, y, z, v; // v = visibilidad / probabilidad (0–1)
  const Lm(this.x, this.y, [this.z = 0, this.v = 1]);
  Lm scaled(double ax) => Lm(x * ax, y, z * ax, v);
}

class PoseFrame {
  final double t; // segundos
  final List<Lm> lm; // 33 puntos
  final double aspect; // ancho / alto de la imagen
  const PoseFrame(this.t, this.lm, [this.aspect = 0.75]);
  Lm p(int i) => lm[i].scaled(aspect);
}

/// Índices de BlazePose.
class L {
  static const nose = 0, earL = 7, earR = 8, shL = 11, shR = 12, elL = 13, elR = 14, wrL = 15, wrR = 16, piL = 17, piR = 18, inL = 19, inR = 20;
  static const hipL = 23, hipR = 24, knL = 25, knR = 26, anL = 27, anR = 28, heL = 29, heR = 30, ftL = 31, ftR = 32;
  static const bones = [[11, 12], [11, 13], [13, 15], [12, 14], [14, 16], [11, 23], [12, 24], [23, 24], [23, 25], [25, 27], [24, 26], [26, 28], [27, 31], [28, 32], [27, 29], [29, 31], [28, 30], [30, 32]];
}

/// Lado del cuerpo: 0 = izquierdo, 1 = derecho.
int sh(int s) => s == 0 ? L.shL : L.shR;
int el(int s) => s == 0 ? L.elL : L.elR;
int wr(int s) => s == 0 ? L.wrL : L.wrR;
int hip(int s) => s == 0 ? L.hipL : L.hipR;
int kn(int s) => s == 0 ? L.knL : L.knR;
int an(int s) => s == 0 ? L.anL : L.anR;
int ft(int s) => s == 0 ? L.ftL : L.ftR;
int ear(int s) => s == 0 ? L.earL : L.earR;

double dist(Lm a, Lm b) => math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));
Lm mid(Lm a, Lm b) => Lm((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2, math.min(a.v, b.v));

/// Ángulo en el vértice b (grados, 0–180), en el plano de la imagen.
double angle(Lm a, Lm b, Lm c) {
  final ux = a.x - b.x, uy = a.y - b.y, vx = c.x - b.x, vy = c.y - b.y;
  final d = math.sqrt(ux * ux + uy * uy) * math.sqrt(vx * vx + vy * vy);
  if (d < 1e-9) return 180;
  return math.acos(((ux * vx + uy * vy) / d).clamp(-1.0, 1.0)) * 180 / math.pi;
}
/// Inclinación de un segmento respecto a la horizontal (0 = horizontal, 90 = vertical).
double tiltFromHorizontal(Lm a, Lm b) => math.atan2((a.y - b.y).abs(), (a.x - b.x).abs()) * 180 / math.pi;

/// Lado más visible (para vista lateral).
int bestSide(PoseFrame f) {
  double vis(List<int> ids) => ids.fold(0.0, (s, i) => s + f.lm[i].v);
  return vis([11, 13, 15, 23, 25, 27]) >= vis([12, 14, 16, 24, 26, 28]) ? 0 : 1;
}
double visOf(PoseFrame f, List<int> ids) => ids.isEmpty ? 1 : ids.map((i) => f.lm[i].v).reduce(math.min);

/// Longitudes de segmento como fracción de la estatura (Drillis y Contini; Winter 2009).
const segFrac = {'brazo': 0.186, 'antebrazo': 0.146, 'muslo': 0.245, 'pierna': 0.246, 'tronco': 0.288};
