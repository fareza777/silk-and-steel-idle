import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/math/xp_curve.dart';
import '../../data/content/models/defs.dart';
import '../../engine/combat/battle.dart';
import '../../engine/combat/force_ops.dart';
import '../../engine/combat/force_state.dart';
import '../../engine/meta/progression.dart';
import '../common/cabinet_ui.dart';
import '../skin/stages.dart';
import '../skin/overlays.dart';
import '../skin/skin.dart';
import '../shell/top_beam.dart';

class ForceScreen extends ConsumerWidget {
  const ForceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((g) => g.state));
    final content = ref.watch(contentProvider);
    final t = Theme.of(context).textTheme;
    final cap = forceCap(s);
    final upgradable = [
      for (var i = 0; i < s.force.units.length && i < cap; i++)
        if (autoEquip(s, i, content).force.units[i].gear.toString() !=
            s.force.units[i].gear.toString())
          i,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
      children: [
        BattleStage(
          sea: false,
          title: 'Your Expedition Force',
          subtitle: 'Drilling on the field',
          players: [for (final u in s.force.units.take(4)) u.role.iconKey],
          enemies: const ['player_siege'],
          progress: .35,
          height: 210,
        ),
        const SizedBox(height: 6),
        Text(
          '${s.force.units.length} of $cap units · Grand Command ${levelForXp(s.xpOf('skill.grand_command'))}',
          style: t.titleSmall,
        ),
        if (upgradable.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: SkinPanel(
              glow: true,
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Row(
                children: [
                  const IconWell('fittings_4', size: 48),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      upgradable.length == 1
                          ? 'The bank holds better gear for your ${s.force.units[upgradable.first].role.label}.'
                          : 'The bank holds better gear for ${upgradable.length} units.',
                      style: skinBody(
                        context,
                        size: 13.5,
                        weight: FontWeight.w700,
                        color: kInk,
                      ),
                    ),
                  ),
                  SkinButton(
                    label: 'Equip',
                    style: SkinButtonStyle.verdigris,
                    height: 40,
                    onPressed: () {
                      final ctl = ref.read(gameProvider.notifier);
                      for (final i in upgradable) {
                        ctl.autoEquipUnit(i);
                      }
                      showSkinToast(
                        context,
                        'Best gear issued',
                        icon: 'fittings_4',
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        const BrassRule(label: 'Formation'),
        for (var i = 0; i < s.force.units.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Builder(
              builder: (_) {
                final u = s.force.units[i];
                final f = unitFighter(u, s, content);
                final active = i < cap;
                return LedgerCard(
                  highlight: active,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _UnitGearPage(index: i),
                    ),
                  ),
                  child: Opacity(
                    opacity: active ? 1 : .5,
                    child: Row(
                      children: [
                        BakedIcon(
                          u.role.iconKey,
                          size: 56,
                          label: u.role.label,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${u.role.label} · ${['Frontline', 'Midline', 'Backline', 'Support'][u.role.line]}',
                                style: t.titleSmall,
                              ),
                              Text(
                                'Lv ${levelForXp(s.xpOf(u.role.skillId))} · HP ${f.maxHp.round()} · ATK ${f.attack.round()} · DEF ${f.defense.round()}',
                                style: t.bodySmall,
                              ),
                              Text(
                                '${u.gear.length} of 18 slots equipped',
                                style: t.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Glyph('chevron', size: 26),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        if (s.force.units.length < cap)
          OutlinedButton.icon(
            icon: const BakedIcon('formation_standard_3', size: 28),
            label: Text('Recruit a unit (${formatQty(recruitCost(s))} silver)'),
            onPressed: s.silver >= recruitCost(s)
                ? () => _recruit(context, ref)
                : null,
          ),
        const BrassRule(label: 'Saved formations'),
        Row(
          children: [
            for (var i = 0; i < kPresetSlots; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _PresetCard(index: i),
                ),
              ),
          ],
        ),
        const BrassRule(label: 'Battle orders'),
        if (!ordersEditable(s))
          Narrative(
            'Your force follows standing orders: fire siege engines at fortifications, bandage the front line below 35%, and retreat below 15%. Tactical Battle Orders become editable when ${kLayerNames[3]} are discovered.',
            style: t.bodySmall,
          )
        else
          for (var i = 0; i < s.force.orders.length; i++)
            SwitchListTile(
              dense: true,
              title: Text(s.force.orders[i].describe()),
              value: s.force.orders[i].enabled,
              onChanged: (v) => ref
                  .read(gameProvider.notifier)
                  .setOrder(i, s.force.orders[i].copyWith(enabled: v)),
            ),
      ],
    );
  }

  Future<void> _recruit(BuildContext context, WidgetRef ref) async {
    final role = await showModalBottomSheet<UnitRole>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final r in UnitRole.values)
              ListTile(
                leading: BakedIcon(r.iconKey, size: 36, label: r.label),
                title: Text(r.label),
                onTap: () => Navigator.pop(c, r),
              ),
          ],
        ),
      ),
    );
    if (role != null) ref.read(gameProvider.notifier).recruitUnit(role);
  }
}

class _UnitGearPage extends ConsumerWidget {
  const _UnitGearPage({required this.index});
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((g) => g.state));
    final content = ref.watch(contentProvider);
    final u = s.force.units[index];
    final t = Theme.of(context).textTheme;
    final ctl = ref.read(gameProvider.notifier);
    return Scaffold(
      backgroundColor: const Color(0xFF1A0F08),
      body: CabinetBackdrop(
        child: Column(
          children: [
            TopBeam(
              title: u.role.label,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Row(
                      children: [
                        BakedIcon(
                          u.role.iconKey,
                          size: 88,
                          label: u.role.label,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButton<UnitRole>(
                            value: u.role,
                            isExpanded: true,
                            items: [
                              for (final r in UnitRole.values)
                                DropdownMenuItem(
                                  value: r,
                                  child: Text(r.label),
                                ),
                            ],
                            onChanged: (r) => ctl.setUnitRole(index, r!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      icon: const BakedIcon('fittings_4', size: 26),
                      label: const Text('Equip best from the bank'),
                      onPressed: () => ctl.autoEquipUnit(index),
                    ),
                    const BrassRule(label: 'Eighteen slots'),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      childAspectRatio: .95,
                      children: [
                        for (final slot in GearSlot.values)
                          LedgerCard(
                            // Clear the panel's corner brackets.
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 14),
                            onTap: () => _pick(context, ref, slot),
                            child: Column(
                              children: [
                                Expanded(
                                  child: u.gear[slot] == null
                                      ? Center(
                                          child: Glyph(
                                            'add',
                                            size: 38,
                                            dim: true,
                                          ),
                                        )
                                      : BakedIcon(
                                          content.item(u.gear[slot]!).iconKey,
                                          size: 58,
                                          label: content
                                              .item(u.gear[slot]!)
                                              .name,
                                        ),
                                ),
                                Text(
                                  slot.label,
                                  style: t.labelSmall,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref, GearSlot slot) async {
    final content = ref.read(contentProvider);
    final s = ref.read(gameProvider).state;
    final role = s.force.units[index].role;
    final options = [
      for (final id in s.bank.keys)
        if (fitsSlot(content.item(id), slot)) content.item(id),
    ]..sort((a, b) => itemScore(b, role).compareTo(itemScore(a, role)));
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(slot.label, style: Theme.of(c).textTheme.titleMedium),
            ),
            if (s.force.units[index].gear[slot] != null)
              ListTile(
                leading: Glyph('remove', size: 30),
                title: const Text('Unequip'),
                onTap: () => Navigator.pop(c, ''),
              ),
            if (options.isEmpty)
              const ListTile(
                title: Text('Nothing in the bank fits this slot yet.'),
              ),
            for (final item in options.take(40))
              ListTile(
                leading: BakedIcon(item.iconKey, size: 40, label: item.name),
                title: Text(item.name),
                subtitle: Text(
                  item.stats.entries
                      .map((e) => '${e.key.name} ${e.value}')
                      .join(' · '),
                ),
                trailing: Text('×${formatQty(s.qty(item.id))}'),
                onTap: () => Navigator.pop(c, item.id),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    final ctl = ref.read(gameProvider.notifier);
    if (choice.isEmpty) {
      ctl.unequipItem(index, slot);
      return;
    }
    final err = ctl.equipItem(index, slot, choice);
    if (err != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }
}

/// One saved formation: tap to load, long-press or the + to save over it.
class _PresetCard extends ConsumerWidget {
  const _PresetCard({required this.index});
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(
      gameProvider.select((g) => g.state.force.presets[index]),
    );
    final ctl = ref.read(gameProvider.notifier);
    Future<void> save() async {
      final names = ['Road patrol', 'Siege train', 'Sea escort'];
      final ok = await confirmSkin(
        context,
        title: p == null ? 'Save formation?' : 'Overwrite "${p.name}"?',
        body:
            'Saves every unit\'s role and gear and the battle orders as "${p?.name ?? names[index]}".',
        confirm: 'Save',
      );
      if (!ok) return;
      ctl.savePreset(index, p?.name ?? names[index]);
      if (context.mounted) showSkinToast(context, 'Formation saved');
    }

    return SkinNote(
      onTap: p == null
          ? save
          : () {
              final missing = ctl.loadPreset(index);
              showSkinToast(
                context,
                'Formation "${p.name}" loaded',
                body: missing == 0
                    ? null
                    : '$missing saved pieces are no longer in the bank.',
              );
            },
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      child: Column(
        children: [
          Text(
            p?.name ?? 'Empty',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: skinBody(
              context,
              size: 13,
              weight: FontWeight.w800,
              color: kInk,
            ),
          ),
          Text(
            p == null ? 'Tap to save' : '${p.roles.length} units · tap to load',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: skinBody(context, size: 11),
          ),
          if (p != null)
            IconButton(
              tooltip: 'Save over',
              visualDensity: VisualDensity.compact,
              icon: Glyph('refresh', size: 22),
              onPressed: save,
            ),
        ],
      ),
    );
  }
}
