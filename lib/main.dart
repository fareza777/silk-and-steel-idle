import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'app/app_services.dart';
import 'app/game_controller.dart';
import 'core/audio/audio_service.dart';
import 'core/monetization/ads_service.dart';
import 'core/notify/notification_service.dart';
import 'core/save/save_repository.dart';
import 'core/settings/settings.dart';
import 'data/content/content_seeder.dart';
import 'data/content/game_content.dart';
import 'data/db/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final content = buildGameContent();
  final db = AppDatabase.open();
  final repo = SaveRepository(db);
  final prefs = await SharedPreferences.getInstance();
  final settings = await AppSettings.load(prefs);
  final session = await loadSession(
    repo,
    content,
    DateTime.now().millisecondsSinceEpoch,
  );
  final ads = AdsService()..adsRemoved = settings.adsRemoved;
  final audio = AudioService();
  final notify = NotificationService();

  final container = ProviderContainer(
    overrides: [
      contentProvider.overrideWithValue(content),
      saveRepositoryProvider.overrideWithValue(repo),
      initialSessionProvider.overrideWithValue(session),
      databaseProvider.overrideWithValue(db),
      prefsProvider.overrideWithValue(prefs),
      initialSettingsProvider.overrideWithValue(settings),
      adsProvider.overrideWithValue(ads),
      audioProvider.overrideWithValue(audio),
      notificationsProvider.overrideWithValue(notify),
    ],
  );

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const SilkAndSteelApp(),
    ),
  );

  // Non-critical start-up work after the first frame.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(ads.init());
    unawaited(
      notify
          .init(askPermission: settings.onboarded && settings.notifications)
          .then((_) => notify.cancelAll()),
    );
    unawaited(
      audio
          .init(
            sfx: settings.sfx,
            ambience: settings.ambience,
            haptics: settings.haptics,
          )
          .then((_) => audio.setAmbience(Ambience.wind)),
    );
    unawaited(container.read(iapProvider).init());
    Timer(
      const Duration(seconds: 3),
      () => unawaited(ContentSeeder(db, content).ensureSeeded()),
    );
  });
}
