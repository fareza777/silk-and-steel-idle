import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/save/save_codec.dart';
import 'package:silk_and_steel/core/save/save_repository.dart';
import 'package:silk_and_steel/data/db/app_database.dart';

void main() {
  late AppDatabase db;
  late SaveRepository repo;
  late DateTime now;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    now = DateTime.utc(2026, 12, 3, 12);
    repo = SaveRepository(db, clock: () => now);
  });

  Future<void> corruptCurrent() =>
      db.customStatement("UPDATE save_slots SET json = '{broken' WHERE id = 0");
  tearDown(() => db.close());

  test('read on an empty database is null', () async {
    expect(await repo.read(), isNull);
  });

  test('write then read round-trips the data', () async {
    await repo.write({
      'gold': 120,
      'skills': {'mining': 83},
    });
    final data = await repo.read();
    expect(data, {
      'gold': 120,
      'skills': {'mining': 83},
    });
  });

  test('second write keeps the first as a backup', () async {
    await repo.write({'gold': 1});
    await repo.write({'gold': 2});
    expect(await repo.read(), {'gold': 2});
    expect(await repo.readBackup(), {'gold': 1});
  });

  test('export produces a document that imports back', () async {
    await repo.write({'gold': 7});
    final raw = await repo.exportJson();
    final doc = jsonDecode(raw) as Map<String, Object?>;
    expect(doc['format'], kSaveFormat);
    expect(doc['version'], kSaveVersion);

    await repo.write({'gold': 999});
    final result = await repo.importJson(raw);
    expect(result, isA<ImportSuccess>());
    expect(await repo.read(), {'gold': 7});
  });

  group('rejects bad imports and keeps the current save', () {
    final bad = <String, String>{
      'truncated': '{',
      'array': '[]',
      'wrong format': jsonEncode({
        'format': 'other-game',
        'version': 1,
        'data': {},
      }),
      'future version': jsonEncode({
        'format': kSaveFormat,
        'version': 999,
        'data': {},
      }),
      'missing data': jsonEncode({'format': kSaveFormat, 'version': 1}),
      'empty': '',
    };
    bad.forEach((name, raw) {
      test(name, () async {
        await repo.write({'gold': 5});
        final result = await repo.importJson(raw);
        expect(result, isA<ImportFailure>());
        expect((result as ImportFailure).reason, isNotEmpty);
        expect(await repo.read(), {'gold': 5});
      });
    });
  });

  group('corrupt current save (review C1)', () {
    test('load falls back to the backup and says so', () async {
      await repo.write({'gold': 1});
      await repo.write({'gold': 2});
      await corruptCurrent();
      final loaded = await repo.load();
      expect(loaded!.data, {'gold': 1});
      expect(loaded.fromBackup, isTrue);
      expect(await repo.read(), {'gold': 1});
    });

    test('a corrupt current row is never rotated into the backup', () async {
      await repo.write({'gold': 1});
      await repo.write({'gold': 2});
      await corruptCurrent();
      // Backup is stale, so a valid current row would rotate now; a corrupt one must not.
      now = now.add(const Duration(days: 1));
      await repo.write({'gold': 1});
      expect(await repo.readBackup(), {'gold': 1});
      expect(await repo.read(), {'gold': 1});
    });

    test('load is null when both rows are unusable', () async {
      await repo.write({'gold': 1});
      await repo.write({'gold': 2});
      await db.customStatement("UPDATE save_slots SET json = 'x'");
      expect(await repo.load(), isNull);
    });
  });

  test('backup rotates at most once per backup interval', () async {
    await repo.write({'gold': 1});
    await repo.write({'gold': 2});
    expect(await repo.readBackup(), {'gold': 1});
    await repo.write({'gold': 3});
    expect(await repo.readBackup(), {'gold': 1});
    now = now.add(kBackupInterval);
    await repo.write({'gold': 4});
    expect(await repo.readBackup(), {'gold': 3});
  });

  test('import always backs up the save it replaces', () async {
    await repo.write({'gold': 1});
    await repo.write({'gold': 2});
    final raw = jsonEncode({
      'format': kSaveFormat,
      'version': 1,
      'data': {'gold': 50},
    });
    expect(await repo.importJson(raw), isA<ImportSuccess>());
    expect(await repo.read(), {'gold': 50});
    expect(await repo.readBackup(), {'gold': 2});
  });

  test(
    'a migration that throws is reported as an import failure (review M2)',
    () async {
      await repo.write({'gold': 5});
      final raw = jsonEncode({
        'format': kSaveFormat,
        'version': 0,
        'data': 'not a map',
      });
      expect(await repo.importJson(raw), isA<ImportFailure>());
      expect(await repo.read(), {'gold': 5});
    },
  );

  test('a version 0 document migrates to the current version', () {
    final migrated = migrateDocument({
      'format': kSaveFormat,
      'version': 0,
      'data': {'gold': 3},
    });
    expect(migrated['version'], kSaveVersion);
    expect((migrated['data']! as Map)['gold'], 3);
  });
}
