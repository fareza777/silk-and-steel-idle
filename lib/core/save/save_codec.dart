/// Save document format and version migrations.
library;

const String kSaveFormat = 'silk-and-steel-save';

/// Bump when the shape of `data` changes, and add a migration below.
const int kSaveVersion = 1;

typedef SaveDocument = Map<String, Object?>;

/// Migration from version N to N+1, keyed by N.
final Map<int, SaveDocument Function(SaveDocument)> _migrations = {
  0: (doc) => {
    ...doc,
    'version': 1,
    'data': {...(doc['data']! as Map<String, Object?>)},
  },
};

SaveDocument wrapData(Map<String, Object?> data, DateTime savedAt) => {
  'format': kSaveFormat,
  'version': kSaveVersion,
  'savedAt': savedAt.toUtc().toIso8601String(),
  'data': data,
};

/// Thrown when a document cannot be used as a save.
class SaveFormatException implements Exception {
  const SaveFormatException(this.reason);
  final String reason;
  @override
  String toString() => 'SaveFormatException: $reason';
}

/// Validate [decoded] and bring it up to [kSaveVersion].
SaveDocument migrateDocument(Object? decoded) {
  if (decoded is! Map<String, Object?>) {
    throw const SaveFormatException('Not a save file.');
  }
  if (decoded['format'] != kSaveFormat) {
    throw const SaveFormatException('This file is not a Silk & Steel save.');
  }
  final version = decoded['version'];
  if (version is! int || version < 0) {
    throw const SaveFormatException('The save has no valid version.');
  }
  if (version > kSaveVersion) {
    throw const SaveFormatException(
      'This save is from a newer version of the game. Please update first.',
    );
  }
  if (decoded['data'] is! Map<String, Object?>) {
    throw const SaveFormatException('The save has no game data.');
  }
  var doc = decoded;
  for (var v = version; v < kSaveVersion; v++) {
    doc = _migrations[v]!(doc);
  }
  return doc;
}
