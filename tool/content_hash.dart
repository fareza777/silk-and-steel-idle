// Prints the content hash to pin in lib/data/content/content_hash.dart.
// ignore_for_file: avoid_print
import 'package:silk_and_steel/data/content/game_content.dart';

void main() => print(contentHash(buildGameContent(fresh: true)));
