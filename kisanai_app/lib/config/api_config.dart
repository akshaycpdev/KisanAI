/// Central place for backend connection settings.
///
/// The FastAPI backend (final_package/backend) runs on port 8000.
/// Where you point the app depends on how you're running it:
///
///  - Android Emulator  -> http://10.0.2.2:8000        (emulator's alias for host machine)
///  - iOS Simulator     -> http://127.0.0.1:8000        (simulator shares host network)
///  - Physical device    -> http://<your-computer-LAN-IP>:8000  (phone and PC on same Wi-Fi)
///  - Chrome/desktop     -> http://127.0.0.1:8000
///
/// Change [baseUrl] below to match your setup. Every service in this app
/// (ApiService, ChatService, FertilizerService, MarketService, SchemeService)
/// reads from this single constant so you only need to change it in one place.
class ApiConfig {
  ApiConfig._();

  /// Change this one line to switch targets.
  static const String baseUrl = "https://kisanai-adno.onrender.com";

  // Prediction / plant scan
  static const String predictEndpoint = "$baseUrl/predict";
  static const String healthEndpoint = "$baseUrl/health";

  // Chat
  static const String chatEndpoint = "$baseUrl/chat";

  // Severity (image-based, currently a stub on the backend)
  static const String severityEndpoint = "$baseUrl/severity";

  // Fertilizer
  static const String fertilizerRecommendEndpoint = "$baseUrl/fertilizer/recommend";

  // Market prices
  static const String marketPriceEndpoint = "$baseUrl/market/price";

  // Government schemes
  static const String schemesEndpoint = "$baseUrl/schemes";
  static const String schemesRecommendEndpoint = "$baseUrl/schemes/recommend";

  // Geocoding (address -> lat/lng via Nominatim, proxied through the backend)
  static const String mapsGeocodeEndpoint = "$baseUrl/maps/geocode";

  // Nearby shops (OpenStreetMap data via Overpass, cached server-side —
  // see backend/services/maps_service.py). Routed through the backend
  // instead of calling Overpass directly from the device, so requests
  // are fast and not subject to Overpass's free-tier rate limits.
  static const String mapsNearbyShopsEndpoint = "$baseUrl/maps/nearby-shops";

  // Satellite field monitoring (Agromonitoring, proxied through the backend)
  static const String satellitePolygonsEndpoint = "$baseUrl/satellite/polygons";
  static const String satelliteImageryEndpoint = "$baseUrl/satellite/imagery";

  // Auth (register / login). Backend hashes the password and stores
  // name/email/phone — see backend/api/auth.py.
  static const String authRegisterEndpoint = "$baseUrl/auth/register";
  static const String authLoginEndpoint = "$baseUrl/auth/login";

  // Forgot password: request an emailed 6-digit code, then redeem it
  // along with a new password. See backend/api/auth.py.
  static const String authForgotPasswordEndpoint = "$baseUrl/auth/forgot-password";
  static const String authResetPasswordEndpoint = "$baseUrl/auth/reset-password";
}
