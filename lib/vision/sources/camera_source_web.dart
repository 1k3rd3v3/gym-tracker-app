// Web: cámara del navegador + MediaPipe Pose Landmarker en un Web Worker (web/vision/pose_bridge.js).
// Las imágenes nunca salen del navegador.
import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;
import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;
import '../pose.dart';
import '../verify.dart';
import 'pose_source.dart';

PoseSource? createCameraSource() => WebCameraSource();
String cameraUnavailableReason() => 'Tu navegador no permite usar la cámara aquí.';

@JS('gtPose')
external _GtPose? get _gtPose;
extension type _GtPose._(JSObject _) implements JSObject {
  external JSPromise<JSString> init(JSString q);
  external void start(web.HTMLVideoElement v, JSFunction cb);
  external void stop();
}

Future<void>? _loading;
Future<void> _loadBridge() => _loading ??= () async {
  if (_gtPose != null) return;
  final c = Completer<void>();
  final s = web.HTMLScriptElement()..src = 'vision/pose_bridge.js';
  s.onload = ((web.Event _) => c.complete()).toJS;
  s.onerror = ((web.Event _) => c.completeError(Exception('No se pudo cargar el módulo de visión.'))).toJS;
  web.document.head!.append(s);
  await c.future;
}();

class WebCameraSource extends PoseSource {
  static int _n = 0;
  final String _viewType = 'gt-cam-${_n++}';
  late final web.HTMLVideoElement _video;
  web.MediaStream? _stream;
  final _ctrl = StreamController<PoseFrame>.broadcast();
  final _scene = StreamController<SceneSample>.broadcast();
  bool _front = true; double _aspect = 0.75;

  WebCameraSource() {
    _video = web.HTMLVideoElement()..autoplay = true..muted = true..playsInline = true;
    _video.style..width = '100%'..height = '100%'..objectFit = 'cover'..backgroundColor = '#000';
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int id) => _video);
  }
  @override Stream<PoseFrame> get frames => _ctrl.stream;
  @override Stream<SceneSample> get scene => _scene.stream;
  @override bool get mirrored => _front;
  @override bool get canFlip => true;
  @override double get aspect => _aspect;
  @override String get label => 'MediaPipe';

  @override
  Future<void> start() async {
    final md = web.window.navigator.mediaDevices;
    try {
      _stream = await md.getUserMedia(web.MediaStreamConstraints(audio: false.toJS, video: {'facingMode': _front ? 'user' : 'environment', 'width': {'ideal': 640}, 'height': {'ideal': 480}}.jsify()!)).toDart;
    } catch (e) {
      throw Exception('No se pudo abrir la cámara. Revisa el permiso del navegador (icono del candado) y que ninguna otra app la esté usando.');
    }
    _video.srcObject = _stream;
    _video.style.transform = _front ? 'scaleX(-1)' : 'none';
    try { await _video.play().toDart.timeout(const Duration(seconds: 8)); } catch (_) { throw Exception('La cámara no envía imagen. Ciérrala en otras apps y vuelve a intentarlo.'); }
    await _loadBridge();
    final mobile = web.window.navigator.userAgent.contains(RegExp('Android|iPhone|iPad'));
    try { await _gtPose!.init((mobile ? 'lite' : 'full').toJS).toDart.timeout(const Duration(seconds: 60)); } catch (e) { throw Exception('No se pudo cargar el modelo de pose. Comprueba la conexión la primera vez.'); }
    _gtPose!.start(_video, ((JSFloat32Array? a, JSNumber ts, JSNumber ms, JSAny? extra) {
      final vw = _video.videoWidth, vh = _video.videoHeight; if (vw > 0 && vh > 0) _aspect = vw / vh;
      final t = ts.toDartDouble;
      if (extra != null) {
        try {
          final m = (extra.dartify() as Map).cast<String, dynamic>();
          final hands = [for (final h in (m['hands'] as List? ?? const [])) ((h as Map)['n'] as String, ((h['s'] as num?) ?? 0).toDouble())];
          final gray = (m['gray'] as List?)?.cast<num>();
          List<num>? g = gray;
          if (g != null && _front) { g = [for (var y = 0; y < 24; y++) for (var x = 31; x >= 0; x--) g[y * 32 + x]]; } // espejo, como la imagen
          _scene.add(SceneSample(hands: hands, gray: g));
        } catch (_) {}
      }
      if (a == null) { _ctrl.add(PoseFrame(t, List.filled(33, const Lm(0, 0, 0, 0)), _aspect)); return; }
      final d = a.toDart;
      _ctrl.add(PoseFrame(t, [for (var i = 0; i < 33; i++) Lm(_front ? 1 - d[i * 4] : d[i * 4], d[i * 4 + 1], d[i * 4 + 2], d[i * 4 + 3])], _aspect));
    }).toJS);
  }

  @override
  Future<void> flip() async { await stop(); _front = !_front; await start(); }

  @override
  Widget preview(BuildContext context) => HtmlElementView(viewType: _viewType);

  @override
  Future<void> stop() async {
    _gtPose?.stop();
    final s = _stream; _stream = null;
    if (s != null) { for (final t in s.getTracks().toDart) { t.stop(); } }
    _video.srcObject = null;
  }
}
