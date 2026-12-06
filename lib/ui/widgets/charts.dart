// Gráficas (fl_chart) con el estilo de la referencia: monocromo, área con degradado, barras redondeadas,
// línea de objetivo discontinua, radar muscular y rejilla de constancia de 30 días.
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../app_scope.dart';
import '../theme.dart';
import 'glass.dart';

FlTitlesData _titles(BuildContext c, {required List<String> labels, String Function(double)? left, double? interval, int every = 1}) => FlTitlesData(
  topTitles: const AxisTitles(), rightTitles: const AxisTitles(),
  leftTitles: left == null ? const AxisTitles() : AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 38, interval: interval, getTitlesWidget: (v, m) => v == m.max || v == m.min && v != 0 ? const SizedBox() : Text(left(v), style: T.muted(c, 10.5)))),
  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 22, interval: 1, getTitlesWidget: (v, m) { final i = v.round(); if (i < 0 || i >= labels.length || v != i || (labels.length - 1 - i) % every != 0) return const SizedBox(); return Padding(padding: const EdgeInsets.only(top: 4), child: Text(labels[i], style: T.muted(c, 10.5))); })),
);

/// Área con degradado (p. ej., volumen semanal).
class AreaChart extends StatelessWidget {
  final List<double> values; final List<String> labels; final String Function(double) fmt; final double height;
  const AreaChart({super.key, required this.values, required this.labels, required this.fmt, this.height = 170});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final maxV = values.fold(0.0, math.max);
    if (values.length < 2) return SizedBox(height: height, child: Center(child: Text('Sin datos todavía', style: T.muted(context))));
    return SizedBox(height: height, child: LineChart(LineChartData(
      minY: 0, maxY: maxV <= 0 ? 1 : maxV * 1.18, gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: p.track, strokeWidth: 1)),
      borderData: FlBorderData(show: false), titlesData: _titles(context, labels: labels, left: fmt, every: values.length > 8 ? 2 : 1),
      lineTouchData: LineTouchData(touchTooltipData: LineTouchTooltipData(getTooltipColor: (_) => p.ink, getTooltipItems: (s) => [for (final x in s) LineTooltipItem(fmt(x.y), TextStyle(color: p.onInk, fontWeight: FontWeight.w700))])),
      lineBarsData: [LineChartBarData(spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i])], isCurved: true, curveSmoothness: 0.3, preventCurveOverShooting: true, color: p.ink, barWidth: 3,
        dotData: FlDotData(show: true, checkToShowDot: (s, d) => s.x == values.length - 1, getDotPainter: (s, a, b, i) => FlDotCirclePainter(radius: 5, color: p.ink, strokeWidth: 3, strokeColor: p.bg)),
        belowBarData: BarAreaData(show: true, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.ink.withValues(alpha: 0.28), p.ink.withValues(alpha: 0.0)])))],
    ), duration: const Duration(milliseconds: 600)));
  }
}

/// Barras redondeadas; la última (o la indicada) resaltada.
class Bars extends StatelessWidget {
  final List<double> values; final List<String> labels; final String Function(double) fmt; final double height; final int? highlight; final double? target;
  const Bars({super.key, required this.values, required this.labels, required this.fmt, this.height = 160, this.highlight, this.target});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final maxV = math.max(values.fold(0.0, math.max), target ?? 0);
    final hi = highlight ?? values.length - 1;
    return SizedBox(height: height, child: BarChart(BarChartData(
      maxY: maxV <= 0 ? 1 : maxV * 1.15, minY: 0, gridData: const FlGridData(show: false), borderData: FlBorderData(show: false),
      titlesData: _titles(context, labels: labels),
      extraLinesData: target == null ? null : ExtraLinesData(horizontalLines: [HorizontalLine(y: target!, color: p.muted, strokeWidth: 1.2, dashArray: [5, 5])]),
      barTouchData: BarTouchData(touchTooltipData: BarTouchTooltipData(getTooltipColor: (_) => p.ink, getTooltipItem: (g, gi, r, ri) => BarTooltipItem(fmt(r.toY), TextStyle(color: p.onInk, fontWeight: FontWeight.w700)))),
      barGroups: [for (var i = 0; i < values.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: values[i], width: values.length > 10 ? 10 : 18, color: i == hi ? p.ink : p.ink.withValues(alpha: 0.32), borderRadius: BorderRadius.circular(7),
        backDrawRodData: BackgroundBarChartRodData(show: true, toY: maxV <= 0 ? 1 : maxV * 1.15, color: p.track))])],
    ), duration: const Duration(milliseconds: 500)));
  }
}

