import 'dart:convert';

import 'package:drift/drift.dart';

import '../db/app_database.dart';
import 'content_hash.dart';
import 'game_content.dart';

const String _hashKey = 'content_hash';

/// Copies generated content into Drift for the compendium, only when it
/// changed since the last launch.
class ContentSeeder {
  ContentSeeder(this._db, this._content);
  final AppDatabase _db;
  final GameContent _content;

  /// Returns true when the tables were (re)written.
  Future<bool> ensureSeeded() async {
    const hash = kContentHash;
    if (await _db.readMeta(_hashKey) == hash) return false;
    await _db.transaction(() async {
      await _db.delete(_db.contentEntries).go();
      await _db.batch((b) {
        b.insertAll(_db.contentEntries, [
          for (final e in _content.allEntries())
            ContentEntriesCompanion.insert(
              id: e.id,
              kind: e.kind,
              name: e.name,
              tier: Value(e.tier),
              skillId: Value(e.skillId),
              realmId: Value(e.realmId),
              searchText: e.searchText,
              json: jsonEncode(e.json),
            ),
        ]);
      });
      await _db.writeMeta(_hashKey, hash);
    });
    return true;
  }
}
