// Abre la base de datos SQLite en cada plataforma: nativa en Android/iOS/macOS, FFI en Windows/Linux y
// SQLite compilado a WebAssembly en el navegador (los datos quedan en el propio dispositivo).
export 'db_factory_io.dart' if (dart.library.js_interop) 'db_factory_web.dart';
