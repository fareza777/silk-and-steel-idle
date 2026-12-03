import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Slot 0 = current save, slot 1 = previous save (backup).
class SaveSlots extends Table {
  IntColumn get id => integer()();
  IntColumn get version => integer()();
  TextColumn get json => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [SaveSlots])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// On-device database in the app documents directory.
  factory AppDatabase.open() =>
      AppDatabase(driftDatabase(name: 'silk_and_steel'));

  @override
  int get schemaVersion => 1;
}
