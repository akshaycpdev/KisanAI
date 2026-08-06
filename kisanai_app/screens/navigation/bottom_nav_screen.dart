import 'package:flutter/material.dart';

import '../home/home_dashboard_screen.dart';
import '../market/market_prices_screen.dart';
import '../chat/chat_screen.dart';
import '../history/history_screen.dart';
import '../profile/profile_screen.dart';
import '../../widgets/app_bottom_nav.dart';

class BottomNavScreen extends StatefulWidget {
  const BottomNavScreen({super.key});

  @override
  State<BottomNavScreen> createState() => _BottomNavScreenState();
}

class _BottomNavScreenState extends State<BottomNavScreen> {
  int currentIndex = 0;

  final List<Widget> pages = const [
    HomeDashboardScreen(),
    MarketPricesScreen(),
    ChatScreen(),
    HistoryScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: currentIndex, children: pages),
      bottomNavigationBar: AppBottomNav(
        currentIndex: currentIndex,
        onTap: (index) => setState(() => currentIndex = index),
      ),
    );
  }
}
