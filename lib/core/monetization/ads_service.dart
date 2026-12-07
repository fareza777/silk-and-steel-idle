import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';

/// Thin, policy-minded wrapper around AdMob.
///
/// - Banner: shown by [BannerSlot] inside the SafeArea only.
/// - Interstitial: only through [maybeShowInterstitial] on a manual major
///   transition, after a session grace period and with a cooldown.
/// - Rewarded: only when the player taps an explicit offer.
/// - Consent: Google's User Messaging Platform runs first; no ad is requested
///   until it says ads may be requested.
class AdsService {
  AdsService({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  late final DateTime _sessionStart = _clock();
  DateTime? _lastInterstitial;
  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  bool _initialised = false;
  bool adsRemoved = false;

  /// null while consent is being gathered, then whether ads may be requested.
  final ValueNotifier<bool?> ready = ValueNotifier(null);

  /// True when the user must be able to reopen the consent choices
  /// (Settings shows "Privacy choices").
  bool privacyOptionsRequired = false;

  Future<void> init() async {
    if (_initialised) return;
    _initialised = true;
    try {
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) {
        ready.value = false;
        return;
      }
      await MobileAds.instance.initialize();
      ready.value = true;
      _loadInterstitial();
      _loadRewarded();
    } catch (e) {
      debugPrint('Ads unavailable: $e');
      ready.value = false;
    }
  }

  Future<void> _gatherConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((e) {
          if (e != null) debugPrint('Consent form: ${e.message}');
        });
        privacyOptionsRequired =
            await ConsentInformation.instance
                .getPrivacyOptionsRequirementStatus() ==
            PrivacyOptionsRequirementStatus.required;
        if (!done.isCompleted) done.complete();
      },
      (e) {
        // Offline or misconfigured: fall back to any consent from last time.
        debugPrint('Consent update failed: ${e.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  /// Reopen the consent choices (from Settings).
  Future<void> showPrivacyOptions() => ConsentForm.showPrivacyOptionsForm((e) {
    if (e != null) debugPrint('Privacy options: ${e.message}');
  });

  /// Pure policy check, unit-testable.
  bool interstitialAllowed() {
    if (adsRemoved) return false;
    final now = _clock();
    if (now.difference(_sessionStart) < kInterstitialGrace) return false;
    final last = _lastInterstitial;
    return last == null || now.difference(last) >= kInterstitialCooldown;
  }

  void maybeShowInterstitial() {
    final ad = _interstitial;
    if (ad == null || !interstitialAllowed()) return;
    _lastInterstitial = _clock();
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }

  bool get rewardedReady => _rewarded != null;

  /// Shows a rewarded ad; completes true only if the reward was earned.
  Future<bool> showRewarded() {
    final ad = _rewarded;
    if (ad == null) return Future.value(false);
    _rewarded = null;
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadRewarded();
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadRewarded();
        if (!done.isCompleted) done.complete(false);
      },
    );
    ad.show(onUserEarnedReward: (_, _) => earned = true);
    return done.future;
  }

  void _loadInterstitial() {
    InterstitialAd.load(
      adUnitId: adUnits.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (e) => debugPrint('Interstitial failed: $e'),
      ),
    );
  }

  void _loadRewarded() {
    RewardedAd.load(
      adUnitId: adUnits.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewarded = ad,
        onAdFailedToLoad: (e) => debugPrint('Rewarded failed: $e'),
      ),
    );
  }
}
