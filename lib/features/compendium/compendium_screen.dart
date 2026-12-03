import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_services.dart';
import '../../app/game_controller.dart';
import '../../data/db/app_database.dart';
import '../common/cabinet_ui.dart';

/// Search every generated entry: items, enemies, zones, wonders…
class CompendiumScreen extends ConsumerStatefulWidget {
  const CompendiumScreen({super.key});
  @override
  ConsumerState<CompendiumScreen> createState() => _CompendiumScreenState();
}

class _CompendiumScreenState extends ConsumerState<CompendiumScreen> {
  String _query = '';
  String _kind = 'item';
  Future<List<ContentEntry>>? _results;

  static const _kinds = {
    'item': 'Items',
    'enemy': 'Enemies',
    'zone': 'Zones',
    'realm': 'Realms',
    'settlement': 'Places',
    'wonder': 'Wonders',
    'achievement': 'Achievements',
  };

  void _search() => setState(
    () => _results = ref
        .read(databaseProvider)
        .searchContent(_query, kind: _kind, limit: 80),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _search());
  }

  @override
  Widget build(BuildContext context) {
    final content = ref.watch(contentProvider);
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Search the compendium',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onChanged: (v) {
              _query = v;
              _search();
            },
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              for (final e in _kinds.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(e.value),
                    selected: _kind == e.key,
                    onSelected: (_) {
                      _kind = e.key;
                      _search();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<ContentEntry>>(
            future: _results,
            builder: (_, snap) {
              final rows = snap.data ?? const [];
              if (snap.connectionState == ConnectionState.waiting &&
                  rows.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (rows.isEmpty) {
                return const Center(
                  child: Text(
                    'Nothing found — the compendium may still be binding its pages.',
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                itemCount: rows.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (_, i) {
                  final r = rows[i];
                  final item = _kind == 'item'
                      ? content.itemOrNull(r.id)
                      : null;
                  return LedgerCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        if (item != null)
                          BakedIcon(item.iconKey, size: 40, label: item.name),
                        if (item != null) const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.name, style: t.titleSmall),
                              Text(
                                item?.description ?? r.kind,
                                style: t.bodySmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (r.tier != null)
                          Text('T${r.tier}', style: t.labelMedium),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
