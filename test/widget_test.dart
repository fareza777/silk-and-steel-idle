import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:silk_and_steel/app.dart';
import 'package:silk_and_steel/app/app_services.dart';
import 'package:silk_and_steel/app/game_controller.dart';
import 'package:silk_and_steel/core/save/save_repository.dart';
import 'package:silk_and_steel/core/settings/settings.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/data/db/app_database.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';

void main() {
  testWidgets(
    'shell opens on the Workshop Desk with four free slots, and the drawer lists the pillars',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      final content = buildGameContent();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            contentProvider.overrideWithValue(content),
            saveRepositoryProvider.overrideWithValue(SaveRepository(db)),
            initialSessionProvider.overrideWithValue(
              GameSession(state: PlayerState.fresh(0)),
            ),
            databaseProvider.overrideWithValue(db),
            prefsProvider.overrideWithValue(prefs),
            initialSettingsProvider.overrideWithValue(
              const AppSettings(adsRemoved: true, onboarded: true),
            ),
          ],
          child: const SilkAndSteelApp(skipSplash: true),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Workshop Desk'), findsOneWidget);
      expect(find.textContaining('4 workshops free'), findsOneWidget);
      expect(find.text('Break ground'), findsOneWidget);

      await tester.tap(find.byTooltip('Open the cabinet'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.scrollUntilVisible(
        find.text('HARVEST'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('HARVEST'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('COMBAT'),
        120,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('COMBAT'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await db.close();
    },
  );
}
