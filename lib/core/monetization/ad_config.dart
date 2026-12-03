/// All AdMob identifiers in one place (F7 standard).
///
/// TEST ids are Google's public sample units and are safe during
/// development. Before publishing, fill in the PRODUCTION ids below, set
/// [kUseTestAds] to false, and replace the APPLICATION_ID meta-data in
/// android/app/src/main/AndroidManifest.xml.
library;

const bool kUseTestAds = true;

class AdUnits {
  const AdUnits({
    required this.banner,
    required this.interstitial,
    required this.rewarded,
  });
  final String banner;
  final String interstitial;
  final String rewarded;
}

const AdUnits kTestAdUnits = AdUnits(
  banner: 'ca-app-pub-3940256099942544/6300978111',
  interstitial: 'ca-app-pub-3940256099942544/1033173712',
  rewarded: 'ca-app-pub-3940256099942544/5224354917',
);

/// Production units — replace before release.
const AdUnits kProductionAdUnits = AdUnits(
  banner: 'ca-app-pub-XXXXXXXXXXXXXXXX/BANNER',
  interstitial: 'ca-app-pub-XXXXXXXXXXXXXXXX/INTERSTITIAL',
  rewarded: 'ca-app-pub-XXXXXXXXXXXXXXXX/REWARDED',
);

AdUnits get adUnits => kUseTestAds ? kTestAdUnits : kProductionAdUnits;

/// Interstitials only on manual major transitions, never more often than this.
const Duration kInterstitialCooldown = Duration(minutes: 4);

/// No interstitial in the first minutes of a session.
const Duration kInterstitialGrace = Duration(minutes: 3);

/// Non-consumable product id for Remove Ads (USD 4.99).
const String kRemoveAdsProductId = 'remove_ads_499';
