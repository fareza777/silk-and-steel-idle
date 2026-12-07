import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common/cabinet_ui.dart';
import '../skin/skin.dart';
import 'navigation.dart';

const _items = [
  (SectionKind.desk, 'Desk', 'water_clock_5'),
  (SectionKind.skills, 'Skills', 'kilij_6'),
  (SectionKind.bank, 'Bank', 'storage_jar_5'),
  (SectionKind.atlas, 'Atlas', 'chart_5'),
  (SectionKind.force, 'Force', 'player_vanguard'),
];

/// Brass medallion navigation on a walnut bar.
class BottomNav extends ConsumerWidget {
  const BottomNav({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final section = ref.watch(sectionProvider);
    final current = section.kind == SectionKind.skill
        ? SectionKind.skills
        : section.kind;
    return Container(
      height: 86,
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage(Kit.a('nav_bar')),
          fit: BoxFit.fill,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          for (final (kind, label, icon) in _items)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    ref.read(sectionProvider.notifier).go(Section(kind)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedScale(
                      scale: current == kind ? 1.12 : 1,
                      duration: const Duration(milliseconds: 180),
                      child: SizedBox.square(
                        dimension: 54,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Image.asset(
                              Kit.a(
                                current == kind ? 'nav_active' : 'nav_idle',
                              ),
                            ),
                            BakedIcon(icon, size: 36),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      label,
                      style: TextStyle(
                        color: current == kind ? kGold : kParchment,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
