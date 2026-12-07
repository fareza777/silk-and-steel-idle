import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/audio/audio_service.dart';
import '../core/monetization/ads_service.dart';
import '../core/monetization/iap_service.dart';
import '../core/notify/notification_service.dart';
import '../core/settings/settings.dart';
import '../core/theme/palettes.dart';
import '../data/db/app_database.dart';

final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('override in main'),
);
final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('override in main'),
);
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);
final adsProvider = Provider<AdsService>((ref) => AdsService());
final audioProvider = Provider<AudioService>((ref) => AudioService());
final notificationsProvider = Provider<NotificationService>(
  (ref) => NotificationService(),
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  Future<void> update(AppSettings Function(AppSettings) f) async {
    state = f(state);
    ref.read(adsProvider).adsRemoved = state.adsRemoved;
    await ref
        .read(audioProvider)
        .apply(
          sfx: state.sfx,
          ambience: state.ambience,
          haptics: state.haptics,
        );
    await state.save(ref.read(prefsProvider));
  }

  Future<void> setTheme(ThemeChoice c) => update((s) => s.copyWith(theme: c));
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

final iapProvider = Provider<IapService>((ref) {
  final iap = IapService(
    onRemoveAdsOwned: () => ref
        .read(settingsProvider.notifier)
        .update((s) => s.copyWith(adsRemoved: true)),
  );
  ref.onDispose(iap.dispose);
  return iap;
});
