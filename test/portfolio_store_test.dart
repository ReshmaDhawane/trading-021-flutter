import 'package:flutter_test/flutter_test.dart';
import 'package:trading_021/core/storage.dart';
import 'package:trading_021/data/market_feed.dart';
import 'package:trading_021/models/order.dart';
import 'package:trading_021/state/portfolio_store.dart';

void main() {
  late MemoryStore store;
  late MarketFeed feed;
  late PortfolioStore p;

  setUp(() async {
    store = MemoryStore();
    feed = MarketFeed(seed: 1); // not started: prices move only when we tick
    p = PortfolioStore(store, feed);
    await p.load();
  });

  tearDown(() => feed.dispose());

  group('parseQty', () {
    test('accepts whole positive numbers', () {
      expect(PortfolioStore.parseQty(' 12 ').qty, 12);
    });
    for (final bad in ['', '0', '-3', '1.5', '1,000', 'abc', '100001']) {
      test('rejects "$bad"', () {
        final r = PortfolioStore.parseQty(bad);
        expect(r.qty, isNull);
        expect(r.error, isNotNull);
      });
    }
  });

  test('buy executes at LTP at submit time and updates balance', () async {
    final ltp = feed.snapshot('TCS').ltp;
    final r = await p.placeMarketOrder('TCS', OrderSide.buy, 3);
    expect(r.isOk, isTrue);
    expect(r.order!.pricePaise, ltp);
    expect(p.balancePaise, PortfolioStore.startingBalancePaise - 3 * ltp);
    expect(p.heldQty('TCS'), 3);
  });

  test('average cost across two buys at different prices', () async {
    await p.placeMarketOrder('INFY', OrderSide.buy, 1);
    final first = feed.snapshot('INFY').ltp;
    feed.tick('INFY', steps: 4); // +20 paise
    final second = feed.snapshot('INFY').ltp;
    await p.placeMarketOrder('INFY', OrderSide.buy, 1);
    final h = p.holding('INFY')!;
    expect(h.investedPaise, first + second);
    expect(h.avgCostPaise, (first + second) ~/ 2);
  });

  test('insufficient balance is rejected and nothing changes', () async {
    final r = await p.placeMarketOrder('TCS', OrderSide.buy, 100000);
    expect(r.isOk, isFalse);
    expect(r.error, contains('Insufficient balance'));
    expect(p.balancePaise, PortfolioStore.startingBalancePaise);
    expect(p.orders, isEmpty);
  });

  test('cannot sell what you do not hold, or more than held', () async {
    expect((await p.placeMarketOrder('SBIN', OrderSide.sell, 1)).isOk, isFalse);
    await p.placeMarketOrder('SBIN', OrderSide.buy, 2);
    final r = await p.placeMarketOrder('SBIN', OrderSide.sell, 3);
    expect(r.isOk, isFalse);
    expect(p.heldQty('SBIN'), 2);
  });

  test('partial sell keeps average cost; full sell removes holding', () async {
    await p.placeMarketOrder('ITC', OrderSide.buy, 4);
    final avg = p.holding('ITC')!.avgCostPaise;
    feed.tick('ITC', steps: 10);
    await p.placeMarketOrder('ITC', OrderSide.sell, 1);
    expect(p.holding('ITC')!.qty, 3);
    expect(p.holding('ITC')!.avgCostPaise, avg);
    await p.placeMarketOrder('ITC', OrderSide.sell, 3);
    expect(p.holding('ITC'), isNull);
  });

  test('wallet, holdings and orders persist across restarts', () async {
    await p.placeMarketOrder('LT', OrderSide.buy, 2);
    final reloaded = PortfolioStore(store, feed);
    await reloaded.load();
    expect(reloaded.balancePaise, p.balancePaise);
    expect(reloaded.heldQty('LT'), 2);
    expect(reloaded.orders.length, 1);
  });

  test('corrupt storage falls back to a fresh wallet', () async {
    store.data['wallet.v1'] = '{not json';
    final fresh = PortfolioStore(store, feed);
    await fresh.load();
    expect(fresh.balancePaise, PortfolioStore.startingBalancePaise);
  });
}
