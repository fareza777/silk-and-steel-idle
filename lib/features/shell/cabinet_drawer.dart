import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/math/xp_curve.dart';
import '../../core/theme/app_theme.dart';
import '../../data/content/models/defs.dart';
import '../common/cabinet_ui.dart';
import '../skin/skin.dart';
import 'navigation.dart';

/// Melvor-style left drawer: the 7 pillars, then the ledger pages.
class CabinetDrawer extends ConsumerWidget {
  const CabinetDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = palette(context);
    final content = ref.watch(contentProvider);
    final state = ref.watch(gameProvider.select((g) => g.state));
    final section = ref.watch(sectionProvider);
    bool discovered(int layer) =>
        layer == 1 || state.flags.contains('layer.$layer');
    void go(Section s) {
      ref.read(sectionProvider.notifier).go(s);
      Navigator.of(context).pop();
    }

    // Explicit parchment: this context sits outside the drawer's own Theme.
    final entryStyle = Theme.of(
      context,
    ).textTheme.titleSmall!.copyWith(color: kParchment);
    Widget entry(String icon, String label, Section s) => ListTile(
      dense: true,
      leading: BakedIcon(icon, size: 34, label: label),
      title: Text(label, style: entryStyle),
      selected: section == s,
      selectedTileColor: p.brass.withValues(alpha: .15),
      onTap: () => go(s),
    );

    return Drawer(
      width: 310,
      backgroundColor: const Color(0xFF1A0F08),
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(Kit.a('drawer')),
            fit: BoxFit.cover,
          ),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(
            textTheme: Theme.of(
              context,
            ).textTheme.apply(bodyColor: kParchment, displayColor: kParchment),
            listTileTheme: const ListTileThemeData(
              textColor: kParchment,
              iconColor: kGold,
              selectedColor: kGold,
            ),
            iconTheme: const IconThemeData(color: kGold),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  color: p.walnut,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SILK & STEEL',
                        style: TextStyle(
                          fontFamily: kDisplayFont,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: p.brass,
                          letterSpacing: 2,
                        ),
                      ),
                      Text(
                        'The Cartographer\'s Cabinet',
                        style: TextStyle(
                          fontFamily: kDisplayFont,
                          fontSize: 15,
                          color: const Color(0xFFF4E9D2).withValues(alpha: .85),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      entry(
                        'water_clock_5',
                        'Workshop Desk',
                        const Section(SectionKind.desk),
                      ),
                      entry(
                        'storage_jar_5',
                        'Bank & Bazaar',
                        const Section(SectionKind.bank),
                      ),
                      entry(
                        'chart_5',
                        'Atlas',
                        const Section(SectionKind.atlas),
                      ),
                      entry(
                        'covered_wagon_3',
                        'Trade Networks',
                        const Section(SectionKind.networks),
                      ),
                      entry(
                        'player_vanguard',
                        'Expedition Force',
                        const Section(SectionKind.force),
                      ),
                      entry(
                        'ledger_4',
                        'Caravan Ledger',
                        const Section(SectionKind.ledger),
                      ),
                      entry(
                        'astrolabe_4',
                        'Doctrine Web',
                        const Section(SectionKind.doctrine),
                      ),
                      entry(
                        'mosaic_panel_4',
                        'Grand Wonders',
                        const Section(SectionKind.wonders),
                      ),
                      entry(
                        'signet_5',
                        'Achievements',
                        const Section(SectionKind.achievements),
                      ),
                      entry(
                        'guild_seal_5',
                        'House & Legacy',
                        const Section(SectionKind.house),
                      ),
                      for (final pillar in Pillar.values)
                        Theme(
                          data: Theme.of(
                            context,
                          ).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            key: PageStorageKey(pillar),
                            initiallyExpanded:
                                section.skillId != null &&
                                content.skill(section.skillId!).pillar ==
                                    pillar,
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                            title: Text(
                              pillar.shortLabel.toUpperCase(),
                              style: Theme.of(context).textTheme.labelMedium!
                                  .copyWith(
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w800,
                                    color: kGold,
                                  ),
                            ),
                            children: [
                              for (final s in content.skills.where(
                                (s) => s.pillar == pillar,
                              ))
                                if (discovered(s.layer))
                                  ListTile(
                                    dense: true,
                                    visualDensity: VisualDensity.compact,
                                    // ExpansionTile tints its children with
                                    // the scheme colour; keep them readable.
                                    textColor: kParchment,
                                    selectedColor: kGold,
                                    leading: BakedIcon(
                                      'skill_${s.id.substring(6)}',
                                      size: 30,
                                      label: s.name,
                                    ),
                                    title: Text(
                                      s.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: Text(
                                      '${levelForXp(state.xpOf(s.id))}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall!
                                          .copyWith(color: p.brassText),
                                    ),
                                    selected: section.skillId == s.id,
                                    selectedTileColor: p.brass.withValues(
                                      alpha: .15,
                                    ),
                                    onTap: () =>
                                        go(Section(SectionKind.skill, s.id)),
                                  )
                                else
                                  ListTile(
                                    dense: true,
                                    visualDensity: VisualDensity.compact,
                                    leading: const Opacity(
                                      opacity: .3,
                                      child: BakedIcon(
                                        'paper_1',
                                        size: 30,
                                        label: '?',
                                      ),
                                    ),
                                    title: Text(
                                      'Undiscovered',
                                      style: TextStyle(
                                        color: kParchment.withValues(alpha: .5),
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      const BrassRule(),
                      entry(
                        'skill_guild_archives',
                        'Compendium',
                        const Section(SectionKind.compendium),
                      ),
                      entry(
                        'quadrant_3',
                        'Settings',
                        const Section(SectionKind.settings),
                      ),
                      entry(
                        'compass_4',
                        'About',
                        const Section(SectionKind.about),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
