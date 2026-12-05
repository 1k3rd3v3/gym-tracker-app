// Voz del entrenador. Para que no suene robótica:
// · Elige la mejor voz en español instalada (las «mejoradas», «premium» o «naturales» primero).
// · Habla poco y con frases cortas y variadas; los números de las reps, secos y en el momento.
// · Ritmo y tono naturales en cada plataforma (las escalas de velocidad difieren entre iOS, Android y la web).
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class Coach {
  final FlutterTts _tts = FlutterTts();
  bool enabled = true, countOnly = false, _ready = false;
  String? voiceName;
  final _rnd = math.Random();
  final _lastPick = <String, int>{};

  Future<void> init() async {
    if (_ready) return;
    try {
      await _tts.setLanguage('es-ES');
      await _tts.awaitSpeakCompletion(false);
      final voices = ((await _tts.getVoices) as List?)?.cast<Map>() ?? const [];
      Map? best; var bestScore = -1;
      for (final v in voices) {
        final name = '${v['name'] ?? ''}'; final loc = '${v['locale'] ?? v['language'] ?? ''}'.toLowerCase();
        if (!loc.startsWith('es')) continue;
        var sc = 0; final n = name.toLowerCase(); final q = '${v['quality'] ?? ''}'.toLowerCase();
        if (q.contains('premium')) sc += 6; if (q.contains('enhanced')) sc += 5;
        if (n.contains('premium') || n.contains('natural') || n.contains('neural') || n.contains('online')) sc += 5;
        if (n.contains('enhanced') || n.contains('mejorad')) sc += 4;
        if (n.contains('google')) sc += 3;
        if (n.contains('mónica') || n.contains('monica') || n.contains('paulina') || n.contains('jorge') || n.contains('marisol') || n.contains('lucia') || n.contains('elvira') || n.contains('alvaro')) sc += 2;
        if (loc.contains('es-es') || loc.contains('es_es')) sc += 1;
        if ('${v['network_required']}' == '1' || '${v['network_required']}' == 'true') sc += 1; // en Android, las voces de red suelen ser más naturales
        if (sc > bestScore) { bestScore = sc; best = v; }
      }
      if (best != null) { await _tts.setVoice({'name': '${best['name']}', 'locale': '${best['locale'] ?? best['language']}'}); voiceName = '${best['name']}'; }
      // Velocidad «normal» en cada plataforma, un pelín más ágil para el gimnasio.
      final rate = kIsWeb ? 1.05 : defaultTargetPlatform == TargetPlatform.iOS ? 0.53 : 0.52;
      await _tts.setSpeechRate(rate); await _tts.setPitch(1.0); await _tts.setVolume(1.0);
      if (defaultTargetPlatform == TargetPlatform.iOS && !kIsWeb) {
        await _tts.setSharedInstance(true);
        await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [IosTextToSpeechAudioCategoryOptions.mixWithOthers, IosTextToSpeechAudioCategoryOptions.duckOthers]);
      }
      _ready = true;
    } catch (_) { _ready = false; }
  }

  Future<void> say(String text, {bool important = false}) async {
    if (!enabled || (countOnly && !important)) return;
    try { await _tts.stop(); await _tts.speak(text); } catch (_) {}
  }
  Future<void> count(int n) => say('$n', important: true);
  String pick(String key, List<String> options) {
    var i = _rnd.nextInt(options.length); if (options.length > 1 && i == _lastPick[key]) i = (i + 1) % options.length; _lastPick[key] = i; return options[i];
  }
  Future<void> ready() => say(pick('ready', ['Listo. Cuando quieras.', 'Te veo. Adelante.', 'Perfecto, empieza.']));
  Future<void> rejected(String why) => say(pick('rej', ['Esa no cuenta.', 'Esa no.', 'No la cuento.']));
  Future<void> cue(String level, String text) => say(level == 'parar' ? pick('stop', ['Para aquí.', 'Suficiente, para.', 'Ya está, para.']) : pick('near', ['Una o dos más.', 'Casi, dos más.', 'Aprieta, una más.']));
  Future<void> placing() => say(pick('place', ['Colócate en posición.', 'Vuelve a la posición.']));
  Future<void> done(int reps) => say(reps == 0 ? 'Serie terminada.' : pick('done', ['Buena serie. $reps repeticiones.', 'Hecho. $reps.', 'Muy bien, $reps repeticiones.']), important: true);
  Future<void> stop() async { try { await _tts.stop(); } catch (_) {} }
}
