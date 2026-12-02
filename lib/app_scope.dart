import 'package:flutter/widgets.dart';

import 'data/market_feed.dart';
import 'state/portfolio_store.dart';
import 'state/watchlist_store.dart';

/// Simple dependency container passed down the tree.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.feed,
    required this.watchlists,
    required this.portfolio,
    required super.child,
  });

  final MarketFeed feed;
  final WatchlistStore watchlists;
  final PortfolioStore portfolio;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found');
    return scope!;
  }

  // The objects themselves never change; listeners subscribe to them directly.
  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
