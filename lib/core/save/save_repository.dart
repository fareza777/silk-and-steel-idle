import 'dart:convert';

import 'package:drift/drift.dart';

import '../../data/db/app_database.dart';
import 'save_codec.dart';

const int _currentSlot = 0;
const int _backupSlot = 1;

sealed class ImportResult {
  const ImportResult();
}

class ImportSuccess extends ImportResult {
  const ImportSuccess();
}

class ImportFailure extends ImportResult {
  const ImportFailure(this.reason);
  final String reason;
}

/// Reads and writes the player's save. Every write is atomic and keeps the
/// previous save as a backup.
class SaveRepository {
  SaveRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  Future<void> write(Map<String, Object?> data) =>
      _writeDocument(wrapData(data, _clock()));

  Future<void> _writeDocument(SaveDocument doc) async {
    final encoded = jsonEncode(doc);
    await _db.transaction(() async {
      final current = await _row(_currentSlot);
      if (current != null) {
        await _db
            .into(_db.saveSlots)
            .insertOnConflictUpdate(current.copyWith(id: _backupSlot));
      }
      await _db
          .into(_db.saveSlots)
          .insertOnConflictUpdate(
            SaveSlotsCompanion.insert(
              id: const Value(_currentSlot),
              version: doc['version']! as int,
              json: encoded,
              updatedAt: _clock(),
            ),
          );
    });
  }

  Future<SaveSlot?> _row(int id) => (_db.select(
    _db.saveSlots,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Map<String, Object?>?> _readSlot(int id) async {
    final row = await _row(id);
    if (row == null) return null;
    return migrateDocument(jsonDecode(row.json))['data']!
        as Map<String, Object?>;
  }

  /// Current save data, migrated to the latest version, or null if none.
  Future<Map<String, Object?>?> read() => _readSlot(_currentSlot);

  /// The save before the most recent write, or null.
  Future<Map<String, Object?>?> readBackup() => _readSlot(_backupSlot);

  /// The current save as a portable JSON document.
  Future<String> exportJson() async {
    final row = await _row(_currentSlot);
    if (row == null) throw StateError('There is no save to export yet.');
    return row.json;
  }

  /// Replace the current save with [raw]. Invalid input leaves it untouched.
  Future<ImportResult> importJson(String raw) async {
    final SaveDocument doc;
    try {
      doc = migrateDocument(jsonDecode(raw));
    } on FormatException {
      return const ImportFailure('The file is damaged or not a save file.');
    } on SaveFormatException catch (e) {
      return ImportFailure(e.reason);
    }
    await _writeDocument(doc);
    return const ImportSuccess();
  }
}
