import 'package:sqlite3/sqlite3.dart';

/// Host-side sqlite3 loading for Drift / sqflite-ffi tests.
///
/// sqlite3 3.x ships its native library through the native-assets pipeline, so
/// the host VM resolves it while building the test bundle: there is no
/// `DynamicLibrary` override to install here anymore (the old `AVES_SQLITE3_DLL`
/// escape hatch belonged to the 2.x package). Open and close an in-memory
/// database so a broken asset fails here, loudly, instead of deep in a query.
void ensureSqlite3Loaded() {
  sqlite3.openInMemory().close();
}
