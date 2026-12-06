// Perfil: tus datos y mancuernas, apariencia, voz y cámara, seguridad (PIN), sincronización, copias, borrado y legal.
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models.dart';
import '../../legal/legal_texts.dart';
import '../../science/splits.dart';
import '../../science/training.dart';
import '../../data/library.dart';
import '../widgets/tracking.dart';
import 'library_page.dart';
import 'equipment_page.dart';
import '../app_scope.dart';
import '../sound.dart';
import '../theme.dart';
import '../widgets/dumbbell.dart';
import '../widgets/glass.dart';
import 'camera_page.dart';
import 'legal_page.dart';
import 'lock_page.dart';
import 'shell.dart';

const appVersion = '1.0.0';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context); final p = s.profile!; final pal = context.pal;
    Widget row(IconData i, String t, {String? sub, VoidCallback? onTap, Widget? trailing, bool danger = false}) => Press(onTap: onTap, semantics: t, child: Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Row(children: [
      Icon(i, color: danger ? pal.accent : pal.text), const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: T.b(context, 15).copyWith(color: danger ? pal.accent : null)), if (sub != null) Text(sub, style: T.muted(context, 12.5))])),
      trailing ?? (onTap != null ? Icon(Icons.chevron_right_rounded, color: pal.dim) : const SizedBox()),
    ])));
    Widget group(List<Widget> rows) => Glass(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: Column(children: [for (var i = 0; i < rows.length; i++) ...[if (i > 0) Divider(height: 1, color: pal.track), rows[i]]]));
    return PageBody(children: [
      const PageHeader('Perfil'),
      const SizedBox(height: 8),
      Glass(hero: true, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileEditPage())), child: Row(children: [
        CircleAvatar(radius: 28, backgroundColor: Colors.white24, child: Text(p.name.isEmpty ? '·' : p.name.characters.first.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.name.isEmpty ? 'Tu perfil' : p.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
          Text('${p.level.label} · ${p.heightCm.round()} cm${p.weightKg != null ? ' · ${kgs(p.weightKg!)} kg' : ''}${p.age != null ? ' · ${p.age} años' : ''}', style: const TextStyle(color: Colors.white70)),
          Text('Mancuernas ${kgs(p.dbMin)}–${kgs(p.dbMax)} kg de ${kgs(p.dbIncrement)} en ${kgs(p.dbIncrement)}', style: const TextStyle(color: Colors.white60, fontSize: 12.5)),
        ])),
        const Icon(Icons.edit_outlined, color: Colors.white),
      ])),
      const SectionTitle('Apariencia y accesibilidad'),
      group([
        Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Row(children: [const Icon(Icons.dark_mode_outlined), const SizedBox(width: 14), Expanded(child: Text('Tema', style: T.b(context, 15))),
          for (final (k, l) in const [('dark', 'Oscuro'), ('light', 'Claro'), ('system', 'Auto')]) Padding(padding: const EdgeInsets.only(left: 6), child: Pill(l, selected: p.theme == k, onTap: () { p.theme = k; s.saveProfile(p); }))])),
        row(Icons.text_fields_rounded, 'Tamaño del texto', sub: 'Se respeta el tamaño de letra del sistema'),
      ]),
      const SectionTitle('Experiencia'),
      group([
        Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Row(children: [const Icon(Icons.tune_rounded), const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Modo', style: T.b(context, 15)), Text(s.pro ? 'Pro: 1RM, RIR y el porqué de cada carga' : 'Simple: solo lo esencial', style: T.muted(context, 12.5))])),
          Pill('Simple', selected: !s.pro, onTap: () => s.setPro(false)), const SizedBox(width: 6), Pill('Pro', selected: s.pro, onTap: () => s.setPro(true))])),
        row(Icons.graphic_eq_rounded, 'Sonidos', sub: 'Serie hecha, descanso, récords y final', trailing: Switch(value: s.sounds, onChanged: (v) { s.setSounds(v); if (v) Sound.play(Sfx.check); })),
      ]),
      const SectionTitle('Entrenamiento'),
      group([
        row(Icons.fitness_center_rounded, 'Mi equipo', sub: p.equipment.length >= equipmentList.length - 1 ? 'Gimnasio completo' : p.equipment.join(', '), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EquipmentPage()))),
        row(Icons.flag_outlined, 'Objetivo semanal', sub: '${p.goalPerWeek} entrenos por semana', trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(onPressed: () { p.weeklyGoal = (p.goalPerWeek - 1).clamp(1, 7); s.saveProfile(p); }, icon: const Icon(Icons.remove_circle_outline_rounded)),
          IconButton(onPressed: () { p.weeklyGoal = (p.goalPerWeek + 1).clamp(1, 7); s.saveProfile(p); }, icon: const Icon(Icons.add_circle_outline_rounded))])),
        row(Icons.emoji_events_outlined, 'Racha y logros', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AchievementsPage()))),
        row(Icons.menu_book_rounded, 'Biblioteca de ejercicios', sub: '${library.length} ejercicios', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExerciseLibraryPage()))),
      ]),
      const SectionTitle('Voz y cámara'),
      group([
        row(Icons.record_voice_over_outlined, 'Voz del entrenador', sub: 'Cuenta las reps y te avisa cuándo parar', trailing: Switch(value: p.voice, onChanged: (v) { p.voice = v; s.saveProfile(p); })),
        row(Icons.play_circle_outline_rounded, 'Probar la cámara (demo)', sub: 'Mira cómo se cuentan las repeticiones, sin cámara', onTap: () => Navigator.push(context, MaterialPageRoute(fullscreenDialog: true, builder: (_) => CameraSetPage(exercise: 'Curl inclinado con mancuernas', kg: 12, targetReps: 8, rirTarget: 1, profile: p, demo: true)))),
        row(Icons.privacy_tip_outlined, 'Uso de la cámara', sub: p.cameraAt == null ? 'Aún no la has usado' : 'Aceptado · análisis solo en el dispositivo', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LegalPage(doc: cameraConsent)))),
      ]),
      const SectionTitle('Seguridad'),
      group([
        row(Icons.pin_outlined, p.pinHash == null ? 'Crear PIN de acceso' : 'Cambiar PIN', sub: p.pinHash == null ? 'Pide un PIN al abrir la app' : 'La app se bloquea al salir', onTap: () => _setPin(context)),
        if (p.pinHash != null) row(Icons.lock_open_rounded, 'Quitar PIN', onTap: () async { if (await confirm(context, 'Quitar PIN', 'La app se abrirá sin pedir PIN.', ok: 'Quitar')) await s.setPin(null); }),
        if (p.pinHash != null) row(Icons.lock_rounded, 'Bloquear ahora', onTap: s.lock),
      ]),
      const SectionTitle('Sincronización'),
      const SyncCard(),
      const SectionTitle('Datos'),
      group([
        row(Icons.ios_share_rounded, 'Exportar copia (JSON)', sub: 'Todos tus datos en un archivo', onTap: () => _export(context)),
        row(Icons.download_rounded, 'Importar copia', sub: 'De esta app o de la versión web anterior', onTap: () => _import(context)),
        row(Icons.delete_forever_outlined, 'Borrar todos mis datos', sub: 'Perfil, entrenos y registros de este dispositivo', danger: true, onTap: () => _wipe(context)),
      ]),
      const SectionTitle('Legal'),
      group([
        for (final d in allLegal) row(Icons.description_outlined, d.title, sub: d.summary, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LegalPage(doc: d)))),
        row(Icons.code_rounded, 'Licencias de código abierto', onTap: () => showLicensePage(context: context, applicationName: 'TechLift', applicationVersion: appVersion, applicationLegalese: 'MIT · sin garantías')),
      ]),
      const SizedBox(height: 16),
      Center(child: Text('TechLift $appVersion · ${p.termsAt == null ? '' : 'términos aceptados ${dayShort(DateTime.parse(p.termsAt!).toLocal())}'}', style: T.muted(context, 12))),
    ]);
  }

  Future<void> _setPin(BuildContext context) async {
    final s = AppScope.read(context);
    final pin = await showModalBottomSheet<String>(context: context, isScrollControlled: true, builder: (c) => const _NewPin());
    if (pin != null) { await s.setPin(pin); if (context.mounted) toast(context, 'PIN guardado'); }
  }
  Future<void> _export(BuildContext context) async {
    final json = await AppScope.read(context).exportJson();
    final name = 'gymtracker-${todayKey()}.json';
    try { await SharePlus.instance.share(ShareParams(files: [XFile.fromData(utf8.encode(json), mimeType: 'application/json', name: name)], fileNameOverrides: [name])); }
    catch (_) { if (context.mounted) toast(context, 'No se pudo compartir el archivo'); }
  }
  Future<void> _import(BuildContext context) async {
    final s = AppScope.read(context);
    final r = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    if (r.isEmpty) return; final bytes = await r.first.readAsBytes();
    try { final msg = await s.importJson(utf8.decode(bytes)); if (context.mounted) toast(context, msg); } catch (e) { if (context.mounted) toast(context, 'No se pudo importar: ${'$e'.replaceFirst('FormatException: ', '')}'); }
  }
  Future<void> _wipe(BuildContext context) async {
    final s = AppScope.read(context);
    if (!await confirm(context, 'Borrar todos tus datos', 'Se borrarán tu perfil, rutinas, entrenos y registros de este dispositivo. No se puede deshacer. Exporta una copia antes si la quieres.', ok: 'Borrar todo')) return;
    if (!context.mounted) return;
    if (!await confirm(context, '¿Seguro?', 'Última confirmación: se borra todo.', ok: 'Sí, borrar')) return;
    await s.wipeAll();
  }
}

