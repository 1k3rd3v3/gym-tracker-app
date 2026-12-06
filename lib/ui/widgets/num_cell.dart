// Celda numérica editable en línea (como en Hevy): al tocarla se selecciona todo y aparece el teclado numérico.
// Si está vacía muestra en gris la sugerencia (tu última vez o la carga calculada).
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../theme.dart';

class NumCell extends StatefulWidget {
  final double? value; final bool decimal, done, cam; final String hint; final double max; final ValueChanged<double?> onChanged; final VoidCallback? onLongPress; final String? prefix;
  const NumCell({super.key, required this.value, required this.onChanged, this.decimal = true, this.hint = '', this.done = false, this.cam = false, this.onLongPress, this.prefix, this.max = 1000});
  @override
  State<NumCell> createState() => _NumCellState();
}

class _NumCellState extends State<NumCell> {
  late final TextEditingController _c = TextEditingController(text: _fmt(widget.value));
  final _f = FocusNode();
  static String _fmt(double? v) => v == null || v <= 0 ? '' : (v == v.roundToDouble() ? '${v.toInt()}' : v.toString().replaceAll('.', ','));
  @override
  void initState() {
    super.initState();
    _f.addListener(() { if (_f.hasFocus) { _c.selection = TextSelection(baseOffset: 0, extentOffset: _c.text.length); } else { _c.text = _fmt(widget.value); } setState(() {}); });
  }
  @override
  void didUpdateWidget(covariant NumCell old) { super.didUpdateWidget(old); if (!_f.hasFocus && old.value != widget.value) _c.text = _fmt(widget.value); }
  @override
  void dispose() { _c.dispose(); _f.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final p = context.pal; final focused = _f.hasFocus;
    return GestureDetector(onLongPress: widget.onLongPress, child: AnimatedContainer(duration: const Duration(milliseconds: 150), height: 36, margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(color: widget.done ? Colors.transparent : p.track, borderRadius: BorderRadius.circular(9), border: Border.all(color: focused ? p.ink : Colors.transparent, width: 1.2)),
      alignment: Alignment.center,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (widget.prefix != null && (widget.value ?? 0) > 0) Text(widget.prefix!, style: T.b(context, 15)),
        Flexible(child: TextField(
          controller: _c, focusNode: _f, textAlign: TextAlign.center, textAlignVertical: TextAlignVertical.center, maxLines: 1,
          keyboardType: TextInputType.numberWithOptions(decimal: widget.decimal),
          inputFormatters: [FilteringTextInputFormatter.allow(widget.decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]')), LengthLimitingTextInputFormatter(5)],
          style: TextStyle(fontSize: _c.text.length > 3 ? 13 : 15, fontWeight: FontWeight.w700, color: p.text, fontFeatures: const [FontFeature.tabularFigures()]),
          decoration: InputDecoration(isCollapsed: true, isDense: true, contentPadding: EdgeInsets.zero, filled: false, border: InputBorder.none, hintText: widget.hint, hintStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.dim)),
          onChanged: (t) {
            setState(() {});
            final v = t.trim().isEmpty ? null : double.tryParse(t.replaceAll(',', '.'));
            widget.onChanged(v == null ? null : v.clamp(0, widget.max).toDouble());
          },
          onSubmitted: (_) => FocusScope.of(context).nextFocus(),
        )),
        if (widget.cam) Padding(padding: const EdgeInsets.only(left: 2), child: Icon(Icons.videocam, size: 11, color: p.muted)),
      ])));
  }
}
