import 'sqflite_desktop_init_stub.dart'
    if (dart.library.io) 'sqflite_desktop_init_io.dart' as sqflite_desktop_impl;

/// Call once after [WidgetsFlutterBinding.ensureInitialized] before any cached images.
Future<void> ensureSqfliteReady() => sqflite_desktop_impl.ensureSqfliteReady();