class _NewPin extends StatefulWidget {
  const _NewPin();
  @override
  State<_NewPin> createState() => _NewPinState();
}
class _NewPinState extends State<_NewPin> {
  String a = '', b = ''; bool confirmStep = false, err = false;
  @override
  Widget build(BuildContext context) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Text(confirmStep ? 'Repite el PIN' : 'Nuevo PIN de 4 cifras', style: T.h2(context)), const SizedBox(height: 6),
    Text(err ? 'No coinciden. Vuelve a empezar.' : 'Si lo olvidas, tendrás que borrar los datos de la app.', style: T.muted(context)), const SizedBox(height: 16),
    PinPad(value: confirmStep ? b : a, error: err, onChanged: (v) {
      setState(() { err = false; if (confirmStep) { b = v; } else { a = v; } });
      if (v.length == 4) Future.delayed(const Duration(milliseconds: 150), () { if (!mounted) return; if (!confirmStep) { setState(() => confirmStep = true); } else if (a == b) { Navigator.pop(context, a); } else { setState(() { err = true; a = ''; b = ''; confirmStep = false; }); } });
    }),
  ])));
}

/// Configuración de la sincronización con un repositorio privado de GitHub.
class SyncCard extends StatefulWidget {
  const SyncCard({super.key});
  @override
  State<SyncCard> createState() => _SyncCardState();
}
class _SyncCardState extends State<SyncCard> {
  bool busy = false; String? msg; bool? configured; String? last;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { final g = await AppScope.read(context).sync(); if (mounted) setState(() { configured = g.configured; last = g.lastSync; }); }
  Future<void> _sync() async {
    setState(() { busy = true; msg = null; });
    try { msg = await AppScope.read(context).syncNow(); } catch (e) { msg = '$e'.replaceFirst('Exception: ', ''); }
    await _load(); if (mounted) setState(() => busy = false);
  }
  Future<void> _configure() async {
    final g = await AppScope.read(context).sync(); if (!mounted) return;
    final owner = TextEditingController(text: g.owner ?? ''), repo = TextEditingController(text: g.name ?? 'gym-tracker-data'), token = TextEditingController();
    final ok = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (c) => SafeArea(child: Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.viewInsetsOf(c).bottom), child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Sincronizar con GitHub', style: T.h2(c)), const SizedBox(height: 6),
      Text('1. Crea un repositorio PRIVADO (p. ej., gym-tracker-data).\n2. Crea un token «fine-grained» con acceso solo a ese repositorio y permiso Contents: Read and write.\n3. Pégalo aquí. Se guarda cifrado en este dispositivo.', style: T.muted(c, 13)),
      TextButton.icon(onPressed: () => launchUrl(Uri.parse('https://github.com/settings/personal-access-tokens/new'), mode: LaunchMode.externalApplication), icon: const Icon(Icons.open_in_new_rounded, size: 18), label: const Text('Crear token en GitHub')),
      const SizedBox(height: 6),
      TextField(controller: owner, decoration: const InputDecoration(labelText: 'Usuario de GitHub')), const SizedBox(height: 10),
      TextField(controller: repo, decoration: const InputDecoration(labelText: 'Repositorio privado')), const SizedBox(height: 10),
      TextField(controller: token, obscureText: true, autocorrect: false, enableSuggestions: false, decoration: const InputDecoration(labelText: 'Token (github_pat_…)')),
      const SizedBox(height: 14), SizedBox(width: double.infinity, child: Btn('Conectar', onTap: () => Navigator.pop(c, true))),
    ])))));
    if (ok != true) return;
    setState(() { busy = true; msg = null; });
    try { await g.configure(owner: owner.text, repoName: repo.text, token: token.text); msg = await g.test(); await _sync(); } catch (e) { msg = '$e'.replaceFirst('Exception: ', ''); }
    await _load(); if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => Glass(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [const Icon(Icons.sync_rounded), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(configured == true ? 'Conectado a GitHub' : 'Sin sincronizar', style: T.b(context, 15)),
      Text(configured == true ? (last == null ? 'Nunca sincronizado' : 'Última: ${dayShort(DateTime.parse(last!).toLocal())} ${hm(DateTime.parse(last!).toLocal())}') : 'Tus datos solo están en este dispositivo', style: T.muted(context, 12.5)),
    ])), if (busy) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2))]),
    if (msg != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(msg!, style: T.muted(context, 12.5))),
    const SizedBox(height: 12),
    Row(children: [
      if (configured == true) Expanded(child: Btn('Sincronizar ahora', small: true, icon: Icons.sync_rounded, onTap: busy ? null : _sync)),
      if (configured == true) const SizedBox(width: 10),
      Expanded(child: Btn(configured == true ? 'Configurar' : 'Configurar sincronización', small: true, secondary: true, onTap: busy ? null : _configure)),
    ]),
    if (kIsWeb) Padding(padding: const EdgeInsets.only(top: 8), child: Text('En la web, el token se guarda cifrado en este navegador.', style: T.muted(context, 11.5))),
  ]));
}

