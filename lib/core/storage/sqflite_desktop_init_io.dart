import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Windows/Linux: register FFI SQLite so [flutter_cache_manager] / sqflite work.
Future<void> ensureSqfliteReady() async {
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
}
