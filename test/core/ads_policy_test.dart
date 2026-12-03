import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/monetization/ad_config.dart';
import 'package:silk_and_steel/core/monetization/ads_service.dart';

void main() {
  test('no interstitial during the session grace period', () {
    var now = DateTime(2026, 12, 3, 10);
    final ads = AdsService(clock: () => now);
    expect(ads.interstitialAllowed(), isFalse);
    now = now.add(kInterstitialGrace);
    expect(ads.interstitialAllowed(), isTrue);
  });

  test('remove ads disables interstitials for good', () {
    var now = DateTime(2026, 12, 3, 10);
    final ads = AdsService(clock: () => now)..adsRemoved = true;
    now = now.add(const Duration(hours: 1));
    expect(ads.interstitialAllowed(), isFalse);
  });

  test('test ad units are used in development', () {
    expect(kUseTestAds, isTrue);
    expect(adUnits.banner, startsWith('ca-app-pub-3940256099942544'));
  });
}
