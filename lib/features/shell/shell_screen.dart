import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_services.dart';
import '../../app/game_controller.dart';
import '../about/about_screen.dart';
import '../house/house_screen.dart';
import '../achievements/achievements_screen.dart';
import '../atlas/atlas_screen.dart';
import '../force/force_screen.dart';
import '../networks/networks_screen.dart';
import '../doctrine/doctrine_screen.dart';
import '../ledger/ledger_screen.dart';
import '../wonders/wonders_screen.dart';
import '../bank/bank_screen.dart';
import '../compendium/compendium_screen.dart';
import '../desk/desk_screen.dart';
import '../settings/settings_screen.dart';
import '../skills/skill_screen.dart';
import 'banner_slot.dart';
import 'cabinet_drawer.dart';
import '../skills/skills_hub_screen.dart';
import '../skin/skin.dart';
import 'bottom_nav.dart';
import 'top_beam.dart';
import 'navigation.dart';
import 'offline_report_dialog.dart';
import '../skin/overlays.dart';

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

  void _showEvents() {
    if (!mounted) return;
    var delay = 0;
    for (final e in ref.read(gameProvider.notifier).takeEvents()) {
      if (e.major) {
        showSkinDialog<void>(
          context,
          title: e.title,
          icon: 'compass_4',
          child: Text(
            e.body,
            textAlign: TextAlign.center,
            style: skinTitle(context, size: 18, color: kInkSoft),
          ),
          actions: [
            Builder(
              builder: (c) => SkinButton(
                label: 'Onward',
                onPressed: () => Navigator.pop(c),
              ),
            ),
          ],
        );
      } else {
        Future<void>.delayed(Duration(milliseconds: delay), () {
          if (mounted) {
            showSkinToast(context, e.title, body: e.body, icon: e.icon);
          }
        });
        delay += 1100;
      }
    }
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
    ref.listen(gameProvider.select((g) => g.events.length), (_, n) {
      if (n > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _showEvents());
      }
    });
    ref.listen(sectionProvider, (prev, next) {
      // Interstitials only when leaving the Atlas by hand, with cooldown.
      if (prev?.kind == SectionKind.atlas && next.kind != SectionKind.atlas) {
        ref.read(adsProvider).maybeShowInterstitial();
      }
    });
    final section = ref.watch(sectionProvider);
    final content = ref.watch(contentProvider);
    final (title, body) = switch (section.kind) {
      SectionKind.desk => ('Workshop Desk', const DeskScreen() as Widget),
      SectionKind.skills => ('Skills', const SkillsHubScreen()),
      SectionKind.skill => (
        content.skill(section.skillId!).name,
        SkillScreen(key: ValueKey(section.skillId), skillId: section.skillId!),
      ),
      SectionKind.bank => ('Bank & Bazaar', const BankScreen()),
      SectionKind.force => ('Expedition Force', const ForceScreen()),
      SectionKind.networks => ('Trade Networks', const NetworksScreen()),
      SectionKind.atlas => ('Atlas', const AtlasScreen()),
      SectionKind.ledger => ('Caravan Ledger', const LedgerScreen()),
      SectionKind.achievements => ('Achievements', const AchievementsScreen()),
      SectionKind.doctrine => ('Doctrine Web', const DoctrineScreen()),
      SectionKind.wonders => ('Grand Wonders', const WondersScreen()),
      SectionKind.compendium => ('Compendium', const CompendiumScreen()),
      SectionKind.house => ('House & Legacy', const HouseScreen()),
      SectionKind.settings => ('Settings', const SettingsScreen()),
      SectionKind.about => ('About', const AboutScreen()),
    };
    const sheets = {
      SectionKind.settings,
      SectionKind.about,
      SectionKind.compendium,
    };
    final framed = sheets.contains(section.kind)
        ? Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: SkinPanel(
              padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
              child: body,
            ),
          )
        : body;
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
        backgroundColor: const Color(0xFF1A0F08),
        drawer: const CabinetDrawer(),
        body: CabinetBackdrop(
          child: Column(
            children: [
              TopBeam(title: title),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: KeyedSubtree(key: ValueKey(section), child: framed),
                ),
              ),
              const BottomNav(),
              const ColoredBox(color: Color(0xFF120A05), child: BannerSlot()),
              ColoredBox(
                color: const Color(0xFF120A05),
                child: SizedBox(height: MediaQuery.paddingOf(context).bottom),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
