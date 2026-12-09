// import 'package:flutter/material.dart';

// import '../features/holdings/holdings_screen.dart';
// import '../features/market/market_screen.dart';
// import '../features/watchlist/watchlist_screen.dart';

// /// Bottom-navigation shell. IndexedStack keeps each tab alive, and since all
// /// prices come from one shared feed, a tab you return to is never stale.
// class HomeShell extends StatefulWidget {
//   const HomeShell({super.key});

//   @override
//   State<HomeShell> createState() => _HomeShellState();
// }

// class _HomeShellState extends State<HomeShell> {
//   int _index = 0;

//   static const _pages = <Widget>[
//     WatchlistScreen(),
//     MarketScreen(),
//     HoldingsScreen(),
//   ];

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: IndexedStack(index: _index, children: _pages),
//       bottomNavigationBar: NavigationBar(
//         selectedIndex: _index,
//         onDestinationSelected: (i) => setState(() => _index = i),
//         destinations: const [
//           NavigationDestination(
//               icon: Icon(Icons.star_border), selectedIcon: Icon(Icons.star), label: 'Watchlist'),
//           NavigationDestination(icon: Icon(Icons.show_chart), label: 'Market'),
//           NavigationDestination(
//               icon: Icon(Icons.work_outline), selectedIcon: Icon(Icons.work), label: 'Holdings'),
//         ],
//       ),
//     );
//   }
// }



import 'package:flutter/material.dart';

import '../features/holdings/holdings_screen.dart';
import '../features/market/market_screen.dart';
import '../features/watchlist/watchlist_screen.dart';
import '../shared/widgets/app_top_bar.dart';

/// App shell: one shared top bar (logo, search, profile) above the three tabs.
/// IndexedStack keeps each tab alive, and since all prices come from one shared
/// feed, a tab you return to is never stale.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = <Widget>[
    WatchlistScreen(),
    MarketScreen(),
    HoldingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.star_border), selectedIcon: Icon(Icons.star), label: 'Watchlist'),
          NavigationDestination(icon: Icon(Icons.show_chart), label: 'Market'),
          NavigationDestination(
              icon: Icon(Icons.work_outline), selectedIcon: Icon(Icons.work), label: 'Holdings'),
        ],
      ),
    );
  }
}