// «Iniciar sesión»: un PIN local opcional que protege tus datos si alguien coge tu móvil u ordenador.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../app_scope.dart';
import '../theme.dart';
import '../widgets/glass.dart';

class PinPad extends StatelessWidget {
  final int length; final String value; final ValueChanged<String> onChanged; final bool error;
  const PinPad({super.key, required this.value, required this.onChanged, this.length = 4, this.error = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget key(String k, {IconData? icon}) => Press(onTap: () { HapticFeedback.selectionClick(); if (k == '<') { if (value.isNotEmpty) onChanged(value.substring(0, value.length - 1)); } else if (value.length < 8) { onChanged(value + k); } }, semantics: icon != null ? 'Borrar' : k,
      child: Container(width: 76, height: 76, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: icon != null ? Colors.transparent : p.track), child: icon != null ? Icon(icon, color: p.text) : Text(k, style: T.big(context, 28))));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [for (var i = 0; i < length; i++) AnimatedContainer(duration: const Duration(milliseconds: 150), margin: const EdgeInsets.all(8), width: 16, height: 16, decoration: BoxDecoration(shape: BoxShape.circle, color: error ? p.accent : i < value.length ? p.ink : p.track))]),
      const SizedBox(height: 22),
      for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']]) Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(mainAxisSize: MainAxisSize.min, children: [for (final k in row) Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: key(k))])),
      Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(mainAxisSize: MainAxisSize.min, children: [const SizedBox(width: 100), key('0'), Padding(padding: const EdgeInsets.only(left: 12), child: key('<', icon: Icons.backspace_outlined))])),
    ]);
  }
}

class LockPage extends StatefulWidget {
  const LockPage({super.key});
  @override
  State<LockPage> createState() => _LockPageState();
}
class _LockPageState extends State<LockPage> {
  String pin = ''; bool err = false;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(body: GlassBackground(child: SafeArea(child: Center(child: SingleChildScrollView(child: Column(children: [
      const Icon(Icons.lock_rounded, size: 34), const SizedBox(height: 12),
      Text(s.profile?.name.isNotEmpty == true ? 'Hola, ${s.profile!.name}' : 'Gym Tracker', style: T.h1(context)), const SizedBox(height: 6),
      Text(err ? 'PIN incorrecto' : 'Introduce tu PIN', style: T.muted(context, 15)), const SizedBox(height: 26),
      PinPad(value: pin, error: err, onChanged: (v) {
        setState(() { pin = v; err = false; });
        if (v.length >= 4) { Future.delayed(const Duration(milliseconds: 120), () { if (!mounted) return; if (!s.tryUnlock(v) && v.length >= 4) { HapticFeedback.heavyImpact(); setState(() { err = true; pin = ''; }); } }); }
      }),
    ]))))));
  }
}
