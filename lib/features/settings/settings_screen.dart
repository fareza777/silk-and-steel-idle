import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_services.dart';
import '../../app/game_controller.dart';
import '../../core/save/save_repository.dart';
import '../../core/theme/palettes.dart';
import '../../engine/state/player_state.dart';
import '../common/cabinet_ui.dart';
import '../skin/skin.dart';

const String kPrivacyPolicyUrl =
    'https://fareza777.github.io/silk-and-steel/privacy-policy.html';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final ctl = ref.read(settingsProvider.notifier);
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
      children: [
        const BrassRule(label: 'Theme'),
        RadioGroup<ThemeChoice>(
          groupValue: s.theme,
          onChanged: (v) => ctl.setTheme(v!),
          child: Column(
            children: [
              for (final c in ThemeChoice.values)
                RadioListTile<ThemeChoice>(
                  dense: true,
                  value: c,
                  title: Text(c.label),
                ),
            ],
          ),
        ),
        const BrassRule(label: 'Sound & touch'),
        SwitchListTile(
          dense: true,
          title: const Text('Sound effects'),
          subtitle: const Text('Anvils, looms, coins, sails — no music'),
          value: s.sfx,
          onChanged: (v) => ctl.update((x) => x.copyWith(sfx: v)),
        ),
        SwitchListTile(
          dense: true,
          title: const Text('Ambience'),
          subtitle: const Text('Wind, harbour waves, highland breeze'),
          value: s.ambience,
          onChanged: (v) => ctl.update((x) => x.copyWith(ambience: v)),
        ),
        SwitchListTile(
          dense: true,
          title: const Text('Haptics'),
          value: s.haptics,
          onChanged: (v) => ctl.update((x) => x.copyWith(haptics: v)),
        ),
        SwitchListTile(
          dense: true,
          title: const Text('Reminders'),
          subtitle: const Text(
            'A notice when a workshop stops, the offline limit is reached or the ledger opens.',
          ),
          value: s.notifications,
          onChanged: (v) async {
            await ctl.update((x) => x.copyWith(notifications: v));
            if (v) await ref.read(notificationsProvider).requestPermission();
          },
        ),
        if (ref.read(adsProvider).privacyOptionsRequired)
          ListTile(
            dense: true,
            leading: Glyph('ring', size: 30),
            title: const Text('Privacy choices'),
            subtitle: const Text('Review or change your ad consent.'),
            onTap: () => ref.read(adsProvider).showPrivacyOptions(),
          ),
        const BrassRule(label: 'Purchases'),
        ListTile(
          dense: true,
          leading: Glyph('block', size: 30),
          title: Text(
            s.adsRemoved
                ? 'Ads removed — thank you'
                : 'Remove Ads (${ref.read(iapProvider).priceLabel})',
          ),
          subtitle: const Text(
            'Removes banner and interstitial ads forever. Optional reward offers stay available.',
          ),
          onTap: s.adsRemoved
              ? null
              : () => ref.read(iapProvider).buyRemoveAds(),
        ),
        ListTile(
          dense: true,
          leading: const BakedIcon('inlaid_casket_4', size: 34),
          title: const Text('Restore purchases'),
          onTap: () async {
            await ref.read(iapProvider).restore();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Asked the Play Store to restore your purchases.',
                  ),
                ),
              );
            }
          },
        ),
        const BrassRule(label: 'Save ledger'),
        ListTile(
          dense: true,
          leading: const BakedIcon('paper_3', size: 34),
          title: const Text('Export save'),
          subtitle: const Text('A JSON backup you can keep anywhere'),
          onTap: () => _export(context, ref),
        ),
        ListTile(
          dense: true,
          leading: const BakedIcon('ledger_2', size: 34),
          title: const Text('Import save'),
          subtitle: const Text(
            'Replaces the current game; the old one is kept as a backup',
          ),
          onTap: () => _import(context, ref),
        ),
        const BrassRule(label: 'Legal'),
        ListTile(
          dense: true,
          leading: const BakedIcon('guild_seal_3', size: 34),
          title: const Text('Privacy policy'),
          onTap: () => launchUrl(
            Uri.parse(kPrivacyPolicyUrl),
            mode: LaunchMode.externalApplication,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'The game saves itself every 30 seconds and whenever you leave it.',
          style: t.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    await ref.read(gameProvider.notifier).saveNow();
    final raw = await ref.read(saveRepositoryProvider).exportJson();
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/silk_and_steel_save.json')
      ..writeAsStringSync(raw);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(f.path)], text: 'Silk & Steel save'),
    );
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = picked.isEmpty ? null : picked.first.path;
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    await ref.read(gameProvider.notifier).saveNow();
    final repo = ref.read(saveRepositoryProvider);
    final result = await repo.importJson(utf8.decode(bytes));
    if (!context.mounted) return;
    switch (result) {
      case ImportSuccess():
        final data = await repo.read();
        ref
            .read(gameProvider.notifier)
            .replaceState(
              PlayerState.fromJson(
                data ?? const {},
                nowMs: DateTime.now().millisecondsSinceEpoch,
              ),
            );
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Save imported. Your previous game is kept as a backup.',
            ),
          ),
        );
      case ImportFailure(:final reason):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(reason)));
    }
  }
}
