// Resultado de la serie medida con la cámara. Página completa y desplazable (la versión anterior era una hoja
// que se descolocaba): resumen, velocidad por repetición, tabla de cada rep y notas de técnica.
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import '../../vision/set_analysis.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/glass.dart';


class SetResultPage extends StatelessWidget {
  final String exercise; final double kg; final SetAnalysis analysis; final int ignored; final bool readOnly;
  const SetResultPage({super.key, required this.exercise, required this.kg, required this.analysis, this.ignored = 0, this.readOnly = false});

  @override
  Widget build(BuildContext context) {
    final a = analysis; final p = context.pal;
    return Scaffold(
      body: GlassBackground(child: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(8, 4, 16, 0), child: Row(children: [
          IconButton(onPressed: () => Navigator.of(context).pop(false), icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Volver'),
          Expanded(child: Text(exercise, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.b(context, 17))),
        ])),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Rise(child: Glass(hero: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('SERIE MEDIDA', style: T.label(context).copyWith(color: Colors.white70)),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              CountUp(a.n.toDouble(), style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w800, letterSpacing: -3, height: 1)),
              const SizedBox(width: 10),
              Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(a.n == 1 ? 'repetición' : 'repeticiones', style: const TextStyle(color: Colors.white70, fontSize: 17, fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (kg > 0) Pill('${n1(kg, kg == kg.roundToDouble() ? 0 : 1)} kg', onHero: true),
              if (a.rpe != null) Pill('RPE ≈ ${n1(a.rpe!)}', onHero: true),
              if (a.rir != null) Pill('En reserva ≈ ${a.rirLo!.round()}–${a.rirHi!.round()}', onHero: true),
              if (a.vl != null) Pill('Pérdida de velocidad ${(a.vl! * 100).round()} %', onHero: true),
              if (ignored > 0) Pill('$ignored movimientos ignorados', onHero: true),
              if (a.verification?['certeza'] != null) Pill('Certeza ${a.verification!['certeza']} %', icon: Icons.verified_rounded, onHero: true),
            ]),
            if (a.rir != null) ...[const SizedBox(height: 10), Text(a.conf >= 0.5 ? 'Estimación por la caída de velocidad entre repeticiones.' : 'Estimación orientativa: con pocas reps o velocidad estable es menos precisa.', style: const TextStyle(color: Colors.white60, fontSize: 12.5))],
          ]))),
          if (a.n > 0) ...[
            SectionTitle(a.reps.any((r) => r.mcv > 0) ? 'Velocidad por repetición' : 'Recorrido por repetición'),
            Rise(index: 1, child: Glass(padding: const EdgeInsets.fromLTRB(8, 18, 16, 8), child: SizedBox(height: 190, child: _chart(context)))),
            SectionTitle('Cada repetición'),
            Rise(index: 2, child: Glass(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), child: Column(children: [
              _row(context, const ['#', 'Recorrido', 'Bajada', 'Subida', 'm/s'], header: true),
              for (final r in a.reps) _row(context, ['${r.index}', '${(r.rom / (a.reps.first.rom == 0 ? 1 : a.reps.first.rom) * 100).round()} %', '${n1(r.ecc)} s', '${n1(r.con)} s', r.mcv > 0 ? n1(r.mcv, 2) : '—'], flags: r.flags),
            ]))),
          ],
          SectionTitle('Técnica'),
          Rise(index: 3, child: Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final n in a.notes) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.only(top: 3), child: Icon(Icons.adjust_rounded, size: 16, color: p.muted)), const SizedBox(width: 10), Expanded(child: Text(n, style: T.body(context)))])),
          ]))),
          const SizedBox(height: 8),
          Text('Velocidades estimadas con la cámara del móvil: útiles para comparar tus series entre sí, no tan exactas como un encoder.', style: T.muted(context, 12)),
        ])),
        if (!readOnly) Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: Row(children: [
          Expanded(child: Btn('Repetir', secondary: true, onTap: () => Navigator.of(context).pop(false))),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: Btn('Guardar serie', icon: Icons.check_rounded, onTap: () => Navigator.of(context).pop(true))),
        ])),
      ]))),
    );
  }

  Widget _row(BuildContext context, List<String> c, {bool header = false, List<String> flags = const []}) {
    final st = header ? T.label(context) : T.b(context, 14);
    return Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(border: header ? null : Border(top: BorderSide(color: context.pal.track))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SizedBox(width: 28, child: Text(c[0], style: st)),
          for (var i = 1; i < c.length; i++) Expanded(child: Text(c[i], textAlign: TextAlign.right, style: st)),
        ]),
        if (flags.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6, left: 28), child: Wrap(spacing: 6, runSpacing: 6, children: [for (final f in flags) Pill(f, accent: true)])),
      ]));
  }

  Widget _chart(BuildContext context) {
    final p = context.pal; final useV = analysis.reps.any((r) => r.mcv > 0);
    final vals = [for (final r in analysis.reps) useV ? r.mcv : r.rom];
    final maxV = vals.fold(0.0, (a, b) => a > b ? a : b);
    return BarChart(BarChartData(
      maxY: maxV <= 0 ? 1 : maxV * 1.2, minY: 0,
      gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: maxV <= 0 ? 0.25 : maxV / 3, getDrawingHorizontalLine: (_) => FlLine(color: p.track, strokeWidth: 1)),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(), rightTitles: const AxisTitles(),
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, interval: maxV <= 0 ? 0.25 : maxV / 3, getTitlesWidget: (v, meta) => Text(useV ? n1(v, 2) : '${v.round()}°', style: T.muted(context, 11)))),
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, meta) => Padding(padding: const EdgeInsets.only(top: 4), child: Text('${v.toInt() + 1}', style: T.muted(context, 11))))),
      ),
      barTouchData: BarTouchData(enabled: true, touchTooltipData: BarTouchTooltipData(getTooltipColor: (_) => p.ink, getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(useV ? '${n1(rod.toY, 2)} m/s' : '${rod.toY.round()}°', TextStyle(color: p.onInk, fontWeight: FontWeight.w700)))),
      barGroups: [for (var i = 0; i < vals.length; i++) BarChartGroupData(x: i, barRods: [BarChartRodData(toY: vals[i], width: vals.length > 12 ? 10 : 18, color: analysis.reps[i].flags.isEmpty ? p.ink : p.accent, borderRadius: BorderRadius.circular(6))])],
    ), duration: const Duration(milliseconds: 500));
  }
}
