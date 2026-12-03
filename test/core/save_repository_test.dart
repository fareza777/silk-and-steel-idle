import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/save/save_codec.dart';
import 'package:silk_and_steel/core/save/save_repository.dart';
import 'package:silk_and_steel/data/db/app_database.dart';

void main() {
  late AppDatabase db;
  late SaveRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SaveRepository(db);
  });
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