/// Línea con puntos reales, tendencia suavizada y objetivo discontinuo (peso corporal, 1RM).
class TrendChart extends StatelessWidget {
  final List<DateTime> x; final List<double> raw; final List<double>? trend; final double? goal; final String Function(double) fmt; final double height; final String? goalLabel;
  const TrendChart({super.key, required this.x, required this.raw, this.trend, this.goal, required this.fmt, this.height = 180, this.goalLabel});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    if (x.length < 2) return SizedBox(height: height, child: Center(child: Text('Necesito al menos dos registros', style: T.muted(context))));
    final t0 = x.first; double dx(DateTime d) => d.difference(t0).inHours / 24;
    final all = [...raw, ...?trend, ?goal]; final lo = all.reduce(math.min), hi = all.reduce(math.max); final pad = math.max(0.5, (hi - lo) * 0.15);
    final span = dx(x.last);
    return SizedBox(height: height, child: LineChart(LineChartData(
      minY: lo - pad, maxY: hi + pad, minX: 0, maxX: span <= 0 ? 1 : span,
      gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: p.track, strokeWidth: 1)), borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(topTitles: const AxisTitles(), rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, getTitlesWidget: (v, m) => v == m.max || v == m.min ? const SizedBox() : Text(fmt(v), style: T.muted(context, 10.5)))),
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 22, interval: math.max(1, span / 3), getTitlesWidget: (v, m) => v == m.max && v != 0 ? const SizedBox() : Padding(padding: const EdgeInsets.only(top: 4), child: Text(dayShort(t0.add(Duration(hours: (v * 24).round()))), style: T.muted(context, 10.5)))))),
      extraLinesData: goal == null ? null : ExtraLinesData(horizontalLines: [HorizontalLine(y: goal!, color: p.accent, strokeWidth: 1.5, dashArray: [6, 5], label: HorizontalLineLabel(show: true, alignment: Alignment.topRight, style: TextStyle(color: p.accent, fontWeight: FontWeight.w700, fontSize: 11), labelResolver: (_) => goalLabel ?? 'Objetivo ${fmt(goal!)}'))]),
      lineTouchData: LineTouchData(touchTooltipData: LineTouchTooltipData(getTooltipColor: (_) => p.ink, getTooltipItems: (s) => [for (final i in s) LineTooltipItem(fmt(i.y), TextStyle(color: p.onInk, fontWeight: FontWeight.w700))])),
      lineBarsData: [
        LineChartBarData(spots: [for (var i = 0; i < x.length; i++) FlSpot(dx(x[i]), raw[i])], barWidth: 0, color: p.muted, dotData: FlDotData(show: true, getDotPainter: (s, a, b, i) => FlDotCirclePainter(radius: 3, color: p.muted.withValues(alpha: 0.7), strokeWidth: 0))),
        if (trend != null) LineChartBarData(spots: [for (var i = 0; i < x.length; i++) FlSpot(dx(x[i]), trend![i])], isCurved: true, preventCurveOverShooting: true, barWidth: 3, color: p.ink, dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: true, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.ink.withValues(alpha: 0.18), p.ink.withValues(alpha: 0)]))),
      ],
    ), duration: const Duration(milliseconds: 600)));
  }
}

