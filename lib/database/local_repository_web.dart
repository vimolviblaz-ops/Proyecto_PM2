import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'abasto_repository.dart';

AbastoRepository crearRepositorioLocal() => SqliteAbastoRepository(
  factory: databaseFactoryFfiWeb,
  databasePath: 'abasto_zona.db',
);
