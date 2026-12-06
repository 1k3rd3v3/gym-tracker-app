// Sonidos de TechLift: cortos, suaves y sin estridencias (sintetizados en tool/gen_sounds.py).
// Se mezclan con tu música (no la paran) y se pueden desactivar en Perfil.
import 'package:audioplayers/audioplayers.dart';

enum Sfx { tap, check, tick, restEnd, pr, start, finish }

class Sound {
  static bool enabled = true;
  static final _players = <Sfx, AudioPlayer>{};
  static bool _ready = false;
  static const _files = {Sfx.tap: 'tap.wav', Sfx.check: 'check.wav', Sfx.tick: 'tick.wav', Sfx.restEnd: 'rest_end.wav', Sfx.pr: 'pr.wav', Sfx.start: 'start.wav', Sfx.finish: 'finish.wav'};

  static Future<void> _init() async {
    if (_ready) return; _ready = true;
    try { await AudioPlayer.global.setAudioContext(AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build()); } catch (_) {}
  }

  static Future<void> play(Sfx s, {double volume = 0.7}) async {
    if (!enabled) return;
    try {
      await _init();
      final p = _players[s] ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      await p.stop();
      await p.play(AssetSource('sounds/${_files[s]}'), volume: volume);
    } catch (_) {
      // Sin audio disponible (p. ej., antes del primer toque en la web): no pasa nada.
    }
  }
}