/// Radar muscular: series semanales de cada músculo respecto a tu objetivo (el anillo discontinuo = 100 %).
class MuscleRadar extends StatelessWidget {
  final List<String> groups; final List<double> done; final List<double>? planned; final double height;
  const MuscleRadar({super.key, required this.groups, required this.done, this.planned, this.height = 280});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final cap = [for (final v in done) v.clamp(0.0, 1.6)]; final capP = planned == null ? null : [for (final v in planned!) v.clamp(0.0, 1.6)];
    return SizedBox(height: height, child: RadarChart(RadarChartData(
      radarShape: RadarShape.polygon, tickCount: 2, ticksTextStyle: const TextStyle(color: Colors.transparent, fontSize: 1), isMinValueAtCenter: true,
      radarBorderData: BorderSide(color: p.edge, width: 1), gridBorderData: BorderSide(color: p.track, width: 1), tickBorderData: BorderSide(color: p.track, width: 1),
      titleTextStyle: TextStyle(color: p.muted, fontSize: 11.5, fontWeight: FontWeight.w700), titlePositionPercentageOffset: 0.14,
      getTitle: (i, a) => RadarChartTitle(text: groups[i]),
      dataSets: [
        RadarDataSet(dataEntries: [for (final _ in groups) const RadarEntry(value: 1)], fillColor: Colors.transparent, borderColor: p.muted.withValues(alpha: 0.85), borderWidth: 1.4, entryRadius: 0),
        RadarDataSet(dataEntries: [for (final _ in groups) const RadarEntry(value: 1.6)], fillColor: Colors.transparent, borderColor: Colors.transparent, borderWidth: 0, entryRadius: 0),
        RadarDataSet(dataEntries: [for (final _ in groups) const RadarEntry(value: 0)], fillColor: Colors.transparent, borderColor: Colors.transparent, borderWidth: 0, entryRadius: 0),
        if (capP != null) RadarDataSet(dataEntries: [for (final v in capP) RadarEntry(value: v)], fillColor: p.ice.withValues(alpha: 0.10), borderColor: p.ice, borderWidth: 2, entryRadius: 0),
        RadarDataSet(dataEntries: [for (final v in cap) RadarEntry(value: v)], fillColor: p.ink.withValues(alpha: 0.22), borderColor: p.ink, borderWidth: 2.5, entryRadius: 3),
      ],
    ), duration: const Duration(milliseconds: 600)));
  }
}

/// Rejilla de 30 días (pastillas): entrenado, previsto sin entrenar, descanso y hoy.
class ConsistencyGrid extends StatelessWidget {
  final List<DateTime> days; final Set<String> trained; final Set<int> plannedWeekdays; final bool everyOther;
  const ConsistencyGrid({super.key, required this.days, required this.trained, required this.plannedWeekdays, this.everyOther = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final today = DateTime.now();
    String k(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return LayoutBuilder(builder: (c, cs) {
      const cols = 10; final gap = 6.0; final w = (cs.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(spacing: gap, runSpacing: gap, children: [for (final d in days) () {
        final done = trained.contains(k(d)); final isToday = k(d) == k(today); final planned = !everyOther && plannedWeekdays.contains(d.weekday) && d.isBefore(today);
        return Tooltip(message: '${dayShort(d)}${done ? ' · entreno' : ''}', child: Container(width: w, height: 30,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), color: done ? p.ink : p.track, border: isToday ? Border.all(color: p.ink, width: 1.5) : planned && !done ? Border.all(color: p.accent.withValues(alpha: 0.45)) : null),
          child: Center(child: Text('${d.day}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: done ? p.onInk : p.dim)))));
      }()]);
    });
  }
}

/// Mosaico de dato (como los de la referencia).
class StatTile extends StatelessWidget {
  final String label, value; final String? sub; final IconData? icon; final VoidCallback? onTap; final bool accent;
  const StatTile({super.key, required this.label, required this.value, this.sub, this.icon, this.onTap, this.accent = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Glass(onTap: onTap, semantics: '$label: $value', padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.label(context))), if (icon != null) Icon(icon, size: 16, color: accent ? p.accent : p.muted)]),
      const SizedBox(height: 8),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: T.big(context, 26).copyWith(color: accent ? p.accent : p.text))),
      if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub!, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.muted(context, 12))),
    ]));
  }
}

