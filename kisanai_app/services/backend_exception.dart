import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Thrown whenever a call to the KISANAI backend fails because the backend
/// itself is unreachable — not running, wrong IP/port in [ApiConfig], phone
/// not on the same network, etc. This is distinct from the backend being up
/// but returning an error status code.
///
/// Every screen already wraps its service calls in try/catch and shows
/// `e.toString()` in a SnackBar, so giving this a clean [toString] is enough
/// to turn a raw `SocketException: Connection refused` into a message a
/// farmer can actually act on — without having to touch every screen.
class BackendOfflineException implements Exception {
  final String message;

  const BackendOfflineException([
    this.message =
        "Can't reach the backend server. Make sure it's running and that "
        "this device can reach it, then try again.",
  ]);

  @override
  String toString() => message;
}

/// Runs [request] with a timeout and converts any low-level connection
/// failure (refused connection, DNS failure, timeout, dropped socket) into a
/// single [BackendOfflineException]. HTTP error status codes (4xx/5xx) are
/// left untouched — those mean the backend IS reachable and should keep
/// being handled by each service's own status-code check.
Future<http.Response> guardedHttp(
  Future<http.Response> Function() request, {
  // Render's free/lower instance tiers spin the service down when idle and
  // can take 20-50+ seconds to cold-start again (loading Python, torch,
  // torchvision, and the model). A short timeout here fails every request
  // that happens to arrive during that wake-up window even though the
  // backend is perfectly healthy once warm - see SplashScreen's warm-up
  // ping, which tries to absorb this cost before the user needs anything.
  Duration timeout = const Duration(seconds: 45),
}) async {
  try {
    return await request().timeout(timeout);
  } on TimeoutException {
    throw const BackendOfflineException();
  } on SocketException {
    throw const BackendOfflineException();
  } on http.ClientException {
    throw const BackendOfflineException();
  }
}

/// Same idea as [guardedHttp] but for streamed requests (e.g.
/// `http.MultipartRequest.send()`), which return a [http.StreamedResponse].
Future<http.StreamedResponse> guardedHttpStream(
  Future<http.StreamedResponse> Function() request, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  try {
    return await request().timeout(timeout);
  } on TimeoutException {
    throw const BackendOfflineException();
  } on SocketException {
    throw const BackendOfflineException();
  } on http.ClientException {
    throw const BackendOfflineException();
  }
}
