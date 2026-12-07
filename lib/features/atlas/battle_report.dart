import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_controller.dart';
import '../../data/content/models/defs.dart';
import '../../engine/combat/zone_runner.dart';
import '../common/cabinet_ui.dart';
import '../skin/overlays.dart';
import '../skin/skin.dart';

/// Forecasts are exact but not free: keep one per zone for ten game seconds.
final Map<String, (int, BattleForecast)> _cache = {};

BattleForecast cachedForecast(WidgetRef ref, ZoneDef z) {
  final s = ref.read(gameProvider).state;
  final key = s.lastSimMs ~/ 10000;
  final hit = _cache[z.id];
  if (hit != null && hit.$1 == key) return hit.$2;
  final f = ref.read(gameProvider.notifier).forecast(z);
  if (_cache.length > 64) _cache.clear();
  _cache[z.id] = (key, f);
  return f;
}

/// Short verdict of the next run, e.g. "Victory · 72% HP left".
String forecastLabel(BattleForecast f) => f.run.won
    ? 'Victory · ${(f.run.hpLeft * 100).round()}% HP left'
    : f.run.retreated
    ? 'Retreat at encounter ${f.run.waveReached}'
    : 'Defeat at encounter ${f.run.waveReached}';

Color forecastColor(BuildContext context, BattleForecast f) =>
    f.run.won ? const Color(0xFF2F6B3E) : palette(context).danger;

/// The exact next run of [z], told as a battle log.
Future<void> showBattleReport(BuildContext context, WidgetRef ref, ZoneDef z) {
  final f = ref.read(gameProvider.notifier).forecast(z);
  return showSkinDialog<void>(
    context,
    title: z.name,
    icon: ref
        .read(contentProvider)
        .enemy(z.bossIds.isNotEmpty ? z.bossIds.first : z.enemyIds.first)
        .iconKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          forecastLabel(f),
          textAlign: TextAlign.center,
          style: skinBody(
            context,
            size: 15,
            weight: FontWeight.w800,
            color: forecastColor(context, f),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Force power ${f.power} · toughest encounter ${f.threat}',
          textAlign: TextAlign.center,
          style: skinBody(context, size: 13),
        ),
        if (f.run.won)
          Text(
            'Run time ${formatDuration(f.run.durationMs)} · ${formatQty(f.run.silver)} silver',
            textAlign: TextAlign.center,
            style: skinBody(context, size: 13),
          ),
        const Ornament(label: 'Battle log'),
        for (final line in f.log.take(60))
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              line,
              style: skinBody(
                context,
                size: 13,
                color: line.startsWith('Encounter') ? kInk : null,
                weight: line.startsWith('Encounter')
                    ? FontWeight.w800
                    : FontWeight.w500,
              ),
            ),
          ),
        if (f.log.length > 60)
          Text(
            '… ${f.log.length - 60} more lines',
            style: skinBody(context, size: 12),
          ),
        const SizedBox(height: 6),
        Text(
          'This is exactly how the next run will play out with your force, gear, supplies and orders as they are now.',
          textAlign: TextAlign.center,
          style: skinBody(context, size: 12),
        ),
      ],
    ),
    actions: [
      Builder(
        builder: (c) =>
            SkinButton(label: 'Close', onPressed: () => Navigator.pop(c)),
      ),
    ],
  );
}
