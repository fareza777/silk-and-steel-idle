import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/data/content/content_hash.dart';
import 'package:silk_and_steel/data/content/content_seeder.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/data/db/app_database.dart';

/// Words that must never appear in generated content (Salaf + Goldprint guardrails).
final _banned = RegExp(
  r'\b(magic\w*|sorcer\w*|spells?|witch\w*|wizard\w*|demons?|devils?|angels?|gods?|goddess\w*|deit(y|ies)|idols?|'
  r'shrines?|temples?|church\w*|altars?|ritual\w*|sacrific\w*|oracles?|prophec\w*|fortunes?|lucky|luck|charms?|'
  r'amulets?|talismans?|totems?|zodiac\w*|astrolog\w*|horoscopes?|curse\w*|hex\w*|runes?|enchant\w*|ghosts?|'
  r'spirits?|undead|dragons?|myth\w*|titans?|holy|blessed|divin(e|ity|ation)|souls?|saints?|halos?|tengri|gacha|lootbox\w*|'
  r'interests?|usury|loans?|jinn|djinn|genie|seers?|soothsay\w*|augur\w*|relics?|sacred|pray\w*|worship\w*|'
  r'offerings?|pilgrim\w*|statues?|effig(y|ies)|figurines?|music\w*|drums?|flutes?|lutes?|songs?|hymns?|'
  r'faces?|portraits?|dice|wager\w*|gambl\w*|lotter(y|ies))\b',
  caseSensitive: false,
);

/// The one place "loans" and "usury" appear: to say there are none.
const _allowed = {'skill.taxation'};

void main() {
  final content = buildGameContent();

  test('ids are unique across every catalog', () {
    final ids = content.allEntries().map((e) => e.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
  });

  test(
    'golden hash: generators are deterministic and changes are deliberate',
    () {
      expect(contentHash(buildGameContent(fresh: true)), kContentHash);
    },
  );

  test('no banned vocabulary anywhere in generated text', () {
    final hits = <String>[];
    for (final e in content.allEntries()) {
      final text = jsonEncode(e.json);
      if (_allowed.contains(e.id)) continue;
      final m = _banned.firstMatch(text);
      if (m != null) hits.add('${e.id}: ${m.group(0)}');
    }
    expect(hits, isEmpty);
  });

  test('an uncached full build is fast', () {
    final sw = Stopwatch()..start();
    buildGameContent(fresh: true);
    expect(sw.elapsedMilliseconds, lessThan(1500));
  });

  test(
    'every gathered resource feeds at least one recipe (mounts are gear)',
    () {
      final inputs = {
        for (final r in content.recipes) ...r.inputs.map((i) => i.itemId),
      };
      final unused = [
        for (final a in content.gatherActions)
          for (final o in a.outputs)
            if (!inputs.contains(o.itemId) &&
                content.item(o.itemId).slot == null)
              o.itemId,
      ];
      expect(unused, isEmpty);
    },
  );

  test(
    'achievement bonuses stay micro: at most +10% per bonus key in total',
    () {
      final totals = <String, double>{};
      for (final a in content.achievements) {
        totals[a.bonusKey] = (totals[a.bonusKey] ?? 0) + a.bonusValue / 100;
      }
      final worst = totals.entries.reduce((a, b) => a.value > b.value ? a : b);
      expect(
        worst.value,
        lessThanOrEqualTo(10),
        reason: '${worst.key} totals ${worst.value}%',
      );
    },
  );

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
    expect(content.zone('zone.dunes.patrol.01').realmId, 'realm.dunes');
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

    test('search treats % and _ literally', () async {
      await ContentSeeder(db, content).ensureSeeded();
      expect(await db.searchContent('_', kind: 'item'), isEmpty);
      expect(await db.searchContent('%', kind: 'item'), isEmpty);
    });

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
