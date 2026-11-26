import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;

import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/apis/api_endpoint.dart';
import 'package:lets_talk/apis/api_headers.dart';

/// 🙋 Requests to my trainer (→ manager)
///
/// • Only my CURRENT classes (after promotion only the new stage)
/// • Live: trainer / manager answers → list + chat update at once
/// • unread = requests with a new answer I have not opened yet
class ClassRequests {
  ClassRequests._();

  static final RxList<Map<String, dynamic>> items =
      <Map<String, dynamic>>[].obs;
  static final RxList<Map<String, dynamic>> classes =
      <Map<String, dynamic>>[].obs;
  static final RxInt unread = 0.obs;
  static final RxBool loading = false.obs;

  /// changes every time something new arrives (open chat screens listen to it)
  static final RxInt tick = 0.obs;

  static final GetStorage _box = GetStorage();
  static const _seenKey = 'class_requests_seen_v1'; // id → ISO time last opened

  static String get _base => '${ApiEndpoints.baseUrl}/requests';

  static String _err(http.Response r, String fallback) {
    try {
      final d = jsonDecode(r.body);
      if (d is Map && d['message'] != null) return '${d['message']}';
    } catch (_) {}
    return fallback;
  }

  // ------------------------------------------------------------------
  static Future<void> refresh() async {
    startLive();
    loading.value = items.isEmpty;
    try {
      final res = await http
          .get(
            Uri.parse(
              '$_base/mine?_t=${DateTime.now().millisecondsSinceEpoch}',
            ),
            headers: ApiHeaders.auth(),
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        items.assignAll(
          ((d['requests'] as List?) ?? const []).whereType<Map>().map(
            (m) => Map<String, dynamic>.from(m),
          ),
        );
        _countUnread();
        tick.value++;
      }
    } catch (e) {
      debugPrint('🙋 requests: $e');
    } finally {
      loading.value = false;
    }
  }

  static Future<void> loadClasses() async {
    try {
      final res = await http
          .get(Uri.parse('$_base/my-classes'), headers: ApiHeaders.auth())
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        classes.assignAll(
          ((d['classes'] as List?) ?? const []).whereType<Map>().map(
            (m) => Map<String, dynamic>.from(m),
          ),
        );
      }
    } catch (e) {
      debugPrint('🙋 my classes: $e');
    }
  }

  /// returns null = OK, else the error to show
  static Future<String?> send({
    required String language,
    required String stage,
    required String type,
    String preferredBatch = '',
    String message = '',
    String forDate = '',
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse(_base),
            headers: ApiHeaders.json(),
            body: jsonEncode({
              'language': language,
              'stage': stage,
              'type': type,
              'preferredBatch': preferredBatch,
              'message': message,
              'forDate': forDate,
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 201) {
        await refresh();
        return null;
      }
      return _err(res, 'Could not send. Try again.');
    } catch (_) {
      return 'No internet. Try again.';
    }
  }

  static Future<Map<String, dynamic>?> get(String id) async {
    try {
      final res = await http
          .get(Uri.parse('$_base/$id'), headers: ApiHeaders.auth())
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        return Map<String, dynamic>.from(
          jsonDecode(res.body)['request'] as Map,
        );
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> reply(String id, String text) async {
    try {
      final res = await http
          .post(
            Uri.parse('$_base/$id/reply'),
            headers: ApiHeaders.json(),
            body: jsonEncode({'text': text}),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 200) {
        await refresh();
        return null;
      }
      return _err(res, 'Could not send.');
    } catch (_) {
      return 'No internet. Try again.';
    }
  }

  // ------------------------------------------------------------------
  // unread
  // ------------------------------------------------------------------
  static Map<String, dynamic> _seen() {
    final v = _box.read(_seenKey);
    return v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
  }

  static bool isUnread(Map<String, dynamic> r) {
    final msgs = (r['messages'] as List?) ?? const [];
    if (msgs.isEmpty) return false;
    final last = Map<String, dynamic>.from(msgs.last as Map);
    if (last['role'] == 'student') return false; // my own message
    final at = DateTime.tryParse('${last['at']}');
    final seen = DateTime.tryParse('${_seen()['${r['id']}'] ?? ''}');
    return at != null && (seen == null || at.isAfter(seen));
  }

  static void markSeen(String id) {
    final s = _seen();
    s[id] = DateTime.now().toUtc().toIso8601String();
    _box.write(_seenKey, s);
    _countUnread();
  }

  static void _countUnread() => unread.value = items.where(isUnread).length;

  // ------------------------------------------------------------------
  // ⚡ live
  // ------------------------------------------------------------------
  static dynamic _socket;
  static Timer? _attachTimer;
  static Timer? _debounce;
  static final Random _rnd = Random();

  static void startLive() {
    _attach();
    _attachTimer ??= Timer.periodic(
      const Duration(seconds: 10),
      (_) => _attach(),
    );
  }

  static void _attach() {
    try {
      if (!Get.isRegistered<AuthController>()) return;
      final s = Get.find<AuthController>().socket;
      if (s == null || identical(s, _socket)) return;
      try {
        _socket?.off('request_update', _onEvent);
      } catch (_) {}
      _socket = s;
      s.on('request_update', _onEvent);
    } catch (_) {}
  }

  static void _onEvent(dynamic _) {
    _debounce?.cancel();
    _debounce = Timer(Duration(milliseconds: 200 + _rnd.nextInt(600)), refresh);
  }
}
