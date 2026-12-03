import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/calendar/game_calendar.dart';
import '../../core/math/xp_curve.dart';
import '../../core/theme/app_theme.dart';
import '../common/cabinet_ui.dart';
import '../skin/skin.dart';

/// The carved walnut beam across the top of every page.
class TopBeam extends ConsumerWidget {
  const TopBeam({super.key, required this.title, this.onBack});
  final String title;

  /// When set, the leading button goes back instead of opening the drawer.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((g) => g.state));
    final content = ref.watch(contentProvider);
    final total = content.skills.fold<int>(
      0,
      (a, k) => a + levelForXp(s.xpOf(k.id)),
    );
    final stamp = stampFor(DateTime.now());
    final active = s.slots.where((x) => x.isActive).length;
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      height: 92 + top,
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage(Kit.a('beam_top')),
          fit: BoxFit.fill,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.only(top: top + 4, left: 6, right: 14),
      child: Row(
        children: [
          Builder(
            builder: (c) => onBack != null
                ? IconButton(
                    tooltip: 'Back',
                    icon: Glyph('back', size: 34),
                    onPressed: onBack,
                  )
                : IconButton(
                    tooltip: 'Open the cabinet',
                    icon: Glyph('menu', size: 34),
                    onPressed: () => Scaffold.of(c).openDrawer(),
                  ),
          ),
          Tooltip(
            message: 'Total level',
            child: LevelBadge(total > 999 ? total ~/ 10 : total, size: 40),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: kDisplayFont,
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    color: kGold,
                    shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                  ),
                ),
                Text(
                  '${stamp.season.label} · day ${stamp.seasonDayIndex + 1}/7 · $active/${s.unlockedSlots} slots',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: kParchment,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BakedIcon('raw_highland_mining_08', size: 20),
                  const SizedBox(width: 4),
                  Text(
                    formatQty(s.silver),
                    style: const TextStyle(
                      color: kGold,
                      fontWeight: FontWeight.w900,
                      fontSize: 19,
                      shadows: [Shadow(blurRadius: 3, color: Colors.black)],
                    ),
                  ),
                ],
              ),
              const Text(
                'silver',
                style: TextStyle(color: kParchment, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
