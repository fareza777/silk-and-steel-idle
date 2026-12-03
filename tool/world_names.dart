// Prints a sample of the generated world: `dart run tool/world_names.dart`.
// ignore_for_file: avoid_print
import 'package:silk_and_steel/data/content/combat_catalog.dart';
import 'package:silk_and_steel/data/content/world_catalog.dart';

void main() {
  for (final r in buildRealms()) {
    print(
      '${r.index}. ${r.name} (Lv ${r.minLevel}): '
      '${r.settlements.take(5).map((s) => '${s.name} [${s.kind}]').join(', ')}',
    );
  }
  final c = buildCombatCatalog();
  for (final z
      in c.zones.where((z) => z.realmId == 'realm.salt_flats').take(21)) {
    print(
      '  ${z.name} (Lv ${z.level}, ${z.type.name}, waves ${z.waves}, phases ${z.phases}) '
      'enemies: ${z.enemyIds.length} bosses: ${z.bossIds.length}',
    );
  }
  for (final e
      in c.enemies
          .where((e) => e.id.contains('salt_flats') || e.id.contains('.r03'))
          .take(12)) {
    print('  ${e.name} — ${e.rank.name} Lv ${e.level} ${e.stats}');
  }
}
