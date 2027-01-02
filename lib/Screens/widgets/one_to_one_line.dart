import 'package:get/get.dart';
import 'package:lets_talk/Controllers/authContoller.dart';

/// 👤 ONE-BY-ONE (1on1) student: his private online class with one trainer at his own time.
/// Returns "👤 1on1 with Raju • 5:30 AM – 7:00 AM" for that language, or null (normal class).
/// The Join button needs no change: the server sends a 1on1 student to his own room.
String? oneToOneLine(String language) {
  try {
    final o = Get.find<AuthController>().userData['oneToOne'];
    if (o is! Map || o['on'] != true) return null;
    if ('${o['language'] ?? 'English'}'.toLowerCase() != language.toLowerCase()) return null;
    String t(dynamic v) {
      final p = '${v ?? ''}'.split(':');
      if (p.length != 2) return '';
      final h = int.tryParse(p[0]) ?? 0;
      return '${h % 12 == 0 ? 12 : h % 12}:${p[1]} ${h < 12 ? 'AM' : 'PM'}';
    }

    final who = '${o['trainerName'] ?? ''}'.trim();
    return '👤 1on1${who.isEmpty ? '' : ' with $who'} • ${t(o['start'])} – ${t(o['end'])}';
  } catch (_) {
    return null;
  }
}
