import 'dart:math' as math;

/// Highest level any skill can reach.
const int kMaxSkillLevel = 160;

/// Highest mastery level for a single action or item.
const int kMaxMasteryLevel = 120;

/// Cumulative XP needed to *reach* each level, index = level.
/// Index 0 is unused; index 1 is 0 XP.
///
/// XP(L) = sum_{i=1}^{L-1} floor((i + 300 * 2^(i / 7)) / 4)
final List<int> _table = _buildTable(kMaxSkillLevel);

List<int> _buildTable(int maxLevel) {
  final table = List<int>.filled(maxLevel + 1, 0);
  var total = 0;
  for (var level = 2; level <= maxLevel; level++) {
    final i = level - 1;
    total += ((i + 300 * math.pow(2, i / 7)) / 4).floor();
    table[level] = total;
  }
  return List.unmodifiable(table);
}

/// Total XP required to reach [level] (clamped to 1..[kMaxSkillLevel]).
int xpForLevel(int level) => _table[level.clamp(1, kMaxSkillLevel)];

/// Level reached with [xp] total experience, capped at [maxLevel].
int levelForXp(int xp, {int maxLevel = kMaxSkillLevel}) {
  final cap = maxLevel.clamp(1, kMaxSkillLevel);
  if (xp <= 0) return 1;
  if (xp >= _table[cap]) return cap;
  // Largest level whose threshold is <= xp.
  var lo = 1;
  var hi = cap;
  while (lo < hi) {
    final mid = (lo + hi + 1) >> 1;
    if (_table[mid] <= xp) {
      lo = mid;
    } else {
      hi = mid - 1;
    }
  }
  return lo;
}

/// Fraction (0..1) of the way from the current level to the next.
/// Returns 1 at the cap.
double progressToNext(int xp, {int maxLevel = kMaxSkillLevel}) {
  final level = levelForXp(xp, maxLevel: maxLevel);
  if (level >= maxLevel.clamp(1, kMaxSkillLevel)) return 1;
  final start = _table[level];
  final end = _table[level + 1];
  return ((xp - start) / (end - start)).clamp(0.0, 1.0);
}
