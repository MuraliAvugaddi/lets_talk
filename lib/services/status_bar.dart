import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 🎨 Navy header style for the status bar: transparent + WHITE icons.
///
/// Why this exists: Flutter remembers the last style it sent and does not send
/// the same style again. If Android resets the bar by itself (permission popup,
/// app coming back from the background, a system dialog …) the bar turns WHITE
/// and stays white, because Flutter thinks it is still navy.
/// [force] sends a style that looks the same but is "different" for Flutter,
/// so Android always gets it again.
class StatusBar {
  StatusBar._();

  static bool _flip = false;

  static SystemUiOverlayStyle get navy => const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light, // white icons (Android)
        statusBarBrightness: Brightness.dark, // white icons (iPhone)
      );

  /// send the navy style again, even if Flutter thinks it is already set
  static void force() {
    _flip = !_flip;
    SystemChrome.setSystemUIOverlayStyle(
      navy.copyWith(systemStatusBarContrastEnforced: _flip ? false : null),
    );
  }
}
