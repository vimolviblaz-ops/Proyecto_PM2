import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as path;

import 'abasto_repository.dart';

SqliteAbastoRepository crearRepositorioLocal() {
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    final base = Platform.isWindows
        ? Platform.environment['LOCALAPPDATA']
        : Platform.environment['XDG_DATA_HOME'] ??
              (Platform.environment['HOME'] == null
                  ? null
                  : path.join(
                      Platform.environment['HOME']!,
                      '.local',
                      'share',
                    ));
    final directory = Directory(
      path.join(base ?? Directory.systemTemp.path, 'AbastoZona'),
    );
    directory.createSync(recursive: true);
    return SqliteAbastoRepository(
      factory: databaseFactoryFfi,
      databasePath: path.join(directory.path, 'abasto_zona.db'),
    );
  }
  return SqliteAbastoRepository();
}
