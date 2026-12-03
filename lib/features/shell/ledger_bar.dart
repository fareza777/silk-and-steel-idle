import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../core/calendar/game_calendar.dart';
import '../../core/theme/app_theme.dart';
import '../common/cabinet_ui.dart';

/// Top Ledger Bar: drawer, active slots, season and silver.
class LedgerBar extends ConsumerWidget implements PreferredSizeWidget {
  const LedgerBar({super.key, required this.title});
  final String title;

  @override
  Size get preferredSize => const Size.fromHeight(86);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = palette(context);
    final s = ref.watch(gameProvider.select((g) => g.state));
    final stamp = stampFor(DateTime.now());
    final active = s.slots.where((x) => x.isActive).length;
    const ink = Color(0xFFF4E9D2);
    final small = Theme.of(context).textTheme.labelMedium!.copyWith(color: ink);
    return Material(
      color: p.walnut,
      elevation: 3,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 86,
          child: Column(
            children: [
              SizedBox(
                height: 50,
                child: Row(
                  children: [
                    Builder(
                      builder: (c) => IconButton(
                        tooltip: 'Open the cabinet',
                        icon: const Icon(Icons.menu_book_rounded, color: ink),
                        onPressed: () => Scaffold.of(c).openDrawer(),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: kDisplayFont,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.toll_rounded, size: 18, color: p.brass),
                    const SizedBox(width: 4),
                    Text(
                      formatQty(s.silver),
                      style: small.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 14),
                  ],
                ),
              ),
              Container(height: 1, color: p.brass.withValues(alpha: .7)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      _Chip(
                        icon: Icons.handyman_rounded,
                        text: '$active / ${s.unlockedSlots} slots',
                        style: small,
                      ),
                      const Spacer(),
                      _Chip(
                        icon: _seasonIcon(stamp.season),
                        text:
                            '${stamp.season.label} · day ${stamp.seasonDayIndex + 1}/7',
                        style: small,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _seasonIcon(Season s) => switch (s) {
    Season.spring => Icons.local_florist_rounded,
    Season.summer => Icons.wb_sunny_rounded,
    Season.autumn => Icons.eco_rounded,
    Season.winter => Icons.ac_unit_rounded,
  };
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, required this.style});
  final IconData icon;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: palette(context).brass),
      const SizedBox(width: 5),
      Text(text, style: style),
    ],
  );
}
