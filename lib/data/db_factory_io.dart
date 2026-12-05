import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sq;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Database> openAppDatabase(String name, OpenDatabaseOptions options) async {
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    return databaseFactoryFfi.openDatabase(p.join(dir.path, name), options: options);
  }
  final f = sq.databaseFactorySqflitePlugin;
  return f.openDatabase(p.join(await f.getDatabasesPath(), name), options: options);
}
