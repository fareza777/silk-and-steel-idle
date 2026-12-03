/// Deterministic, platform-stable random numbers.
///
/// All arithmetic is masked to 32 bits so results are identical on every
/// device. Used for content generation, combat, calendar shifts and contracts.
library;

const int _mask32 = 0xFFFFFFFF;

int _imul(int a, int b) => (a * b) & _mask32;

/// Final avalanche step (murmur3 fmix32).
int _fmix(int h) {
  var x = h & _mask32;
  x ^= x >> 16;
  x = _imul(x, 0x85ebca6b);
  x ^= x >> 13;
  x = _imul(x, 0xc2b2ae35);
  x ^= x >> 16;
  return x;
}

/// Order-sensitive 32-bit hash of integer parts (FNV-1a per byte + avalanche).
int hash32(List<int> parts) {
  var h = 0x811c9dc5;
  for (final part in parts) {
    var v = part & _mask32;
    for (var byte = 0; byte < 4; byte++) {
      h ^= v & 0xFF;
      h = _imul(h, 0x01000193);
      v >>= 8;
    }
  }
  return _fmix(h);
}

/// Hash of a string, for seeding from ids.
int hashString(String s) => hash32(s.codeUnits);

/// mulberry32 generator.
class SeededRng {
  SeededRng(int seed) : _state = seed & _mask32;

  int _state;

  int _next32() {
    _state = (_state + 0x6D2B79F5) & _mask32;
    var t = _state;
    t = _imul(t ^ (t >> 15), t | 1);
    t ^= (t + _imul(t ^ (t >> 7), t | 61)) & _mask32;
    return (t ^ (t >> 14)) & _mask32;
  }

  /// Uniform double in [0, 1).
  double nextDouble() => _next32() / 4294967296.0;

  /// Uniform int in [0, max). [max] must be positive.
  int nextInt(int max) {
    if (max <= 0) throw ArgumentError.value(max, 'max', 'must be > 0');
    return (nextDouble() * max).floor();
  }

  /// Uniform int in [min, max] inclusive.
  int range(int min, int max) => min + nextInt(max - min + 1);

  bool chance(double p) => p >= 1 || (p > 0 && nextDouble() < p);

  T pick<T>(List<T> items) => items[nextInt(items.length)];

  /// Independent child stream; does not advance this generator.
  SeededRng fork(int salt) => SeededRng(hash32([_state, salt]));
}