/// Barra horizontal de volumen por músculo con su rango óptimo sombreado.
class VolumeRangeBar extends StatelessWidget {
  final String label; final double value, lo, hi, max;
  const VolumeRangeBar({super.key, required this.label, required this.value, required this.lo, required this.hi, required this.max});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final zone = value < lo ? 'Bajo' : value > hi ? 'Alto' : 'Óptimo';
    return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
      SizedBox(width: 88, child: Text(label, style: T.b(context, 13.5))),
      Expanded(child: LayoutBuilder(builder: (c, cs) {
        final w = cs.maxWidth; double x(double v) => (v / max).clamp(0.0, 1.0) * w;
        return SizedBox(height: 18, child: Stack(children: [
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: p.track, borderRadius: BorderRadius.circular(99)))),
          Positioned(left: x(lo), width: math.max(2, x(hi) - x(lo)), top: 0, bottom: 0, child: DecoratedBox(decoration: BoxDecoration(color: p.muted.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(99)))),
          AnimatedPositioned(duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic, left: 0, width: math.max(6, x(value)), top: 4, bottom: 4, child: DecoratedBox(decoration: BoxDecoration(color: zone == 'Óptimo' ? p.ink : p.accent, borderRadius: BorderRadius.circular(99)))),
        ]));
      })),
      SizedBox(width: 58, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(n1(value, value < 10 ? 1 : 0), style: T.b(context, 13)), Text(zone, style: T.muted(context, 10.5))])),
    ]));
  }
}

// ── Gráficas compactas (estilo de la versión anterior: sin ejes, de borde a borde) ──

/// Área suave sin ejes que ocupa todo el ancho de la tarjeta.
class MiniArea extends StatelessWidget {
  final List<double> values; final double height; final double? goal;
  const MiniArea({super.key, required this.values, this.height = 90, this.goal});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    if (values.length < 2) return SizedBox(height: height);
    final all = [...values, ?goal]; final lo = all.reduce(math.min), hi = all.reduce(math.max); final pad = (hi - lo).abs() < 1e-9 ? 1.0 : (hi - lo) * 0.18;
    return SizedBox(height: height, child: LineChart(LineChartData(
      minX: 0, maxX: values.length - 1.0, minY: goal == null && lo >= 0 ? math.max(0, lo - pad * 2.5) : lo - pad, maxY: hi + pad,
      gridData: const FlGridData(show: false), borderData: FlBorderData(show: false), titlesData: const FlTitlesData(show: false),
      lineTouchData: const LineTouchData(enabled: false),
      extraLinesData: goal == null ? null : ExtraLinesData(horizontalLines: [HorizontalLine(y: goal!, color: p.muted.withValues(alpha: 0.6), strokeWidth: 1, dashArray: [4, 4])]),
      lineBarsData: [LineChartBarData(spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i])], isCurved: true, curveSmoothness: 0.35, preventCurveOverShooting: true, color: p.ink, barWidth: 2.6,
        dotData: FlDotData(show: true, checkToShowDot: (s, d) => s.x == values.length - 1, getDotPainter: (s, a, b, i) => FlDotCirclePainter(radius: 4.5, color: p.bg, strokeWidth: 3, strokeColor: p.accent)),
        belowBarData: BarAreaData(show: true, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.ink.withValues(alpha: 0.22), p.ink.withValues(alpha: 0.0)])))],
    ), duration: const Duration(milliseconds: 600)));
  }
}

/// Barras por día con el valor encima (como «Esta semana» de la versión anterior).
class DayBars extends StatelessWidget {
  final List<double> values; final List<String> labels; final int? highlight; final double height;
  const DayBars({super.key, required this.values, required this.labels, this.highlight, this.height = 104});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final maxV = values.fold(0.0, math.max);
    return SizedBox(height: height, child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [for (var i = 0; i < values.length; i++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
      if (values[i] > 0) Text('${values[i].round()}', maxLines: 1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: i == highlight ? p.text : p.muted)),
      const SizedBox(height: 4),
      TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: maxV <= 0 ? 0 : values[i] / maxV), duration: Duration(milliseconds: 500 + 40 * i), curve: Curves.easeOutCubic,
        builder: (c, f, _) => Container(height: values[i] <= 0 ? 4 : math.max(6, f * (height - 42)), decoration: BoxDecoration(color: values[i] <= 0 ? p.track : i == highlight ? p.ink : p.ink.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(values[i] <= 0 ? 3 : 10)))),
      const SizedBox(height: 6),
      Text(labels[i], style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: i == highlight ? p.text : p.dim)),
    ])))]));
  }
}

