import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'ad_config.dart';

/// Remove Ads (non-consumable, USD 4.99) with restore.
class IapService {
  IapService({required this.onRemoveAdsOwned});

  final void Function() onRemoveAdsOwned;
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  ProductDetails? product;
  String? lastError;

  Future<void> init() async {
    try {
      if (!await _iap.isAvailable()) {
        lastError = 'The Play Store is not available on this device.';
        return;
      }
      _sub = _iap.purchaseStream.listen(
        _onPurchases,
        onError: (Object e) => lastError = '$e',
      );
      final res = await _iap.queryProductDetails({kRemoveAdsProductId});
      product = res.productDetails.isEmpty ? null : res.productDetails.first;
    } catch (e) {
      lastError = '$e';
      debugPrint('IAP unavailable: $e');
    }
  }

  /// Price as the store formats it, or the standard price before the store answers.
  String get priceLabel => product?.price ?? 'USD 4.99';

  Future<bool> buyRemoveAds() async {
    final p = product;
    if (p == null) {
      lastError ??= 'Remove Ads is not available right now.';
      return false;
    }
    return _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: p),
    );
  }

  Future<void> restore() => _iap.restorePurchases();

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID == kRemoveAdsProductId &&
          (p.status == PurchaseStatus.purchased ||
              p.status == PurchaseStatus.restored)) {
        onRemoveAdsOwned();
      }
      if (p.status == PurchaseStatus.error) lastError = p.error?.message;
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
  }

  void dispose() => _sub?.cancel();
}
