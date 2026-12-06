import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';

/// Da acceso al estado de la app desde cualquier pantalla y la redibuja cuando cambia.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext c) => c.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

String n1(num x, [int d = 1]) => x.toStringAsFixed(d).replaceAll('.', ',');
String kgs(double kg) => kg == kg.roundToDouble() ? '${kg.toInt()}' : n1(kg, kg * 4 == (kg * 4).roundToDouble() && (kg * 2) != (kg * 2).roundToDouble() ? 2 : 1);
String thousands(num x) => NumberFormat.decimalPattern('es').format(x.round());
String dayLong(DateTime d) => DateFormat("EEEE d 'de' MMMM", 'es').format(d);
String dayShort(DateTime d) => DateFormat('d MMM', 'es').format(d);
String monthYear(DateTime d) { final s = DateFormat('MMMM yyyy', 'es').format(d); return s[0].toUpperCase() + s.substring(1); }
String hm(DateTime d) => DateFormat('HH:mm').format(d);
String dur(int minutes) => minutes < 60 ? '$minutes min' : '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')}';
String cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

Future<bool> confirm(BuildContext context, String title, String body, {String ok = 'Eliminar', bool danger = true}) async =>
    await showDialog<bool>(context: context, builder: (c) => AlertDialog(title: Text(title), content: Text(body), actions: [
      TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
      TextButton(onPressed: () => Navigator.pop(c, true), child: Text(ok, style: TextStyle(fontWeight: FontWeight.w700, decoration: danger ? TextDecoration.underline : null))),
    ])) ?? false;

void toast(BuildContext context, String msg) => ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(msg)));
