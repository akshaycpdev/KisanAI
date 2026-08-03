import 'package:url_launcher/url_launcher.dart';

class MapService {
  static Future<void> openNearbyShop() async {
    final Uri url = Uri.parse(
      "https://www.google.com/maps/search/fertilizer+shop+near+me",
    );

    if (await canLaunchUrl(url)) {
      await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
    }
  }
}