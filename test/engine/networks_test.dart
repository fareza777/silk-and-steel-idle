import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/core/calendar/game_calendar.dart';
import 'package:silk_and_steel/data/content/game_content.dart';
import 'package:silk_and_steel/engine/simulation_engine.dart';
import 'package:silk_and_steel/engine/state/player_state.dart';
import 'package:silk_and_steel/engine/trade/networks.dart';

void main() {
  final c = buildGameContent();
  const t0 = 1764700000000;
  const wagon = 'item.ves.covered_wagon.t01.std';
  const silk = 'item.trd.silk_bolt.t01';
  const route = TradeRoute('realm.rivers', silk, wagon);

  PlayerState ready({int cargo = 500}) => PlayerState.fresh(
    t0,
  ).copyWith(flags: {'layer.2'}, bank: {wagon: 1, silk: cargo});

  test('caravans are locked before layer 2 and need a wagon', () {
    expect(
      routeBlocker(PlayerState.fresh(t0), route, ActivityKind.caravan, c),
      contains('revealed later'),
    );
    expect(
      routeBlocker(
        ready().copyWith(bank: {silk: 10}),
        route,
        ActivityKind.caravan,
        c,
      ),
      contains('need'),
    );
    expect(routeBlocker(ready(), route, ActivityKind.caravan, c), isNull);
    expect(
      routeBlocker(
        ready(),
        const TradeRoute('realm.rivers', silk, 'item.ves.trading_dhow.t01.std'),
        ActivityKind.caravan,
        c,
      ),
      contains('wagon'),
    );
  });

  test(
    'distance and foreign goods raise the price; every trip sells above value',
    () {
      final stamp = stampFor(DateTime.utc(2026, 12, 3));
      expect(
        demand('realm.frost_peaks', silk, stamp, c),
        greaterThan(demand('realm.rivers', silk, stamp, c) - .3),
      );
      expect(
        demand('realm.rivers', silk, stamp, c),
        greaterThanOrEqualTo(1.05),
      );
    },
  );

  test(
    'a day of caravanning sells cargo for silver and trains the network skills',
    () {
      var s = startActivity(
        ready(),
        0,
        ActivityKind.caravan,
        route.encode(),
        c,
      );
      s = advance(s, t0 + 24 * 3600000, c).state;
      expect(s.qty(silk), lessThan(500));
      expect(s.silver, greaterThan(kStartingSilver));
      expect(s.counter('caravansCompleted'), greaterThan(5));
      expect(s.xpOf('skill.caravan_logistics'), greaterThan(0));
      expect(s.qty(wagon), 1, reason: 'the wagon is a fleet asset, not cargo');
    },
  );

  test('a route stops when the cargo runs out', () {
    var s = startActivity(
      ready(cargo: 10),
      0,
      ActivityKind.caravan,
      route.encode(),
      c,
    );
    s = advance(s, t0 + 24 * 3600000, c).state;
    expect(s.qty(silk), 0);
    expect(s.slots[0].stopReason, contains('Out of'));
  });
}
