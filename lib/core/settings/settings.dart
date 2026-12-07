import 'package:shared_preferences/shared_preferences.dart';

import '../theme/palettes.dart';

/// Player preferences, persisted in shared_preferences (separate from the
/// game save so a save import never changes them).
class AppSettings {
  const AppSettings({
    this.theme = kDefaultTheme,
    this.sfx = true,
    this.ambience = true,
    this.haptics = true,
    this.adsRemoved = false,
    this.onboarded = false,
    this.notifications = true,
  });

  final ThemeChoice theme;
  final bool sfx;
  final bool ambience;
  final bool haptics;
  final bool adsRemoved;
  final bool onboarded;

  /// Local reminders while the app is closed.
  final bool notifications;

  AppSettings copyWith({
    ThemeChoice? theme,
    bool? sfx,
    bool? ambience,
    bool? haptics,
    bool? adsRemoved,
    bool? onboarded,
    bool? notifications,
  }) => AppSettings(
    theme: theme ?? this.theme,
    sfx: sfx ?? this.sfx,
    ambience: ambience ?? this.ambience,
    haptics: haptics ?? this.haptics,
    adsRemoved: adsRemoved ?? this.adsRemoved,
    onboarded: onboarded ?? this.onboarded,
    notifications: notifications ?? this.notifications,
  );

  static Future<AppSettings> load(SharedPreferences p) async => AppSettings(
    theme:
        ThemeChoice.values.asNameMap()[p.getString('theme')] ?? kDefaultTheme,
    sfx: p.getBool('sfx') ?? true,
    ambience: p.getBool('ambience') ?? true,
    haptics: p.getBool('haptics') ?? true,
    adsRemoved: p.getBool('adsRemoved') ?? false,
    onboarded: p.getBool('onboarded') ?? false,
    notifications: p.getBool('notifications') ?? true,
  );

  Future<void> save(SharedPreferences p) async {
    await p.setString('theme', theme.name);
    await p.setBool('sfx', sfx);
    await p.setBool('ambience', ambience);
    await p.setBool('haptics', haptics);
    await p.setBool('adsRemoved', adsRemoved);
    await p.setBool('onboarded', onboarded);
    await p.setBool('notifications', notifications);
  }
}
