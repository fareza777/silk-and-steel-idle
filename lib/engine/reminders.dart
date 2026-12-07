/// What to remind the player of while the cabinet is closed. Pure: the
/// platform service only schedules what this plans.
library;

import 'dart:math' as math;

import '../data/content/game_content.dart';
import 'bonuses.dart';
import 'meta/economy.dart';
import 'offline.dart';
import 'simulation_engine.dart';
import 'state/player_state.dart';

class Reminder {
  const Reminder(this.id, this.atMs, this.title, this.body);
  final int id;
  final int atMs;
  final String title;
  final String body;
}

const int kReminderOfflineCap = 1;
const int kReminderSlotStopped = 2;
const int kReminderLedger = 3;

const int _stepMs = 30 * 60000;

/// Reminders for a player leaving at [nowMs].
List<Reminder> planReminders(
  PlayerState s,
  GameContent c,
  int nowMs, {
  Map<String, num> bonuses = const {},
}) {
  final out = <Reminder>[];
  final cap = offlineCapMs(
    s,
    BonusTable.compute(s, c, extra: bonuses),
    tokens: s.rewardedOfflineTokens,
  );
  final busy = s.slots.any((x) => x.isActive);
  if (busy) {
    out.add(
      Reminder(
        kReminderOfflineCap,
        nowMs + cap,
        'Your guild has stopped for the night',
        'The workshops ran ${cap ~/ 3600000} hours and now wait for you. Come back to collect and set new work.',
      ),
    );
    final stop = _firstStop(s, c, nowMs, cap, bonuses);
    if (stop != null) out.add(stop);
  }
  final now = DateTime.fromMillisecondsSinceEpoch(nowMs);
  final ledgerAt = canClaimLedger(s, now)
      ? nowMs + 4 * 3600000
      : DateTime.utc(
              now.toUtc().year,
              now.toUtc().month,
              now.toUtc().day + 1,
            ).millisecondsSinceEpoch +
            3600000;
  out.add(
    Reminder(
      kReminderLedger,
      ledgerAt,
      'The Daily Caravan Ledger is open',
      'Sign today\'s page to keep your streak and collect the day\'s silver.',
    ),
  );
  return out;
}

/// When the first busy slot would stop or finish, within the offline cap.
Reminder? _firstStop(
  PlayerState s,
  GameContent c,
  int nowMs,
  int capMs,
  Map<String, num> bonuses,
) {
  var state = s;
  final busy = {
    for (final x in s.slots)
      if (x.isActive) x.index,
  };
  for (var t = _stepMs; t < capMs; t += _stepMs) {
    state = advance(
      state,
      math.max(state.lastSimMs, nowMs) + _stepMs,
      c,
      extraBonuses: bonuses,
    ).state;
    for (final i in busy) {
      final slot = state.slots[i];
      if (slot.isActive || slot.awaitingNext) continue;
      return Reminder(
        kReminderSlotStopped,
        nowMs + t,
        slot.stopReason == null
            ? 'Workshop ${i + 1} finished its batch'
            : 'Workshop ${i + 1} has stopped',
        slot.stopReason ?? 'The bench is free for new work.',
      );
    }
  }
  return null;
}
