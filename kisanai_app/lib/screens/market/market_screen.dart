import 'package:flutter/material.dart';

import 'market_prices_screen.dart';

/// Thin compatibility wrapper so code can push `MarketScreen()` (used in
/// several navigation files) while the real implementation lives in
/// `MarketPricesScreen`.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const MarketPricesScreen();
  }
}
