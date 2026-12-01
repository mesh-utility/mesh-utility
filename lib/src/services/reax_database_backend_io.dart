import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:reaxdb_dart/reaxdb_dart.dart';

import 'package:mesh_utility/src/services/mesh_database_path_io.dart';
import 'package:mesh_utility/src/services/reax_database_backend_base.dart';

/// Opens the key-value store at [path]. A database written by ReaxDB 1.x is
/// migrated to the current format first. The 1.x files are kept next to it in
/// a `.1x-backup-N` folder.
Future<SimpleReaxDB> openMeshSimpleDatabase(String path) async {
  if (await ReaxDB.inspect1x(path) != null) {
    await ReaxDB.migrateFrom1x(sourcePath: path);
  }
  return ReaxDB.simple(path);
}

Future<AppKvDatabase> openAppKvDatabase() async {
  try {
    final baseDir = await getApplicationSupportDirectory();
    final dbPath = '${baseDir.path}${Platform.pathSeparator}mesh_utility';
    rememberMeshDatabasePath(dbPath);
    final db = await openMeshSimpleDatabase(dbPath);
    return _ReaxKvDatabase(db);
  } catch (_) {
    rememberMeshDatabasePath('mesh_utility');
    final db = await openMeshSimpleDatabase('mesh_utility');
    return _ReaxKvDatabase(db);
  }
}

class _ReaxKvDatabase implements AppKvDatabase {
  _ReaxKvDatabase(this._db);

  final SimpleReaxDB _db;

  @override
  Future<dynamic> get(String key) => _db.get(key);

  @override
  Future<void> put(String key, dynamic value) => _db.put(key, value);

  @override
  Future<void> close() => _db.close();
}