/// Anillo de progreso con el porcentaje en el centro.
class Donut extends StatelessWidget {
  final double value; final double size; final String? label;
  const Donut(this.value, {super.key, this.size = 64, this.label});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)), duration: const Duration(milliseconds: 800), curve: Curves.easeOutCubic,
      builder: (c, v, _) => SizedBox(width: size, height: size, child: CustomPaint(painter: _DonutPainter(v, p.ink, p.track), child: Center(child: Text(label ?? '${(value * 100).round()}%', style: TextStyle(fontSize: size * 0.2, fontWeight: FontWeight.w700, color: p.text))))));
  }
}
class _DonutPainter extends CustomPainter {
  final double v; final Color ink, track;
  _DonutPainter(this.v, this.ink, this.track);
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width * 0.11; final r = Rect.fromLTWH(w / 2, w / 2, s.width - w, s.height - w);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()..color = track..style = PaintingStyle.stroke..strokeWidth = w);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round);
  }
  @override
  bool shouldRepaint(covariant _DonutPainter o) => o.v != v || o.ink != ink;
}

/// Cabecera de tarjeta: icono + título en mayúsculas pequeñas, subtítulo y acción opcional (como la versión anterior).
class CardHead extends StatelessWidget {
  final IconData icon; final String title; final String? sub; final Widget? trailing;
  const CardHead(this.icon, this.title, {super.key, this.sub, this.trailing});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Icon(icon, size: 15, color: context.pal.muted), const SizedBox(width: 7), Expanded(child: Text(title, style: T.label(context))), ?trailing]),
    if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub!, style: T.muted(context, 12.5))),
  ]);
}

/// Series semanales por músculo con el rango óptimo sombreado (sustituye al mapa corporal: más legible).
class MuscleWeek extends StatelessWidget {
  final Map<String, double> sets; final ValueChanged<String>? onTap; final List<String> groups;
  const MuscleWeek({super.key, required this.sets, this.onTap, this.groups = const ['Pecho', 'Espalda', 'Hombro', 'Bíceps', 'Tríceps', 'Cuádriceps', 'Isquios', 'Glúteo', 'Gemelo', 'Abdomen']});
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final level = AppScope.of(context).profile!.level;
    final lo = switch (level.index) { 0 => 6.0, 1 => 8.0, _ => 10.0 }, hi = switch (level.index) { 0 => 14.0, 1 => 20.0, _ => 24.0 }; final max = hi * 1.3;
    return Column(children: [for (final g in groups) InkWell(onTap: onTap == null ? null : () => onTap!(g), borderRadius: BorderRadius.circular(8), child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
      SizedBox(width: 92, child: Text(g, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.text))),
      Expanded(child: LayoutBuilder(builder: (c, cs) {
        final w = cs.maxWidth; double x(double v) => (v / max).clamp(0.0, 1.0) * w; final v = sets[g] ?? 0;
        return SizedBox(height: 10, child: Stack(children: [
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(color: p.track, borderRadius: BorderRadius.circular(99)))),
          Positioned(left: x(lo), width: x(hi) - x(lo), top: 0, bottom: 0, child: DecoratedBox(decoration: BoxDecoration(color: p.edge, borderRadius: BorderRadius.circular(99)))),
          TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: x(v)), duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic,
            builder: (c, ww, _) => Positioned(left: 0, width: math.max(v > 0 ? 6 : 0, ww), top: 0, bottom: 0, child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [p.ink.withValues(alpha: 0.55), p.ink]), borderRadius: BorderRadius.circular(99))))),
        ]));
      })),
      SizedBox(width: 40, child: Text(v(sets[g] ?? 0), textAlign: TextAlign.right, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: (sets[g] ?? 0) < lo ? p.muted : p.text, fontFeatures: const [FontFeature.tabularFigures()]))),
    ])))]);
  }
  static String v(double x) => x == x.roundToDouble() ? '${x.toInt()}' : n1(x);
}
