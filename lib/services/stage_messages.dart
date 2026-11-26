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

/// One message from the admin to a group (e.g. English • Stage 2 • Online)
class StageMessage {
  final String id;
  final String title;
  final String message;
  final String group; // "English • Stage 2 • Online"
  final String language;
  final List<String> stages;
  final String mode;
  final String kind; // message | notice | special | rain | test | fee | stage
  final DateTime createdAt;

  const StageMessage({
    required this.id,
    required this.title,
    required this.message,
    required this.group,
    required this.language,
    required this.stages,
    required this.mode,
    this.kind = 'message',
    required this.createdAt,
  });

  factory StageMessage.fromJson(Map<String, dynamic> j) => StageMessage(
    id: '${j['id'] ?? j['_id'] ?? ''}',
    title: '${j['title'] ?? ''}',
    message: '${j['message'] ?? ''}',
    group: '${j['group'] ?? ''}',
    language: '${j['language'] ?? ''}',
    stages: (j['stages'] is List)
        ? (j['stages'] as List).map((e) => '$e').toList()
        : const [],
    mode: '${j['mode'] ?? 'all'}',
    kind: '${j['kind'] ?? 'message'}',
    createdAt:
        DateTime.tryParse('${j['createdAt']}')?.toLocal() ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'message': message,
    'group': group,
    'language': language,
    'stages': stages,
    'mode': mode,
    'kind': kind,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };
}

/// 📨 MESSAGES FROM THE INSTITUTE — only the ones for MY stage / online-offline
///
/// • The server sends only my messages (English Stage 2 online student → only
///   messages for English Stage 2 / online or "all").
/// • New message → phone notification + the 🔔 on the home screen shows a red count.
/// • Opening the Messages page marks everything as read.
/// • Works offline: the last list is kept on the phone.
class StageMessages {
  StageMessages._();

  static final GetStorage _box = GetStorage();
  static const _listKey = 'stage_messages_v1';
  static const _seenKey = 'stage_messages_seen_at';

  static final RxList<StageMessage> items = <StageMessage>[].obs;
  static final RxInt unread = 0.obs;
  static final RxBool loading = false.obs;

  static bool _loaded = false;
  static DateTime? _lastFetch;
  static Future<void>? _fetching;

  // ------------------------------------------------------------------
  static void _loadLocal() {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = _box.read(_listKey);
      if (raw is List) {
        items.assignAll(
          raw.whereType<Map>().map(
            (m) => StageMessage.fromJson(Map<String, dynamic>.from(m)),
          ),
        );
      }
    } catch (_) {}
    _countUnread();
  }

  static DateTime get _seenAt {
    final v = _box.read(_seenKey);
    return DateTime.tryParse('${v ?? ''}') ?? DateTime(2000);
  }

  static void _countUnread() {
    final seen = _seenAt;
    unread.value = items.where((m) => m.createdAt.isAfter(seen)).length;
  }

  /// Messages page opened → all read
  static void markAllRead() {
    final newest = items.isEmpty ? DateTime.now() : items.first.createdAt;
    final at = newest.isAfter(DateTime.now()) ? newest : DateTime.now();
    _box.write(_seenKey, at.toUtc().toIso8601String());
    unread.value = 0;
  }

  // ------------------------------------------------------------------
  /// Ask the server (max once every 30 s unless forced). Also starts live updates.
  static Future<void> refresh({bool force = false}) {
    _loadLocal();
    startLive();
    if (!force &&
        _lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < const Duration(seconds: 30)) {
      return Future.value();
    }
    final running = _fetching;
    if (running != null) {
      return force ? running.then((_) => refresh(force: true)) : running;
    }
    return _fetching = _fetch().whenComplete(() => _fetching = null);
  }

  static Future<void> _fetch() async {
    loading.value = items.isEmpty;
    try {
      final res = await http
          .get(
            Uri.parse(
              '${ApiEndpoints.baseUrl}/stage-messages?_t=${DateTime.now().millisecondsSinceEpoch}',
            ),
            headers: ApiHeaders.auth(),
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return;
      final data = jsonDecode(res.body);
      final list =
          (data is Map && data['messages'] is List
                  ? data['messages'] as List
                  : const [])
              .whereType<Map>()
              .map((m) => StageMessage.fromJson(Map<String, dynamic>.from(m)))
              .where((m) => m.id.isNotEmpty && m.message.isNotEmpty)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      items.assignAll(list);
      _lastFetch = DateTime.now();
      await _box.write(_listKey, list.map((m) => m.toJson()).toList());
      _countUnread();
    } catch (e) {
      debugPrint('📨 messages: $e'); // offline → keep the saved list
    } finally {
      loading.value = false;
    }
  }

  // ------------------------------------------------------------------
  // ⚡ LIVE: admin sends / deletes → the list and the 🔔 count update at once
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
        _socket?.off('stage_message', _onEvent);
      } catch (_) {}
      _socket = s;
      s.on('stage_message', _onEvent);
    } catch (e) {
      debugPrint('📨 messages live: $e');
    }
  }

  static void _onEvent(dynamic _) {
    _debounce?.cancel();
    // small random wait → 2,000 phones don't ask the server in the same second
    _debounce = Timer(
      Duration(milliseconds: 400 + _rnd.nextInt(2600)),
      () => refresh(force: true),
    );
  }
}
