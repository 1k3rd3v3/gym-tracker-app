// TechLift · app instalable (Android, iOS, Windows, macOS, Linux y web) con SQLite, ciencia del entrenamiento
// y visión artificial en el dispositivo.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter/foundation.dart' show kIsWeb, LicenseRegistry, LicenseEntryWithLineBreaks;
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'state/app_state.dart';
import 'ui/app_scope.dart';
import 'ui/pages/lock_page.dart';
import 'ui/pages/onboarding_page.dart';
import 'ui/pages/shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  LicenseRegistry.addLicense(() async* { yield LicenseEntryWithLineBreaks(['Plus Jakarta Sans'], await rootBundle.loadString('assets/fonts/OFL.txt')); });
  runApp(const _Boot());
}

class _Boot extends StatefulWidget {
  const _Boot();
  @override
  State<_Boot> createState() => _BootState();
}

class _BootState extends State<_Boot> {
  late Future<AppState> _f = () async {
    final s = await AppState.load();
    // Modo de ejemplo para ver la app con datos (solo web, con ?demo=1 y sin perfil creado).
    if (kIsWeb && Uri.base.queryParameters['demo'] == '1' && !s.onboarded) await s.seedDemo();
    return s;
  }();
  @override
  Widget build(BuildContext context) => FutureBuilder<AppState>(future: _f, builder: (c, s) {
    if (s.hasData) return GymApp(state: s.data!);
    return MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(Brightness.dark), home: Scaffold(body: Center(child: s.hasError
      ? Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline_rounded, size: 40), const SizedBox(height: 12),
          Text('No se pudo abrir la base de datos.\n${s.error}', textAlign: TextAlign.center), const SizedBox(height: 16),
          FilledButton(onPressed: () => setState(() => _f = AppState.load()), child: const Text('Reintentar')),
        ]))
      : const CircularProgressIndicator())));
  });
}

class GymApp extends StatelessWidget {
  final AppState state;
  const GymApp({super.key, required this.state});
  @override
  Widget build(BuildContext context) => AppScope(state: state, child: ListenableBuilder(listenable: state, builder: (context, _) => MaterialApp(
    title: 'TechLift', debugShowCheckedModeBanner: false,
    scrollBehavior: const MaterialScrollBehavior().copyWith(physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics())),
    theme: buildTheme(Brightness.light), darkTheme: buildTheme(Brightness.dark), themeMode: state.themeMode,
    locale: const Locale('es'), supportedLocales: const [Locale('es'), Locale('en')],
    localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
    home: !state.onboarded ? const OnboardingPage() : !state.unlocked ? const LockPage() : const Shell(),
  )));
}
