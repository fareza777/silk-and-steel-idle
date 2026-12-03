// Prints catalog counts and build time: `dart run tool/content_stats.dart`.
// ignore_for_file: avoid_print
import 'package:silk_and_steel/data/content/items_catalog.dart';
import 'package:silk_and_steel/data/content/models/defs.dart';

void main() {
  final sw = Stopwatch()..start();
  final c = buildItemCatalog();
  print('built in ${sw.elapsedMilliseconds} ms');
  print('items: ${c.items.length}');
  for (final cat in ItemCategory.values) {
    print('  ${cat.name}: ${c.items.where((i) => i.category == cat).length}');
  }
  print('recipes (blueprints): ${c.recipes.length}');
  print('gather actions: ${c.gatherActions.length}');
  final sample = c.items
      .where((i) => i.tier == 11 && i.quality == Quality.fine)
      .take(6);
  for (final i in sample) {
    print('  e.g. ${i.name}  ${i.stats}  value ${i.value}');
  }
}
