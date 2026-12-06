// Mapa muscular (frente y espalda) dibujado con formas suaves. Dos modos:
// · Calor: cada músculo se ilumina según tus series de la semana respecto a tu objetivo.
// · Foco: resalta los músculos de un ejercicio (principal fuerte, secundarios suaves).
// Tocar un músculo devuelve su nombre (para filtrar o ver detalles).
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme.dart';

class _Shape { final String muscle; final Path path; const _Shape(this.muscle, this.path); }

Path _ell(double cx, double cy, double rx, double ry) => Path()..addOval(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2));
Path _rr(double l, double t, double r, double b, double rad) => Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(rad)));
Path _poly(List<double> xy) { final p = Path()..moveTo(xy[0], xy[1]); for (var i = 2; i < xy.length; i += 2) { p.lineTo(xy[i], xy[i + 1]); } return p..close(); }
List<_Shape> _mirror(String m, Path Function(bool right) f) => [_Shape(m, f(false)), _Shape(m, f(true))];
double _x(bool r, double x) => r ? 100 - x : x;

/// Figuras en un espacio de 100 × 200.
final _front = <_Shape>[
  ..._mirror('Trapecio', (r) => _poly([_x(r, 44), 25, _x(r, 47), 23, _x(r, 47), 29, _x(r, 37), 31])),
  _Shape('Cuello', _rr(45, 20, 55, 28, 3)),
  ..._mirror('Hombro', (r) => _ell(_x(r, 30), 37, 7.5, 8.5)),
  ..._mirror('Pecho', (r) => _rr(_x(r, 34) - (r ? 15 : 0), 32, _x(r, 34) + (r ? 0 : 15), 47, 6)),
  ..._mirror('Bíceps', (r) => _ell(_x(r, 25.5), 54, 4.8, 10)),
  ..._mirror('Antebrazo', (r) => _ell(_x(r, 21.5), 75, 4.2, 11)),
  for (final y in [50.0, 59.0, 68.0]) ..._mirror('Abdomen', (r) => _rr(_x(r, 43.5) - (r ? 5.5 : 0), y, _x(r, 43.5) + (r ? 0 : 5.5), y + 7.5, 2.5)),
  ..._mirror('Abdomen', (r) => _rr(_x(r, 36) - (r ? 5 : 0), 51, _x(r, 36) + (r ? 0 : 5), 77, 3)),
  ..._mirror('Aductores', (r) => _poly([_x(r, 46), 90, _x(r, 49.5), 92, _x(r, 48), 120, _x(r, 44), 112])),
  ..._mirror('Cuádriceps', (r) => _ell(_x(r, 39), 113, 7.5, 22)),
  ..._mirror('Gemelo', (r) => _ell(_x(r, 39.5), 158, 4.8, 15)),
];
final _back = <_Shape>[
  _Shape('Trapecio', _poly([50, 20, 63, 31, 56, 38, 50, 52, 44, 38, 37, 31])),
  _Shape('Cuello', _rr(46, 18, 54, 24, 3)),
  ..._mirror('Hombro', (r) => _ell(_x(r, 30), 37, 7.5, 8.5)),
  ..._mirror('Espalda', (r) => _poly([_x(r, 37), 41, _x(r, 47), 52, _x(r, 46), 72, _x(r, 35), 60])),
  _Shape('Espalda', _rr(45, 66, 55, 84, 4)),
  ..._mirror('Tríceps', (r) => _ell(_x(r, 25.5), 54, 4.8, 10)),
  ..._mirror('Antebrazo', (r) => _ell(_x(r, 21.5), 75, 4.2, 11)),
  ..._mirror('Glúteo', (r) => _ell(_x(r, 42.5), 93, 8.5, 9.5)),
  ..._mirror('Isquios', (r) => _ell(_x(r, 40), 119, 7, 18)),
  ..._mirror('Gemelo', (r) => _ell(_x(r, 40), 156, 6, 15)),
];

class BodyMap extends StatelessWidget {
  /// Modo calor: intensidad 0–1+ por grupo. Modo foco: principal y secundarios.
  final Map<String, double>? heat; final Set<String> primary, secondary; final ValueChanged<String>? onTap; final double height; final bool labels;
  const BodyMap({super.key, this.heat, this.primary = const {}, this.secondary = const {}, this.onTap, this.height = 220, this.labels = true});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget fig(List<_Shape> shapes, String label) => Expanded(child: Column(children: [
      Expanded(child: LayoutBuilder(builder: (c, cs) {
        final scale = math.min(cs.maxWidth / 100, cs.maxHeight / 200); final dx = (cs.maxWidth - 100 * scale) / 2;
        return GestureDetector(
          onTapUp: onTap == null ? null : (d) { final pt = Offset((d.localPosition.dx - dx) / scale, d.localPosition.dy / scale); for (final s in shapes.reversed) { if (s.path.contains(pt)) { onTap!(s.muscle); return; } } },
          child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic,
            builder: (c, t, _) => CustomPaint(size: Size(cs.maxWidth, cs.maxHeight), painter: _BodyPainter(shapes, heat, primary, secondary, p, scale, dx, t))));
      })),
      if (labels) Padding(padding: const EdgeInsets.only(top: 4), child: Text(label, style: T.muted(context, 11.5))),
    ]));
    return Semantics(label: 'Mapa muscular', child: SizedBox(height: height, child: Row(children: [fig(_front, 'Frente'), fig(_back, 'Espalda')])));
  }
}

class _BodyPainter extends CustomPainter {
  final List<_Shape> shapes; final Map<String, double>? heat; final Set<String> primary, secondary; final Palette p; final double scale, dx, t;
  _BodyPainter(this.shapes, this.heat, this.primary, this.secondary, this.p, this.scale, this.dx, this.t);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save(); canvas.translate(dx, 0); canvas.scale(scale);
    // Silueta tenue (cabeza y relleno del cuerpo) para dar forma sin saturar.
    final base = Paint()..color = p.track;
    canvas.drawCircle(const Offset(50, 11), 7.5, base);
    canvas.drawRRect(RRect.fromLTRBR(36, 30, 64, 86, const Radius.circular(10)), Paint()..color = p.track.withValues(alpha: p.track.a * 0.6));
    canvas.drawRRect(RRect.fromLTRBR(33, 84, 67, 100, const Radius.circular(10)), Paint()..color = p.track.withValues(alpha: p.track.a * 0.6));
    for (final s in shapes) {
      double v;
      if (heat != null) { v = (heat![s.muscle] ?? 0).clamp(0.0, 1.0); }
      else { v = primary.contains(s.muscle) ? 1 : secondary.contains(s.muscle) ? 0.45 : 0; }
      final over = heat != null && (heat![s.muscle] ?? 0) > 1.25;
      final col = v <= 0 ? p.track : Color.lerp(p.track, over ? p.accent : (heat == null && primary.contains(s.muscle) ? p.accent : p.ink), (0.25 + 0.75 * v) * t)!;
      canvas.drawPath(s.path, Paint()..color = col);
      canvas.drawPath(s.path, Paint()..color = p.bg.withValues(alpha: 0.55)..style = PaintingStyle.stroke..strokeWidth = 0.7);
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _BodyPainter o) => o.t != t || o.heat != heat || o.primary != primary;
}
