import 'package:flutter/material.dart';

import '../screens/garden_screen.dart';
import '../screens/journal_screen.dart';
import '../screens/shop_screen.dart';
import '../widgets/common/tab_bar.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  AppTab _active = AppTab.garden;

  void _setTab(AppTab t) {
    if (t == _active) return;
    setState(() => _active = t);
  }

  @override
  Widget build(BuildContext context) {
    Widget screen;
    switch (_active) {
      case AppTab.journal:
        screen = JournalScreen(key: const ValueKey('journal'), onTabChange: _setTab);
        break;
      case AppTab.garden:
        screen = GardenScreen(key: const ValueKey('garden'), onTabChange: _setTab);
        break;
      case AppTab.shop:
        screen = ShopScreen(key: const ValueKey('shop'), onTabChange: _setTab);
        break;
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: child,
      ),
      child: screen,
    );
  }
}
