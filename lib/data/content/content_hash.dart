/// Fingerprint of all generated content.
///
/// Pinned so that (1) the app never re-hashes 4 MB of content at start-up and
/// (2) any change to a generator fails `game_content_test` until this value is
/// updated on purpose (`dart run tool/content_hash.dart`). Changing content
/// after release must keep every persisted id (items, recipes, zones) stable.
const String kContentHash = '24185439-14025';
