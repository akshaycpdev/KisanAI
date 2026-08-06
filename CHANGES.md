# AgriAI — Stitch UI → Flutter conversion

## What changed
- `pubspec.yaml`: added `google_fonts` (Inter, used across the Stitch designs).
- `lib/theme/app_colors.dart`, `app_text_styles.dart`, `app_theme.dart`: rebuilt to
  match the Stitch Material 3 design tokens (colors, typography scale) exactly.
- `lib/widgets/app_top_bar.dart`, `app_bottom_nav.dart`: new shared widgets used
  by every screen (avatar + notification bell top bar; 5-tab pill bottom nav:
  Home / Market / AI / Reports / Profile).
- `lib/screens/splash/splash_screen.dart`: new — gradient splash with animated logo.
- `lib/screens/auth/login_screen.dart`: redesigned to match the Stitch login mock.
- `lib/screens/home/home_dashboard_screen.dart`: new — weather widget, disease
  alert, quick-action grid, recent scan card, daily tip.
- `lib/screens/scan/plant_scan_screen.dart`: new — image capture/upload UI,
  wired to your existing `ApiService`/`WeatherService`/`HistoryService` pipeline
  (moved from the old `home_screen.dart`).
- `lib/screens/result/result_screen.dart`: redesigned to match the Stitch
  disease-result mock; same constructor/data contract as before.
- `lib/screens/chat/chat_screen.dart`: redesigned UI (bubbles, empty state,
  suggestion chips); all speech-to-text/TTS/ChatService logic preserved.
- `lib/screens/market/market_prices_screen.dart`: new.
- `lib/screens/schemes/agricultural_schemes_screen.dart`: new.
- `lib/screens/fertilizer/fertilizer_recommendation_screen.dart`: new.
- `lib/screens/satellite/satellite_monitoring_screen.dart`: new.
- `lib/screens/history/history_screen.dart`: redesigned to match the Stitch
  reports/history mock; still backed by `HistoryService`.
- `lib/screens/profile/profile_screen.dart`: redesigned to match the Stitch
  profile mock; still backed by `FarmerService`.
- `lib/screens/navigation/bottom_nav_screen.dart`: rewired to the 5 tabs above.
- `lib/main.dart`: app now starts at `SplashScreen` instead of the bottom nav.

## Now unused (safe to delete, kept in case you still need them)
- `lib/screens/home/home_screen.dart` (old combined home/scan screen — its
  analyze pipeline was moved into `plant_scan_screen.dart`)
- `lib/screens/dashboard/dashboard_screen.dart`
- `lib/widgets/custom_card.dart`, `gradient_button.dart`, `quick_action_card.dart`,
  `section_title.dart`, `weather_card.dart`

## To use
1. Copy `lib/` and `pubspec.yaml` over your project (or merge in the files above).
2. Run `flutter pub get`.
3. Run the app — it starts at the splash screen.

All screens use only demo/placeholder data where no backend field exists yet
(market prices, schemes, fertilizer, satellite) — swap in real services the
same way `plant_scan_screen.dart` / `history_screen.dart` / `profile_screen.dart`
already do.
