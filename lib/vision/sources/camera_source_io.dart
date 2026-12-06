// Android e iOS: cámara + ML Kit Pose Detection (BlazePose en el dispositivo, sin enviar imágenes a ningún sitio).
// Solo se procesa un fotograma a la vez: si el modelo va lento se saltan fotogramas (nunca se acumula retraso,
// que era lo que hacía que la versión anterior se trabara).
import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:material_ui/material_ui.dart';
import '../pose.dart';
import '../verify.dart';
import 'pose_source.dart';

PoseSource? createCameraSource() => (Platform.isAndroid || Platform.isIOS) ? MlKitSource() : null;
String cameraUnavailableReason() => 'La cámara con visión artificial funciona en el móvil (Android e iPhone) y en la versión web. En el ordenador puedes probar la demo.';

class MlKitSource extends PoseSource {
  CameraController? _c;
  List<CameraDescription> _cams = [];
  CameraLensDirection _dir = CameraLensDirection.front;
  final _det = PoseDetector(options: PoseDetectorOptions(mode: PoseDetectionMode.stream, model: PoseDetectionModel.base));
  final _ctrl = StreamController<PoseFrame>.broadcast();
  final _scene = StreamController<SceneSample>.broadcast();
  int _n = 0;
  bool _busy = false; final _sw = Stopwatch()..start();
  double _aspect = 0.75;
  static const _orient = {DeviceOrientation.portraitUp: 0, DeviceOrientation.landscapeLeft: 90, DeviceOrientation.portraitDown: 180, DeviceOrientation.landscapeRight: 270};

  @override Stream<PoseFrame> get frames => _ctrl.stream;
  @override Stream<SceneSample> get scene => _scene.stream;
  @override bool get mirrored => _dir == CameraLensDirection.front;
  @override bool get canFlip => _cams.length > 1;
  @override double get aspect => _aspect;
  @override String get label => 'ML Kit';

  @override
  Future<void> start() async {
    _cams = await availableCameras();
    if (_cams.isEmpty) throw Exception('No encuentro ninguna cámara.');
    final cam = _cams.firstWhere((c) => c.lensDirection == _dir, orElse: () => _cams.first); _dir = cam.lensDirection;
    final c = CameraController(cam, ResolutionPreset.medium, enableAudio: false, imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888);
    try { await c.initialize(); } on CameraException catch (e) { throw Exception(e.code == 'CameraAccessDenied' ? 'Permiso de cámara denegado. Actívalo en los ajustes del sistema.' : 'No se pudo abrir la cámara (${e.code}).'); }
    _c = c; final ps = c.value.previewSize; if (ps != null) _aspect = ps.height / ps.width;
    await c.startImageStream((img) => _onImage(img, cam));
  }

  @override
  Future<void> flip() async { await stop(); _dir = _dir == CameraLensDirection.front ? CameraLensDirection.back : CameraLensDirection.front; await start(); }

  Future<void> _onImage(CameraImage img, CameraDescription cam) async {
    if (_busy) return; _busy = true;
    try {
      final input = _input(img, cam); if (input == null) return;
      if (++_n % 15 == 0) { final g = _thumb(img, input.metadata!.rotation); if (g != null) _scene.add(SceneSample(gray: g)); }
      final poses = await _det.processImage(input);
      if (poses.isEmpty) { _ctrl.add(PoseFrame(_sw.elapsedMicroseconds / 1e6, List.filled(33, const Lm(0, 0, 0, 0)), _aspect)); return; }
      final rot = input.metadata!.rotation; final swap = rot == InputImageRotation.rotation90deg || rot == InputImageRotation.rotation270deg;
      final w = Platform.isIOS ? img.width.toDouble() : (swap ? img.height.toDouble() : img.width.toDouble());
      final h = Platform.isIOS ? img.height.toDouble() : (swap ? img.width.toDouble() : img.height.toDouble());
      _aspect = w / h;
      final lms = poses.first.landmarks;
      final out = [for (final t in PoseLandmarkType.values) () { final p = lms[t]; if (p == null) return const Lm(0, 0, 0, 0); var x = p.x / w; if (mirrored) x = 1 - x; return Lm(x, p.y / h, p.z / w, p.likelihood); }()];
      _ctrl.add(PoseFrame(_sw.elapsedMicroseconds / 1e6, out, _aspect));
    } catch (_) {
      // Un fotograma con error no debe romper la sesión.
    } finally { _busy = false; }
  }

  /// Miniatura 32×24 en grises (orientada en vertical, como la ves) para la huella del lugar.
  List<num>? _thumb(CameraImage img, InputImageRotation rot) {
    try {
      final pl = img.planes.first; final b = pl.bytes; final w = img.width, h = img.height; final bpr = pl.bytesPerRow; final bgra = Platform.isIOS;
      final out = <num>[];
      for (var gy = 0; gy < 24; gy++) {
        for (var gx = 0; gx < 32; gx++) {
          var u = (gx + 0.5) / 32, v = (gy + 0.5) / 24; if (mirrored) u = 1 - u;
          final (sx, sy) = switch (rot) { InputImageRotation.rotation90deg => (v, 1 - u), InputImageRotation.rotation270deg => (1 - v, u), InputImageRotation.rotation180deg => (1 - u, 1 - v), _ => (u, v) };
          final x = (sx * (w - 1)).round(), y = (sy * (h - 1)).round();
          if (bgra) { final i = y * bpr + x * 4; out.add(0.114 * b[i] + 0.587 * b[i + 1] + 0.299 * b[i + 2]); } else { out.add(b[y * bpr + x]); }
        }
      }
      return out;
    } catch (_) { return null; }
  }

  InputImage? _input(CameraImage image, CameraDescription cam) {
    final c = _c; if (c == null) return null;
    InputImageRotation? rotation;
    if (Platform.isIOS) { rotation = InputImageRotationValue.fromRawValue(cam.sensorOrientation); }
    else {
      var comp = _orient[c.value.deviceOrientation]; if (comp == null) return null;
      comp = cam.lensDirection == CameraLensDirection.front ? (cam.sensorOrientation + comp) % 360 : (cam.sensorOrientation - comp + 360) % 360;
      rotation = InputImageRotationValue.fromRawValue(comp);
    }
    if (rotation == null) return null;
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null || (Platform.isAndroid && format != InputImageFormat.nv21) || (Platform.isIOS && format != InputImageFormat.bgra8888)) return null;
    if (image.planes.length != 1) return null;
    final plane = image.planes.first;
    return InputImage.fromBytes(bytes: plane.bytes, metadata: InputImageMetadata(size: Size(image.width.toDouble(), image.height.toDouble()), rotation: rotation, format: format, bytesPerRow: plane.bytesPerRow));
  }

  @override
  Widget preview(BuildContext context) {
    final c = _c; if (c == null || !c.value.isInitialized) return const ColoredBox(color: Colors.black);
    final ps = c.value.previewSize ?? const Size(640, 480);
    return ClipRect(child: FittedBox(fit: BoxFit.cover, child: SizedBox(width: ps.height, height: ps.width, child: CameraPreview(c))));
  }

  @override
  Future<void> stop() async {
    final c = _c; _c = null;
    if (c != null) { try { if (c.value.isStreamingImages) await c.stopImageStream(); } catch (_) {} await c.dispose(); }
  }
}
