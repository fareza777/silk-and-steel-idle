import 'dart:convert';

import 'package:drift/drift.dart';

import '../../data/db/app_database.dart';
import 'save_codec.dart';

const int _currentSlot = 0;
const int _backupSlot = 1;

/// The backup slot is refreshed at most this often, so it stays a genuinely
/// older copy rather than a 30-second-old twin of the current save.
const Duration kBackupInterval = Duration(hours: 6);

/// A save read from disk, and whether the backup had to be used.
class LoadedSave {
  const LoadedSave(this.data, {required this.fromBackup});
  final Map<String, Object?> data;
  final bool fromBackup;
}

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

/// Reads and writes the player's save. Every write is atomic. A valid older
/// save is kept in a backup slot, rotated at most every [kBackupInterval],
/// and a corrupt current save is never rotated into it.
class SaveRepository {
  SaveRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  Future<void> write(Map<String, Object?> data) =>
      _writeDocument(wrapData(data, _clock()));

  Future<void> _writeDocument(
    SaveDocument doc, {
    bool forceBackup = false,
  }) async {
    final encoded = jsonEncode(doc);
    await _db.transaction(() async {
      final current = await _row(_currentSlot);
      if (current != null &&
          _decodes(current) &&
          (forceBackup || await _backupIsStale())) {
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

  Future<bool> _backupIsStale() async {
    final backup = await _row(_backupSlot);
    if (backup == null || !_decodes(backup)) return true;
    return _clock().difference(backup.updatedAt) >= kBackupInterval;
  }

  static Map<String, Object?>? _tryDecode(SaveSlot row) {
    try {
      return migrateDocument(jsonDecode(row.json))['data']!
          as Map<String, Object?>;
    } catch (_) {
      return null;
    }
  }

  static bool _decodes(SaveSlot row) => _tryDecode(row) != null;

  Future<Map<String, Object?>?> _readSlot(int id) async {
    final row = await _row(id);
    return row == null ? null : _tryDecode(row);
  }

  /// The current save, or the backup if the current one is unreadable.
  /// Null when there is no usable save at all.
  Future<LoadedSave?> load() async {
    final current = await _readSlot(_currentSlot);
    if (current != null) return LoadedSave(current, fromBackup: false);
    final backup = await _readSlot(_backupSlot);
    return backup == null ? null : LoadedSave(backup, fromBackup: true);
  }

  /// Save data with backup fallback (see [load]).
  Future<Map<String, Object?>?> read() async => (await load())?.data;

  /// The backup save, or null.
  Future<Map<String, Object?>?> readBackup() => _readSlot(_backupSlot);

  /// The current save as a portable JSON document.
  Future<String> exportJson() async {
    final row = await _row(_currentSlot);
    if (row == null) throw StateError('There is no save to export yet.');
    return row.json;
  }

  /// Replace the current save with [raw]. Invalid input leaves it untouched.
  /// The replaced save always goes to the backup slot, so an import can be
  /// undone.
  Future<ImportResult> importJson(String raw) async {
    final SaveDocument doc;
    try {
      doc = migrateDocument(jsonDecode(raw));
    } on FormatException {
      return const ImportFailure('The file is damaged or not a save file.');
    } on SaveFormatException catch (e) {
      return ImportFailure(e.reason);
    } catch (_) {
      return const ImportFailure(
        'The save could not be upgraded to this version of the game.',
      );
    }
    await _writeDocument(doc, forceBackup: true);
    return const ImportSuccess();
  }
}
