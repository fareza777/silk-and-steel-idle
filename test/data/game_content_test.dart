import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/content_seeder.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/data/db/app_database.dart';

/// Words that must never appear in generated content (Salaf + Goldprint guardrails).
final _banned = RegExp(
  r'\b(magic\w*|sorcer\w*|spells?|witch\w*|wizard\w*|demons?|devils?|angels?|gods?|goddess\w*|deit(y|ies)|idols?|'
  r'shrines?|temples?|church\w*|altars?|ritual\w*|sacrific\w*|oracles?|prophec\w*|fortunes?|lucky|luck|charms?|'
  r'amulets?|talismans?|totems?|zodiac\w*|astrolog\w*|horoscopes?|curse\w*|hex\w*|runes?|enchant\w*|ghosts?|'
  r'spirits?|undead|dragons?|myth\w*|titans?|holy|blessed|divine|souls?|saints?|halos?|tengri|gacha|lootbox\w*|interest)\b',
  caseSensitive: false,
);

void main() {
  final content = buildGameContent();

  test('ids are unique across every catalog', () {
    final ids = content.allEntries().map((e) => e.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
  });

  test('deterministic: same hash on every build', () {
    expect(contentHash(buildGameContent(fresh: true)), contentHash(content));
  });

  test('no banned vocabulary anywhere in generated text', () {
    final hits = <String>[];
    for (final e in content.allEntries()) {
      final text = jsonEncode(e.json);
      final m = _banned.firstMatch(text);
      if (m != null) hits.add('${e.id}: ${m.group(0)}');
    }
    expect(hits, isEmpty);
  });

  test('full build is fast', () {
    final sw = Stopwatch()..start();
    buildGameContent(fresh: true);
    expect(sw.elapsedMilliseconds, lessThan(1500));
  });

  test('exclusive resources gate their gathering actions to a realm', () {
    final a = content.gatherActions.firstWhere(
      (a) => a.outputs.first.itemId == 'item.raw.forestry.t10',
    );
    expect(a.realmId, 'realm.cedar_highlands');
    final b = content.gatherActions.firstWhere(
      (a) => a.outputs.first.itemId == 'item.raw.forestry.t01',
    );
    expect(b.realmId, isNull);
  });

  test('lookups by id', () {
    expect(content.item('item.ref.bar.t01').name, 'Copper Bar');
    expect(content.skill('skill.grand_command').name, 'Grand Command');
    expect(content.zone('zone.r01.patrol.01').realmId, 'realm.dunes');
  });

  group('seeder', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test(
      'writes every entry once, and skips when the hash is unchanged',
      () async {
        final seeder = ContentSeeder(db, content);
        expect(await seeder.ensureSeeded(), isTrue);
        final count = await db.contentEntries.count().getSingle();
        expect(count, content.allEntries().length);
        expect(await seeder.ensureSeeded(), isFalse);
      },
    );

    test('compendium search finds items by name', () async {
      await ContentSeeder(db, content).ensureSeeded();
      final rows = await db.searchContent('wootz scimitar', kind: 'item');
      expect(rows, isNotEmpty);
      expect(
        rows.every((r) => r.name.toLowerCase().contains('scimitar')),
        isTrue,
      );
    });
  });
}
