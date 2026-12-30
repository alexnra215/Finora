import 'package:finora_core/finora_core.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

Future<Database> openFinoraDatabase({
  DatabaseFactory? factory,
  String? path,
}) async {
  final f = factory ?? databaseFactory;
  final dbPath = path ?? p.join(await f.getDatabasesPath(), 'finora.db');
  return f.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: schemaVersion,
      singleInstance: path == null,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _migrate(db, 0, version);
        for (final category in defaultCategories) {
          await db.insert('transaction_categories', category.toMap());
        }
      },
      onUpgrade: _migrate,
    ),
  );
}

Future<void> _migrate(Database db, int from, int to) async {
  for (var version = from + 1; version <= to; version++) {
    for (final statement in migrations[version]!) {
      await db.execute(statement);
    }
  }
}
