import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../app/app_services.dart';
import '../../core/monetization/ad_config.dart';

/// Bottom banner, always inside the SafeArea so it never covers the system
/// navigation buttons. Collapses to nothing when ads are removed or fail.
class BannerSlot extends ConsumerStatefulWidget {
  const BannerSlot({super.key});

  /// Height held for the banner (50 dp ad + 8 dp padding) from the first frame,
  /// so the nav never moves when the ad arrives; zero once ads are removed or
  /// the request failed.
  static double reservedHeight({required bool removed, required bool failed}) =>
      removed || failed ? 0 : 58;
  @override
  ConsumerState<BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends ConsumerState<BannerSlot> {
  BannerAd? _ad;
  bool _loaded = false;
  bool _failed = false;

  late final ValueNotifier<bool?> _ready = ref.read(adsProvider).ready;

  @override
  void initState() {
    super.initState();
    _ready.addListener(_maybeLoad);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeLoad());
  }

  /// Request the banner only once consent allows ads.
  void _maybeLoad() {
    if (!mounted || _ad != null) return;
    if (_ready.value == false) {
      setState(() => _failed = true);
      return;
    }
    if (_ready.value == true && !ref.read(settingsProvider).adsRemoved) {
      _ad = BannerAd(
        adUnitId: adUnits.banner,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, _) {
            ad.dispose();
            if (mounted) setState(() => _failed = true);
          },
        ),
      )..load();
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ready.removeListener(_maybeLoad);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final removed = ref.watch(settingsProvider.select((s) => s.adsRemoved));
    final height = BannerSlot.reservedHeight(removed: removed, failed: _failed);
    if (height == 0) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: SizedBox(
        height: height,
        child: Center(
          child: _loaded && _ad != null
              ? SizedBox(
                  width: _ad!.size.width.toDouble(),
                  height: _ad!.size.height.toDouble(),
                  child: AdWidget(ad: _ad!),
                )
              : null,
        ),
      ),
    );
  }
}
