import 'package:connectivity_plus/connectivity_plus.dart';

/// 📶 "Is the phone connected to ANY network?" — fast, never waits on the internet.
///
/// Before, the app asked "can I find google.com within 3 seconds?" On a slow
/// connection (10 → 5 Mbps, weak 4G) that lookup is often slower than 3 s, so the
/// app said "Connection Lost" / "poor connection" and refused to open the class —
/// even though a voice class needs only ~0.05 Mbps and would work fine.
///
/// Now: only "no Wi-Fi / no mobile data at all" counts as offline. Everything else
/// is tried for real (the request itself waits patiently and retries).
class NetCheck {
  NetCheck._();

  static Future<bool> hasNetwork() async {
    try {
      final r = await Connectivity().checkConnectivity();
      return r.any((x) => x != ConnectivityResult.none);
    } catch (_) {
      return true; // can't tell → let the real request try
    }
  }
}
