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

/// Compendium copy of every generated catalog entry.
class ContentEntries extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text()();
  TextColumn get name => text()();
  IntColumn get tier => integer().nullable()();
  TextColumn get skillId => text().nullable()();
  TextColumn get realmId => text().nullable()();
  TextColumn get searchText => text()();
  TextColumn get json => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Small key/value store (content hash, flags).
class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [SaveSlots, ContentEntries, AppMeta])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// On-device database in the app documents directory.
  factory AppDatabase.open() =>
      AppDatabase(driftDatabase(name: 'silk_and_steel'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(contentEntries);
        await m.createTable(appMeta);
      }
    },
    beforeOpen: (details) async {
      await customStatement(
        'CREATE INDEX IF NOT EXISTS content_kind_idx ON content_entries (kind, tier)',
      );
    },
  );

  Future<String?> readMeta(String key) async => (await (select(
    appMeta,
  )..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeMeta(String key, String value) => into(
    appMeta,
  ).insertOnConflictUpdate(AppMetaCompanion.insert(key: key, value: value));

  /// Compendium search: every word of [query] must appear in the name.
  Future<List<ContentEntry>> searchContent(
    String query, {
    String? kind,
    int limit = 100,
  }) {
    final words = query
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty);
    final q = select(contentEntries);
    q.where((t) {
      Expression<bool> e = const Constant(true);
      for (final w in words) {
        // Escape LIKE wildcards so "_" or "%" in a query match literally.
        final lit = w
            .replaceAll('!', '!!')
            .replaceAll('%', '!%')
            .replaceAll('_', '!_');
        e = e & t.searchText.like('%$lit%', escapeChar: '!');
      }
      if (kind != null) e = e & t.kind.equals(kind);
      return e;
    });
    q
      ..orderBy([
        (t) => OrderingTerm.asc(t.tier),
        (t) => OrderingTerm.asc(t.name),
      ])
      ..limit(limit);
    return q.get();
  }
}
