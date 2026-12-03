import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/features/shell/banner_slot.dart';

void main() {
  // The banner's space is held from the first frame, so the nav above it never
  // jumps when the ad arrives (a jump under a finger causes accidental ad taps).
  test('space is reserved while the banner is pending or shown', () {
    expect(BannerSlot.reservedHeight(removed: false, failed: false), 58);
  });

  test('no space when ads are removed or the banner failed', () {
    expect(BannerSlot.reservedHeight(removed: true, failed: false), 0);
    expect(BannerSlot.reservedHeight(removed: false, failed: true), 0);
  });
}
