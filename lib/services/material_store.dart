import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/apis/api_endpoint.dart';
import 'package:lets_talk/apis/api_headers.dart';
import 'package:lets_talk/services/stage_access.dart';

/// One PDF the admin uploaded (English / Hindi • Stage 1–7 • Day N)
/// English Stage 5 / 6 / 7 are month-wise: Month 1 → Day 1 … (month 0 = no months)
class MaterialItem {
  final String id;
  final String language; // English / Hindi
  final String stage; // stage6
  final int month; // 0 = no months, 1 … 3
  final int day;
  final String title;
  final String subtitle; // short line under the title (optional)
  final String url;
  final int bytes;
  final int version;

  const MaterialItem({
    required this.id,
    required this.language,
    required this.stage,
    this.month = 0,
    required this.day,
    required this.title,
    this.subtitle = '',
    required this.url,
    required this.bytes,
    required this.version,
  });

  factory MaterialItem.fromJson(Map<String, dynamic> j) => MaterialItem(
    id: '${j['id'] ?? j['_id'] ?? ''}',
    language: '${j['language'] ?? ''}',
    stage: '${j['stage'] ?? ''}'.toLowerCase().replaceAll(' ', ''),
    month: int.tryParse('${j['month'] ?? 0}') ?? 0,
    day: int.tryParse('${j['day']}') ?? 0,
    title: '${j['title'] ?? ''}',
    subtitle: '${j['subtitle'] ?? ''}',
    url: '${j['url'] ?? ''}',
    bytes: int.tryParse('${j['bytes']}') ?? 0,
    version: int.tryParse('${j['version']}') ?? 1,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'language': language,
    'stage': stage,
    'month': month,
    'day': day,
    'title': title,
    'subtitle': subtitle,
    'url': url,
    'bytes': bytes,
    'version': version,
  };

  String get key => '$language|$stage|$month|$day';

  /// "Month 2 • Day 3" / "Day 3"
  String get dayLabel => month > 0 ? 'Month $month • Day $day' : 'Day $day';

  /// "2.4 MB"
  String get sizeLabel {
    if (bytes <= 0) return '';
    final mb = bytes / (1024 * 1024);
    return mb >= 1
        ? '${mb.toStringAsFixed(1)} MB'
        : '${(bytes / 1024).round()} KB';
  }
}

/// 📚 STUDY MATERIAL FROM THE ADMIN — kept OFFLINE on the phone
///
/// • The list (a few KB) comes from our server; the PDFs come from Cloudinary.
/// • Each PDF is downloaded ONCE and saved in the app's own folder.
///   It opens without internet after that.
/// • Admin uploads the same day again → new version → the phone downloads it
///   and deletes the old file. Admin deletes a day → the file is removed.
/// • Only stages the student can open are downloaded automatically.
class MaterialStore {
  MaterialStore._();

  static final GetStorage _box = GetStorage();
  static const _listKey = 'materials_list_v1';
  static const _filesKey = 'materials_files_v1'; // id → {v, path}

  /// all admin materials (from the last successful check)
  static final RxList<MaterialItem> items = <MaterialItem>[].obs;

  /// id → 0.0 … 1.0 while downloading
  static final RxMap<String, double> progress = <String, double>{}.obs;

  /// id → why the last download failed (shown on the card, tap = try again)
  static final RxMap<String, String> errors = <String, String>{}.obs;

  /// id → version that is saved on this phone
  static final RxMap<String, int> saved = <String, int>{}.obs;

  static DateTime? _lastFetch;
  static Future<void>? _fetching;
  static final Map<String, Future<File?>> _downloads = {};
  static bool _loaded = false;

