import 'package:flutter/material.dart';

import '../../widgets/app_bottom_nav.dart';
import '../decks/decks_screen.dart';
import '../home/home_screen.dart';
import '../settings/settings_screen.dart';
import '../stats/stats_screen.dart';

/// Khung chính với thanh điều hướng dưới cùng. Giữ trạng thái từng tab bằng IndexedStack.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  static const int home = 0;
  static const int learn = 1;
  static const int stats = 2;
  static const int settings = 3;

  /// Chuyển tab từ màn con (ví dụ nút "Xem tất cả" ở Trang chủ).
  static void goTo(BuildContext context, int index) {
    context.findAncestorStateOfType<MainShellState>()?.select(index);
  }

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  int _index = 0;

  void select(int i) {
    if (i != _index) setState(() => _index = i);
  }

  static const List<Widget> _tabs = [
    HomeScreen(),
    DecksScreen(),
    StatsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: AppBottomNav(index: _index, onChanged: select),
    );
  }
}
