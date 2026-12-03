import 'dart:math' as math;

import '../data/content/game_content.dart';
import 'bonuses.dart';
import 'simulation_engine.dart';
import 'state/player_state.dart';

const int kBaseOfflineCapMs = 12 * 3600000;
const int kRewardedOfflineMs = 2 * 3600000;
const int kMaxOfflineCapMs = 24 * 3600000;

class OfflineReport {
  const OfflineReport({
    required this.elapsedMs,
    required this.clamped,
    required this.advance,
  });
  final int elapsedMs;
  final bool clamped;
  final AdvanceReport advance;

  int get simulatedMs => advance.simulatedMs;
}

class OfflineResult {
  const OfflineResult(this.state, this.report);
  final PlayerState state;
  final OfflineReport report;
}

/// Offline window: 12 h × (1 + offline.cap%) + 2 h per token, max 24 h.
int offlineCapMs(PlayerState s, BonusTable b, {int tokens = 0}) {
  final base = (kBaseOfflineCapMs * (1 + b.pct('offline.cap') / 100)).round();
  return math.min(kMaxOfflineCapMs, base + tokens * kRewardedOfflineMs);
}

/// Bring a state up to [nowMs] after the app was closed.
OfflineResult catchUp(
  PlayerState s,
  int nowMs,
  GameContent c, {
  Map<String, num> extraBonuses = const {},
}) {
  final elapsed = math.max(0, nowMs - s.lastSimMs);
  final b = BonusTable.compute(s, c, extra: extraBonuses);
  final baseCap = offlineCapMs(s, b);
  var state = s;
  var cap = baseCap;
  if (elapsed > baseCap && s.rewardedOfflineTokens > 0) {
    final needed = ((elapsed - baseCap) / kRewardedOfflineMs).ceil();
    final used = math.min(needed, s.rewardedOfflineTokens);
    cap = offlineCapMs(s, b, tokens: used);
    state = state.copyWith(
      rewardedOfflineTokens: s.rewardedOfflineTokens - used,
    );
  }
  final clamped = elapsed > cap;
  if (clamped) state = state.copyWith(lastSimMs: nowMs - cap);
  final r = advance(state, nowMs, c, extraBonuses: extraBonuses);
  return OfflineResult(
    r.state,
    OfflineReport(elapsedMs: elapsed, clamped: clamped, advance: r.report),
  );
}