  // ------------------------------------------------------------------
  // load what we know (works offline)
  // ------------------------------------------------------------------
  static void _loadLocal() {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = _box.read(_listKey);
      if (raw is List) {
        items.assignAll(
          raw.whereType<Map>().map(
            (m) => MaterialItem.fromJson(Map<String, dynamic>.from(m)),
          ),
        );
      }
      final files = _box.read(_filesKey);
      if (files is Map) {
        files.forEach((id, v) {
          if (v is Map && v['v'] != null)
            saved['$id'] = int.tryParse('${v['v']}') ?? 0;
        });
      }
    } catch (_) {}
  }

  static Map<String, dynamic> _files() {
    final f = _box.read(_filesKey);
    return f is Map ? Map<String, dynamic>.from(f) : <String, dynamic>{};
  }

  static String _norm(String s) => s.toLowerCase().replaceAll(' ', '');

  /// 📅 how many months a stage has (English Stage 5 = 3, 6 = 3, 7 = 2, others 0).
  /// The server sends the real numbers with the list; these are the defaults.
  static final Map<String, Map<String, int>> _months = {
    'english': {'stage5': 3, 'stage6': 3, 'stage7': 2},
    'hindi': {},
  };

  static int monthsFor(String language, String stage) =>
      _months[_norm(language)]?[_norm(stage)] ?? 0;

  static void _readMonths(dynamic data) {
    if (data is! Map) return;
    data.forEach((lang, stages) {
      if (stages is! Map) return;
      _months[_norm('$lang')] = {
        for (final e in stages.entries)
          _norm('${e.key}'): int.tryParse('${e.value}') ?? 0,
      };
    });
  }

  /// admin material for one stage, (Month 1 →) Day 1 → Day N
  static List<MaterialItem> itemsFor(String language, String stage) {
    _loadLocal();
    final l = _norm(language), st = _norm(stage);
    final list =
        items.where((m) => _norm(m.language) == l && m.stage == st).toList()
          ..sort((a, b) {
            final c = a.month.compareTo(b.month);
            return c != 0 ? c : a.day.compareTo(b.day);
          });
    return list;
  }

  /// one month of a month-wise stage (English Stage 5 / 6 / 7)
  static List<MaterialItem> itemsForMonth(String language, String stage, int month) =>
      itemsFor(language, stage).where((m) => m.month == month).toList();

  /// the admin PDF for "Day N" of a stage WITHOUT months (lessons inside the app)
  static MaterialItem? itemForDay(String language, String stage, int day) {
    for (final m in itemsFor(language, stage)) {
      if (m.month == 0 && m.day == day) return m;
    }
    return null;
  }

  /// "Day 25" → the institute uploaded a (new) PDF for this day?
  static int _dayNo(String dayLabel) => int.tryParse(dayLabel.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  static bool hasDay(String language, String stage, String dayLabel) {
    final d = _dayNo(dayLabel);
    return d > 0 && itemForDay(language, stage, d) != null;
  }

  /// the institute's title for this day (shown in the SAME place in the lesson list)
  static String? titleForDay(String language, String stage, String dayLabel) {
    final d = _dayNo(dayLabel);
    final m = d > 0 ? itemForDay(language, stage, d) : null;
    return (m == null || m.title.trim().isEmpty) ? null : m.title.trim();
  }

  static bool isSaved(MaterialItem m) {
    _loadLocal();
    return saved[m.id] == m.version;
  }

  // ------------------------------------------------------------------
  // the list from the server (max once a minute, unless forced)
  // ------------------------------------------------------------------
  static Future<void> refresh({bool force = false}) {
    _loadLocal();
    if (!force &&
        _lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < const Duration(minutes: 1)) {
      return Future.value();
    }
    final running = _fetching;
    if (running != null) {
      // a check is already running; when forced (admin just uploaded),
      // ask again after it so we surely get the newest list
      return force ? running.then((_) => refresh(force: true)) : running;
    }
    return _fetching = _fetch().whenComplete(() => _fetching = null);
  }

  static Future<void> _fetch() async {
    try {
      final res = await http
          .get(
            Uri.parse(
              '${ApiEndpoints.baseUrl}/materials?_t=${DateTime.now().millisecondsSinceEpoch}',
            ),
            headers: ApiHeaders.auth(),
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return;
      final data = jsonDecode(res.body);
      if (data is Map) _readMonths(data['months']);
      final list =
          (data is Map && data['materials'] is List
                  ? data['materials'] as List
                  : const [])
              .whereType<Map>()
              .map((m) => MaterialItem.fromJson(Map<String, dynamic>.from(m)))
              .where(
                (m) => m.id.isNotEmpty && m.url.startsWith('http') && m.day > 0,
              )
              .toList();
      items.assignAll(list);
      _lastFetch = DateTime.now();
      await _box.write(_listKey, list.map((m) => m.toJson()).toList());
      await _cleanup();
    } catch (e) {
      debugPrint('📚 material list: $e'); // offline → keep the saved list
    }
  }

  /// delete files of removed days and old versions
  static Future<void> _cleanup() async {
    final files = _files();
    final keep = {for (final m in items) m.id: m.version};
    var changedAny = false;
    for (final id in files.keys.toList()) {
      final v = files[id];
      final ver = v is Map ? int.tryParse('${v['v']}') ?? 0 : 0;
      if (keep[id] == ver) continue;
      try {
        final path = v is Map ? '${v['path']}' : '';
        if (path.isNotEmpty) {
          final f = File(path);
          if (await f.exists()) await f.delete();
        }
      } catch (_) {}
      files.remove(id);
      saved.remove(id);
      changedAny = true;
    }
    if (changedAny) await _box.write(_filesKey, files);
  }

  // ------------------------------------------------------------------
  // download (once) → saved on the phone
  // ------------------------------------------------------------------
  static Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/materials');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// the saved file (null = not downloaded / old version)
  static Future<File?> localFile(MaterialItem m) async {
    _loadLocal();
    final v = _files()[m.id];
    if (v is! Map || int.tryParse('${v['v']}') != m.version) return null;
    final f = File('${v['path']}');
    if (await f.exists() && await f.length() > 0) return f;
    return null;
  }

  /// download if needed; returns the file (null = failed / offline)
  static Future<File?> ensure(MaterialItem m) async {
    final have = await localFile(m);
    if (have != null) return have;
    return _downloads[m.id] ??= _download(
      m,
    ).whenComplete(() => _downloads.remove(m.id));
  }

  static Future<File?> _download(MaterialItem m) async {
    final client = http.Client();
    File? tmp;
    try {
      progress[m.id] = 0;
      errors.remove(m.id);
      final dir = await _dir();
      final safe =
          '${m.language}_${m.stage}${m.month > 0 ? '_m${m.month}' : ''}_day${m.day}_v${m.version}'
              .toLowerCase();
      final target = File('${dir.path}/$safe.pdf');
      tmp = File('${target.path}.part');

      final req = http.Request('GET', Uri.parse(m.url));
      final res = await client.send(req).timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) {
        debugPrint('📚 download ${m.key}: HTTP ${res.statusCode} ${m.url}');
        errors[m.id] = res.statusCode == 401 || res.statusCode == 403
            ? 'Blocked by the file server (${res.statusCode}). Ask the institute to allow PDF delivery.'
            : 'Download failed (${res.statusCode}). Tap to try again.';
        return null;
      }
      final total = res.contentLength ?? m.bytes;
      var got = 0;
      final sink = tmp.openWrite();
      try {
        await for (final chunk in res.stream.timeout(
          const Duration(seconds: 45),
        )) {
          sink.add(chunk);
          got += chunk.length;
          if (total > 0) progress[m.id] = (got / total).clamp(0.0, 1.0);
        }
      } finally {
        await sink.flush();
        await sink.close();
      }

      // must really be a PDF (not an error page)
      final head = await tmp
          .openRead(0, 5)
          .fold<List<int>>([], (a, b) => a..addAll(b));
      if (utf8.decode(head, allowMalformed: true) != '%PDF-') {
        debugPrint('📚 download ${m.key}: not a PDF');
        errors[m.id] =
            'The file is not a PDF. Ask the institute to upload it again.';
        return null;
      }
      if (await target.exists()) await target.delete();
      await tmp.rename(target.path);
      tmp = null;

      // remember it + remove the older version of this day
      final files = _files();
      final old = files[m.id];
      if (old is Map && '${old['path']}' != target.path) {
        try {
          final f = File('${old['path']}');
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }
      files[m.id] = {'v': m.version, 'path': target.path};
      await _box.write(_filesKey, files);
      saved[m.id] = m.version;
      return target;
    } catch (e) {
      debugPrint('📚 download ${m.key}: $e');
      errors[m.id] = 'No internet. Tap to try again.';
      return null;
    } finally {
      progress.remove(m.id);
      client.close();
      try {
        if (tmp != null && await tmp.exists()) await tmp.delete();
      } catch (_) {}
    }
  }

  // ------------------------------------------------------------------
  // automatic: new / updated material is saved in the background
  // ------------------------------------------------------------------

  /// one stage (when the student opens that stage's material)
  static Future<void> syncStage(
    String language,
    String stage, {
    bool force = false,
  }) async {
    startLive();
    await refresh(force: force);
    for (final m in itemsFor(language, stage)) {
      if (!isSaved(m)) await ensure(m); // one by one → gentle on slow internet
    }
  }

  /// every stage this student can open (called from the home screen)
  /// force = ask the server now (pull-to-refresh / app opened again)
  static Future<void> syncForUser(Map userData, {bool force = false}) async {
    startLive();
    await refresh(force: force);
    final todo = items.where((m) {
      if (isSaved(m)) return false;
      try {
        return StageAccess.material(userData, m.language, m.stage);
      } catch (_) {
        return false;
      }
    }).toList()..sort((a, b) => a.day.compareTo(b.day));
    for (final m in todo) {
      await ensure(m);
    }
  }

  // ------------------------------------------------------------------
  // ⚡ LIVE: admin uploads / replaces / deletes → the phone updates by itself
  // (server sends "materials_updated" on the app's socket; no refresh needed)
  // ------------------------------------------------------------------
  static dynamic _socket;
  static Timer? _attachTimer;
  static Timer? _liveDebounce;
  static final Random _rnd = Random();

  /// start listening (safe to call many times)
  static void startLive() {
    _attach();
    // the socket is re-created after login / reconnect → keep listening on the current one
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
        _socket?.off('materials_updated', _onUpdated);
      } catch (_) {}
      _socket = s;
      s.on('materials_updated', _onUpdated);
    } catch (e) {
      debugPrint('📚 material live: $e');
    }
  }

  static void _onUpdated(dynamic _) {
    _liveDebounce?.cancel();
    // small random wait → 2,000 phones don't ask the server in the same second
    _liveDebounce = Timer(
      Duration(milliseconds: 500 + _rnd.nextInt(2500)),
      () async {
        try {
          await refresh(
            force: true,
          ); // new list → cards appear / disappear at once
          if (Get.isRegistered<AuthController>()) {
            await syncForUser(
              Map<String, dynamic>.from(Get.find<AuthController>().userData),
            );
          }
        } catch (e) {
          debugPrint('📚 material live: $e');
        }
      },
    );
  }
}