/// Edición del perfil con las mismas piezas interactivas que la bienvenida.
class ProfileEditPage extends StatefulWidget {
  const ProfileEditPage({super.key});
  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}
class _ProfileEditPageState extends State<ProfileEditPage> {
  late final Profile p = Profile.fromMap(AppScope.read(context).profile!.toMap());
  late final name = TextEditingController(text: p.name);
  Widget _slider(String label, String value, double v, double min, double max, ValueChanged<double> on) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [Expanded(child: Text(label, style: T.b(context))), Text(value, style: T.big(context, 19))]),
    Slider(value: v.clamp(min, max), min: min, max: max, onChanged: (x) => setState(() => on(x))),
  ]));
  @override
  Widget build(BuildContext context) {
    final s = AppScope.read(context); const names = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    return Scaffold(body: GlassBackground(child: SafeArea(child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(8, 4, 16, 0), child: Row(children: [IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded), tooltip: 'Cerrar'), Expanded(child: Text('Editar perfil', style: T.h2(context)))])),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Nombre o apodo')), const SizedBox(height: 14),
        Row(children: [Pill('Hombre', selected: p.sex == 'h', onTap: () => setState(() => p.sex = 'h')), const SizedBox(width: 8), Pill('Mujer', selected: p.sex == 'm', onTap: () => setState(() => p.sex = 'm'))]),
        const SizedBox(height: 14),
        _slider('Año de nacimiento', '${p.birthYear ?? '—'}', (p.birthYear ?? 1998).toDouble(), 1940, DateTime.now().year - 16.0, (v) => p.birthYear = v.round()),
        _slider('Estatura', '${p.heightCm.round()} cm', p.heightCm, 140, 210, (v) => p.heightCm = v.roundToDouble()),
        _slider('Peso', '${kgs(p.weightKg ?? 75)} kg', p.weightKg ?? 75, 40, 150, (v) => p.weightKg = (v * 2).round() / 2),
        _slider('Peso objetivo', p.goalWeightKg == null ? '—' : '${kgs(p.goalWeightKg!)} kg', p.goalWeightKg ?? (p.weightKg ?? 75), 40, 150, (v) => p.goalWeightKg = (v * 2).round() / 2),
        _slider('Experiencia', '${p.trainingMonths} meses · ${p.level.label}', p.trainingMonths.toDouble(), 0, 120, (v) => p.trainingMonths = v.round()),
        _slider('Objetivo de press (barra)', '${(p.benchGoalKg ?? 100).round()} kg', p.benchGoalKg ?? 100, 40, 180, (v) => p.benchGoalKg = (v / 5).round() * 5.0),
        const SizedBox(height: 6),
        Text('Objetivo', style: T.b(context)), const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final g in const [('hipertrofia', 'Ganar músculo'), ('fuerza', 'Fuerza y músculo'), ('definicion', 'Perder grasa')]) Pill(g.$2, selected: p.goal == g.$1, onTap: () => setState(() => p.goal = g.$1))]),
        if (!splitById(p.split).everyOtherDay) ...[
          const SizedBox(height: 18), Text('Días de entreno', style: T.b(context)), const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (var d = 1; d <= 7; d++) Press(onTap: () => setState(() { if (p.days.contains(d)) { if (p.days.length > 1) p.days.remove(d); } else { p.days.add(d); p.days.sort(); } }), semantics: names[d - 1],
            child: Container(width: 40, height: 40, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: p.days.contains(d) ? context.pal.ink : context.pal.track), child: Text(names[d - 1], style: TextStyle(fontWeight: FontWeight.w700, color: p.days.contains(d) ? context.pal.onInk : context.pal.text))))]),
        ],
        const SizedBox(height: 22),
        Glass(child: DumbbellSetup(inc: p.dbIncrement, min: p.dbMin, max: p.dbMax, onChanged: (i, mn, mx) => setState(() { p.dbIncrement = i; p.dbMin = mn; p.dbMax = mx; }))),
        const SizedBox(height: 10),
        Text('El mesociclo empezó el ${s.mesoStart ?? '—'}. Bloques de ${levelRx[p.level]!.deloadEvery} semanas.', style: T.muted(context, 12)),
      ])),
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: SizedBox(width: double.infinity, child: Btn('Guardar', icon: Icons.check_rounded, onTap: () async { p.name = name.text.trim(); await s.saveProfile(p); if (context.mounted) Navigator.pop(context); }))),
    ]))));
  }
}
