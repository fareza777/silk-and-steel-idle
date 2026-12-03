import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_services.dart';
import '../../app/game_controller.dart';
import '../about/about_screen.dart';
import '../bank/bank_screen.dart';
import '../compendium/compendium_screen.dart';
import '../desk/desk_screen.dart';
import '../settings/settings_screen.dart';
import '../skills/skill_screen.dart';
import 'banner_slot.dart';
import 'cabinet_drawer.dart';
import 'ledger_bar.dart';
import 'navigation.dart';
import 'offline_report_dialog.dart';

class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});
  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeReport());
  }

  void _maybeReport() {
    final r = ref.read(gameProvider).offline;
    if (r == null || !mounted) return;
    ref.read(gameProvider.notifier).dismissOfflineReport();
    showOfflineReport(context, ref, r);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(gameProvider.select((g) => g.offline), (_, next) {
      if (next != null) _maybeReport();
    });
    ref.listen(sectionProvider, (prev, next) {
      // Interstitials only on manual moves between major pages, with cooldown.
      if (prev?.kind != next.kind &&
          (next.kind == SectionKind.bank ||
              next.kind == SectionKind.compendium)) {
        ref.read(adsProvider).maybeShowInterstitial();
      }
    });
    final section = ref.watch(sectionProvider);
    final content = ref.watch(contentProvider);
    final (title, body) = switch (section.kind) {
      SectionKind.desk => ('Workshop Desk', const DeskScreen() as Widget),
      SectionKind.skill => (
        content.skill(section.skillId!).name,
        SkillScreen(key: ValueKey(section.skillId), skillId: section.skillId!),
      ),
      SectionKind.bank => ('Bank & Bazaar', const BankScreen()),
      SectionKind.compendium => ('Compendium', const CompendiumScreen()),
      SectionKind.settings => ('Settings', const SettingsScreen()),
      SectionKind.about => ('About', const AboutScreen()),
    };
    return PopScope(
      canPop: section.kind == SectionKind.desk,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          ref
              .read(sectionProvider.notifier)
              .go(const Section(SectionKind.desk));
        }
      },
      child: Scaffold(
        appBar: LedgerBar(title: title),
        drawer: const CabinetDrawer(),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(key: ValueKey(section), child: body),
        ),
        bottomNavigationBar: const BannerSlot(),
      ),
    );
  }
}
