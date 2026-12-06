// Fuente de fotogramas de pose: la cámara real (según la plataforma) o la demo sin cámara.
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../pose.dart';
import '../verify.dart';
export 'camera_source_stub.dart' if (dart.library.js_interop) 'camera_source_web.dart' if (dart.library.io) 'camera_source_io.dart';

abstract class PoseSource {
  Stream<PoseFrame> get frames;
  /// Muestras de escena (clasificador en las manos, miniatura del fondo) si la plataforma las da.
  Stream<SceneSample> get scene => const Stream.empty();
  /// Arranca la cámara y el modelo. Lanza una excepción con un mensaje claro si algo falla.
  Future<void> start();
  Future<void> stop();
  Future<void> flip() async {}
  Widget preview(BuildContext context);
  bool get mirrored;
  bool get canFlip => false;
  /// Relación de aspecto (ancho/alto) de la imagen en vertical.
  double get aspect;
  BoxFit get fit => BoxFit.cover;
  String get label;
}
