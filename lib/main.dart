import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'core/storage.dart';
import 'data/market_feed.dart';
import 'state/portfolio_store.dart';
import 'state/watchlist_store.dart';
import 'ui/screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PrefsStore.open();
  final feed = MarketFeed(ticksPerSecondPerStock: 2)..start();
  final watchlists = WatchlistStore(store);
  final portfolio = PortfolioStore(store, feed);
  await Future.wait([watchlists.load(), portfolio.load()]);

  runApp(TradingApp(feed: feed, watchlists: watchlists, portfolio: portfolio));
}

class TradingApp extends StatelessWidget {
  const TradingApp({super.key, required this.feed, required this.watchlists, required this.portfolio});

  final MarketFeed feed;
  final WatchlistStore watchlists;
  final PortfolioStore portfolio;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      feed: feed,
      watchlists: watchlists,
      portfolio: portfolio,
      child: MaterialApp(
        title: '021 Trading',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF1E5EFF),
          useMaterial3: true,
          visualDensity: VisualDensity.compact,
        ),
        darkTheme: ThemeData(
          colorSchemeSeed: const Color(0xFF1E5EFF),
          brightness: Brightness.dark,
          useMaterial3: true,
          visualDensity: VisualDensity.compact,
        ),
        home: const HomeShell(),
      ),
    );
  }
}
