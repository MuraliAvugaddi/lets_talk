import 'dart:async';
import 'package:lets_talk/services/net_check.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:lets_talk/Screens/MainNavigationScreen.dart';
import 'package:lets_talk/Screens/class_hand_chat.dart';
import 'package:lets_talk/rtc/live_room.dart'; // 🎧 LiveKit audio classes (same names as before)
import 'package:lets_talk/rtc/live_room.dart' as svf show Priority;
import 'package:lets_talk/rtc/class_sound.dart'; // 🔊 speaker / phone / Bluetooth + trainer logo
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/Controllers/assemblyCallController.dart'; // Sir's special class (one call at a time)
import 'package:lets_talk/apis/api_endpoint.dart';
import 'package:lets_talk/apis/batch_slots.dart';
import 'package:lets_talk/Screens/app_colors.dart';
import 'package:lets_talk/Screens/widgets/stream_name.dart'; // 🧩 A → Stream E1

// =========================================================================
// 🌐 HELPERS
// =========================================================================
Map<String, String> _authHeaders({bool json = false}) {
  final token = (GetStorage().read('token') ?? '').toString();
  return {
    if (json) 'Content-Type': 'application/json',
    if (token.isNotEmpty) 'Authorization': 'Bearer $token',
  };
}

/// 📶 offline only when there is NO network at all (a slow network is NOT offline)
Future<bool> _checkInternetConnection() => NetCheck.hasNetwork();

void _showNoInternetSnackbar() {
  Get.snackbar(
    "Internet problem",
    "Your internet is very weak or off right now. Move to a better signal (or switch Wi-Fi / mobile data) and tap Join again.",
    backgroundColor: AppColors.error,
    colorText: Colors.white,
    snackPosition: SnackPosition.BOTTOM,
    margin: const EdgeInsets.all(16),
  );
}

// =========================================================================
// 🎤 CLASS FLAGS — set by the trainer, read from the call's custom data
//   micLocked → nobody can unmute unless the trainer allowed them
//   allowed   → students allowed to speak while locked
//   pCurrent / pNext → speaking practice: who is on now / who is next
// =========================================================================
class ClassFlags {
  final bool micLocked;
  final Set<String> allowed;
  final bool practiceActive;
  final String current;
  final String currentName;
  final String next;
  final String nextName;
  final int done;
  final int total;

  const ClassFlags({
    required this.micLocked,
    required this.allowed,
    required this.practiceActive,
    required this.current,
    required this.currentName,
    required this.next,
    required this.nextName,
    required this.done,
    required this.total,
  });

  factory ClassFlags.from(Map<String, Object> custom) {
    // The trainer sends everything as ONE JSON text in custom['state']
    // (a null value in custom data crashes Stream joins).
    Map<String, dynamic> c = custom;
    final packed = custom['state'];
    if (packed is String && packed.isNotEmpty) {
      try {
        final decoded = jsonDecode(packed);
        if (decoded is Map) c = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    String str(String k) => (c[k] ?? '').toString();
    int toInt(String k) {
      final v = c[k];
      if (v is int) return v;
      if (v is double) return v.toInt();
      return int.tryParse('${v ?? ''}') ?? 0;
    }

    final a = c['allowed'];
    return ClassFlags(
      micLocked: c['micLocked'] == true,
      allowed: a is List
          ? a.map((e) => e.toString()).toSet()
          : '${a ?? ''}'.split(',').where((e) => e.isNotEmpty).toSet(),
      practiceActive: c['pActive'] == true,
      current: str('pCurrent'),
      currentName: str('pCurrentName'),
      next: str('pNext'),
      nextName: str('pNextName'),
      done: toInt('pDone'),
      total: toInt('pTotal'),
    );
  }

  bool canSpeak(String me) => !micLocked || allowed.contains(me);
}

// =========================================================================
// 🚀 STREAM MANAGER — token + connection prepared when the class page
// opens, so tapping "Join" only has to join (no 10 second wait).
// =========================================================================
class StreamManager {
  static StreamVideo? _client;
  static String? _userId;
  static String? _token;
  static DateTime? _tokenAt;
  static String _apiKey = 'urzyyp7kctqv';
  static Future<StreamVideo>? _pending;

  /// true while the student is inside a class (never swap the client then)
  static bool inCall = false;

  static bool get _fresh =>
      _token != null &&
      _tokenAt != null &&
      DateTime.now().difference(_tokenAt!) < const Duration(hours: 5);

  static Future<void> _fetchToken(String userId, String userName) async {
    final res = await http
        .post(
          Uri.parse("${ApiEndpoints.baseUrl}/rtc/token"),
          headers: _authHeaders(json: true),
          body: jsonEncode({"userId": userId, "name": userName}),
        )
        .timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) {
      throw Exception("Could not get class access (${res.statusCode})");
    }
    final data = jsonDecode(res.body);
    final token = data['token']?.toString() ?? '';
    if (token.isEmpty) throw Exception("Class token missing");
    _token = token;
    _apiKey = data['apiKey']?.toString() ?? _apiKey;
    _tokenAt = DateTime.now();
  }

  static Future<StreamVideo> clientFor({
    required String userId,
    required String userName,
  }) {
    final c = _client;
    if (c != null && _userId == userId && (_fresh || inCall)) {
      return Future.value(c);
    }
    return _pending ??= _create(userId, userName).whenComplete(() {
      _pending = null;
    });
  }

  static Future<StreamVideo> _create(String userId, String userName) async {
    if (!_fresh || _userId != userId) await _fetchToken(userId, userName);
    try {
      await StreamVideo.reset(disconnect: true);
    } catch (_) {}
    _client = StreamVideo(
      _apiKey,
      user: User.regular(userId: userId, name: userName),
      userToken: _token!,
      options: StreamVideoOptions(logPriority: svf.Priority.warning),
    );
    _userId = userId;
    return _client!;
  }

  /// Old API (kept so any other screen that still calls it keeps working)
  static Future<StreamVideo> getClient({
    required String userId,
    required String userName,
    required String token,
  }) async {
    if (_client != null && _userId == userId) return _client!;
    _token = token;
    _tokenAt = DateTime.now();
    try {
      await StreamVideo.reset(disconnect: true);
    } catch (_) {}
    _client = StreamVideo(
      _apiKey,
      user: User.regular(userId: userId, name: userName),
      userToken: token,
      options: StreamVideoOptions(logPriority: svf.Priority.warning),
    );
    _userId = userId;
    return _client!;
  }

  static Future<void> reset() async {
    try {
      await StreamVideo.reset(disconnect: true);
    } catch (_) {}
    _client = null;
    _userId = null;
    _token = null;
    _tokenAt = null;
    inCall = false;
  }
}

// =========================================================================
// 🌐 SAFE GLOBAL OVERLAY CONTROLLER (minimized class bubble)
// =========================================================================
class GlobalAudioOverlayController {
  static OverlayEntry? _overlayEntry;
  static StreamSubscription<CallState>? _endWatch; // ⚡ class ended while minimized
  static String? attendanceId; // today's attendance record of the open class
  static Call? currentCall;
  static String? currentUserId;
  static String? currentClassName;
  static LiveSessionWidget? activeWidgetRef;

  static void showOverlay(
    BuildContext context,
    Call call,
    String userId,
    String className, {
    LiveSessionWidget? widgetRef,
  }) {
    // already showing → nothing to do (an old, detached bubble is cleared)
    if (_overlayEntry != null && _overlayEntry!.mounted) return;
    _overlayEntry = null;

    // 🫧 Put the bubble on the APP's main overlay (not the class screen's),
    // so it stays when the class screen closes (back button / back swipe).
    final overlayState = Get.key.currentState?.overlay ?? Overlay.maybeOf(context, rootOverlay: true);
    if (overlayState == null) return;

    currentCall = call;
    currentUserId = userId;
    currentClassName = className;
    activeWidgetRef = widgetRef;

    _overlayEntry = OverlayEntry(
      builder: (context) => const FloatingAudioPiPWidget(),
    );

    overlayState.insert(_overlayEntry!);
    _watchAppLeave(); // 📲 left the app while minimized → come back to the CLASS screen

    // ⚡ The class screen is closed while minimized, so watch the class HERE:
    // trainer ends / removes the student → close the bubble at once.
    _endWatch?.cancel();
    _endWatch = call.state.asStream().listen((s) {
      if (s.endedAt != null || s.status.isDisconnected) {
        _closedWhileMinimized(call, ended: s.endedAt != null);
      }
    });
  }

  static Future<void> _closedWhileMinimized(Call call, {required bool ended}) async {
    if (ClassSwitcher.isSwitching(call) || !identical(call, currentCall)) return;
    removeOverlay();
    ClassSwitcher.stop();
    final id = attendanceId;
    attendanceId = null;
    if (id != null) {
      try {
        await http.post(
          Uri.parse(ApiEndpoints.leaveOnlineClass),
          headers: _authHeaders(json: true),
          body: jsonEncode({"attendanceId": id}),
        );
      } catch (_) {}
    }
    try {
      await call.leave();
    } catch (_) {}
    StreamManager.inCall = false;
    WakelockPlus.disable();
    Get.snackbar(
      ended ? "Class ended" : "Class closed",
      ended ? "The trainer ended the class." : "You were removed from the class or the connection was lost.",
      backgroundColor: AppColors.navy,
      colorText: Colors.white,
      snackPosition: SnackPosition.TOP,
      margin: const EdgeInsets.all(14),
    );
  }

  /// "English Stage 2 class" / "English Stage 1 Club" — what the minimized call is
  static String describe() {
    final r = activeWidgetRef;
    if (r == null) return currentClassName ?? 'a live class';
    final n = r.stage.replaceAll(RegExp(r'[^0-9]'), '');
    return r.type == 'club' ? '${r.language} Stage $n Club' : '${r.language} Stage $n class';
  }

  /// true when the minimized call is exactly this class / club
  static bool isSame(LiveSessionWidget w) {
    if (currentCall == null) return false;
    final r = activeWidgetRef;
    if (r == null) return true; // unknown → old behaviour (return to it)
    return r.type == w.type && r.language == w.language && r.stage == w.stage;
  }

  /// 🔁 Student chose another class / club (or Sir's special class) →
  /// close the minimized one properly: attendance "left", sound off, bubble gone.
  static Future<void> leaveMinimized() async {
    final call = currentCall;
    if (call == null) return;
    removeOverlay(); // stops the end-watch first, so no "class closed" message
    ClassSwitcher.stop();
    final id = attendanceId;
    attendanceId = null;
    if (id != null) {
      try {
        await http
            .post(
              Uri.parse(ApiEndpoints.leaveOnlineClass),
              headers: _authHeaders(json: true),
              body: jsonEncode({"attendanceId": id}),
            )
            .timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    try {
      await call.leave();
    } catch (_) {}
    activeWidgetRef = null;
    StreamManager.inCall = false;
    WakelockPlus.disable();
  }

  // -----------------------------------------------------------------------
  // 📲 BACK TO THE CLASS SCREEN AFTER LEAVING THE APP
  // Student minimized the class INSIDE the app (bubble), then went to
  // WhatsApp / Instagram / home screen (small window or not). Before: coming
  // back showed the app page with the bubble still there → students got
  // confused ("where is my class?"). Now: coming back opens the CLASS SCREEN.
  // (Minimizing inside the app to read study material still works the same —
  //  only leaving the WHOLE app brings the class screen back.)
  // -----------------------------------------------------------------------
  static AppLifecycleListener? _appLife;
  static bool _leftApp = false;

  static void _onPipChanged() {
    if (ClassPip.inPip.value) _leftApp = true; // app became the small window
  }

  static void _watchAppLeave() {
    _leftApp = false;
    if (_appLife != null) return;
    ClassPip.inPip.addListener(_onPipChanged);
    _appLife = AppLifecycleListener(
      onHide: () => _leftApp = true, // app went to the background
      onPause: () => _leftApp = true,
      onResume: () {
        if (!_leftApp) return; // e.g. only the notification shade was pulled down
        _leftApp = false;
        // next frame: the app is fully back (small window has grown to full size)
        WidgetsBinding.instance.addPostFrameCallback((_) => openClassScreen());
      },
    );
  }

  static void _stopWatchAppLeave() {
    _leftApp = false;
    ClassPip.inPip.removeListener(_onPipChanged);
    _appLife?.dispose();
    _appLife = null;
  }

  /// 🔼 Open the full class screen for the minimized class (same as tapping ⛶ on the bubble)
  static void openClassScreen() {
    final call = currentCall;
    final userId = currentUserId;
    if (call == null || userId == null || !StreamManager.inCall) return;
    final st = call.state.value;
    if (st.endedAt != null || st.status.isDisconnected) return; // class is over → nothing to open
    final me = st.callParticipants.firstWhereOrNull((p) => p.userId == userId);
    final muted = me != null ? !me.isAudioEnabled : true;
    final ref = activeWidgetRef;
    removeOverlay();
    // close any dialog / bottom sheet first, so the class opens on top cleanly
    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) Get.back();
    Get.to(() => StudentAudioRoomScreen(call: call, widgetRef: ref, userId: userId, initialMuted: muted));
  }

  static void removeOverlay() {
    _stopWatchAppLeave();
    _endWatch?.cancel();
    _endWatch = null;
    try {
      _overlayEntry?.remove();
    } catch (_) {}
    _overlayEntry = null;
    currentCall = null;
  }
}

class FloatingAudioPiPWidget extends StatefulWidget {
  const FloatingAudioPiPWidget({super.key});

  @override
  State<FloatingAudioPiPWidget> createState() => _FloatingAudioPiPWidgetState();
}

class _FloatingAudioPiPWidgetState extends State<FloatingAudioPiPWidget> {
  Offset _position = const Offset(16, 110);

  @override
  Widget build(BuildContext context) {
    final call = GlobalAudioOverlayController.currentCall;
    final userId = GlobalAudioOverlayController.currentUserId;
    final widgetRef = GlobalAudioOverlayController.activeWidgetRef;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color overlaySurface = isDark ? AppColors.darkSurface : Colors.white;
    final Color overlayText = isDark ? AppColors.darkText : AppColors.text;
    final Color accent = isDark ? AppColors.teal : AppColors.navy;

    if (call == null || userId == null) {
      return const SizedBox.shrink();
    }

    return Positioned(
      left: _position.dx,
      top: _position.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _position += details.delta;
          });
        },
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 240,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: overlaySurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: accent.withOpacity(isDark ? 0.55 : 0.22),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.38 : 0.16),
                  blurRadius: 24,
                  spreadRadius: 1,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: StreamBuilder<CallState>(
              stream: call.state.asStream(),
              initialData: call.state.value,
              builder: (context, snapshot) {
                final callState = snapshot.data ?? call.state.value;
                final participants = callState.callParticipants;
                final flags = ClassFlags.from(callState.custom);
                final bool canSpeak = flags.canSpeak(userId);

                final localParticipant = participants.firstWhereOrNull(
                  (p) => p.userId == userId,
                );
                final bool isMuted = localParticipant != null
                    ? !localParticipant.isAudioEnabled
                    : true;
                final speaker = participants.firstWhereOrNull(
                  (p) => p.isSpeaking,
                );

                String line = speaker != null
                    ? "🗣️ ${speaker.name} is speaking"
                    : "Audio connected";
                // 📶 my internet is weak → tell the student (also while minimized)
                final q = call.myQuality;
                final bool weak = q == NetQuality.poor || q == NetQuality.lost;
                if (weak) line = "📶 Your internet is weak — voice may break";
                if (flags.current == userId) {
                  line = "🎤 Your turn to practice!";
                } else if (flags.current.isNotEmpty) {
                  line = "🎤 ${flags.currentName} is practicing";
                }

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xff12B76A),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "LIVE CLASS",
                              style: GoogleFonts.poppins(
                                color: AppColors.success,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: () {
                            GlobalAudioOverlayController.removeOverlay();
                            Get.to(
                              () => StudentAudioRoomScreen(
                                call: call,
                                widgetRef: widgetRef,
                                userId: userId,
                                initialMuted: isMuted,
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: accent.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.fullscreen_rounded,
                              color: accent,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        line,
                        style: GoogleFonts.poppins(
                          color: weak ? AppColors.error : overlayText,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          if (isMuted && !canSpeak) {
                            Get.snackbar(
                              "Mic locked",
                              "Your trainer has muted everyone. Wait until you are allowed to speak.",
                              backgroundColor: AppColors.warning,
                              colorText: Colors.black,
                              snackPosition: SnackPosition.BOTTOM,
                              margin: const EdgeInsets.all(16),
                            );
                            return;
                          }
                          try {
                            await call.setMicrophoneEnabled(enabled: isMuted);
                          } catch (e) {
                            debugPrint("PiP Audio Toggle Error: $e");
                          }
                        },
                        icon: Icon(
                          isMuted
                              ? (canSpeak ? Icons.mic_off_rounded : Icons.lock_rounded)
                              : Icons.mic_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        label: Text(
                          isMuted ? (canSpeak ? "UNMUTE" : "MIC LOCKED") : "MUTE",
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isMuted
                              ? (canSpeak ? const Color(0xff2E90FA) : Colors.grey)
                              : Colors.orange,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// 🚀 LIVE SESSION ENTRY (join page)
// =========================================================================
// =========================================================================
// 🔀 SECTION MERGE — keeps the student in the RIGHT class by itself
//
// Admin merges Section B into A (B's trainer is absent):
//   • a B student already sitting in B's class is moved into A's class
//   • unmerge → moved back to B (as soon as B's trainer has started)
// Works while the class is full screen AND while it is minimized.
// The server decides the class (prepare-call), the app only follows it.
// =========================================================================
class ClassSwitcher {
  static Call? _call;
  static LiveSessionWidget? _ref;
  static String _userId = '';
  static dynamic _socket;
  static Timer? _attachTimer;
  static Timer? _pollTimer;
  static Timer? _debounce;
  static bool _busy = false;
  static Call? _switchingFrom;
  static final Random _rnd = Random();

  /// "A" while this student sits in another section's class (merge)
  static final RxnString mergedInto = RxnString();

  /// Unmerged, but the student's own trainer hasn't started yet → stays in the host class
  static final RxBool waitingForOwnClass = false.obs;

  static bool isSwitching(Call call) => identical(call, _switchingFrom);

  /// "Stream E1" (English stream merge) or "Stage 1" (Hindi stage merge)
  static String label(String into) {
    final u = into.toUpperCase().trim();
    if (u.startsWith('STAGE')) return 'Stage ${u.replaceAll(RegExp(r'[^0-9]'), '')}';
    return streamName(u);
  }

  static String _norm(Object? v) => (v ?? '').toString().toLowerCase().replaceAll(' ', '');

  static String get _ownSection {
    try {
      final u = Get.find<AuthController>().userData;
      return (u['onlineSection'] ?? u['section'] ?? '').toString().toUpperCase();
    } catch (_) {
      return '';
    }
  }

  static bool get _applies {
    final r = _ref;
    if (r == null || r.type != 'class') return false;
    final lang = r.language.toLowerCase();
    if (lang == 'hindi') return true; // 🔀 Hindi: admin can merge stages (Stage 2 → Stage 1)
    if (lang != 'english') return false;
    try {
      final mode = (Get.find<AuthController>().userData['mode'] ?? 'online').toString().toLowerCase();
      if (mode != 'online') return false; // offline: no sections
    } catch (_) {}
    return ['A', 'B', 'C', 'D', 'E'].contains(_ownSection);
  }

  /// Called by the class screen when the student is in a call.
  static void watch(Call call, LiveSessionWidget? ref, String userId, {String? mergedNow}) {
    if (ref != null) _ref = ref;
    _userId = userId;
    if (mergedNow != null) mergedInto.value = mergedNow.isEmpty ? null : mergedNow;
    if (identical(call, _call)) return;
    _call = call;
    if (!_applies) return;
    _attachSocket();
    _attachTimer?.cancel();
    _attachTimer = Timer.periodic(const Duration(seconds: 10), (_) => _attachSocket());
    _pollTimer?.cancel();
    // safety net if a socket message is missed — merges arrive LIVE by socket,
    // so once a minute is plenty (2,000 phones × every 30 s was 67 requests/second)
    _pollTimer = Timer.periodic(Duration(seconds: 60 + _rnd.nextInt(15)), (_) => check());
    Future.delayed(const Duration(seconds: 2), check);
  }

  /// Student left the class for good.
  static void stop() {
    _attachTimer?.cancel();
    _pollTimer?.cancel();
    _debounce?.cancel();
    _attachTimer = null;
    _pollTimer = null;
    try {
      _socket?.off('merge_updated', _onMerge);
      _socket?.off('class_started', _onStarted);
    } catch (_) {}
    _socket = null;
    _call = null;
    _busy = false;
    mergedInto.value = null;
    waitingForOwnClass.value = false;
  }

  static void _attachSocket() {
    if (!Get.isRegistered<AuthController>()) return;
    final s = Get.find<AuthController>().socket;
    if (s == null || identical(s, _socket)) return;
    try {
      _socket?.off('merge_updated', _onMerge);
      _socket?.off('class_started', _onStarted);
    } catch (_) {}
    _socket = s;
    s.on('merge_updated', _onMerge);
    s.on('class_started', _onStarted);
  }

  static bool _sameStage(dynamic data) {
    final r = _ref;
    if (r == null || data is! Map) return false;
    final lang = _norm(data['language']);
    if (lang.isNotEmpty && lang != _norm(r.language)) return false;
    return _norm(data['stage']) == _norm(r.stage);
  }

  static void _onMerge(dynamic data) {
    final r = _ref;
    if (r == null || data is! Map) return;
    // 🔀 Hindi stage merge: { language: Hindi, hostStage, guestStages: [...] }
    if (_norm(data['language']) == 'hindi') {
      if (_norm(r.language) != 'hindi') return;
      final my = _norm(r.stage);
      final host = _norm(data['hostStage']);
      final guests = (data['guestStages'] is List ? data['guestStages'] as List : const [])
          .map(_norm)
          .toList();
      if (my != host && !guests.contains(my)) return; // not my stage
      _debounce?.cancel();
      _debounce = Timer(Duration(milliseconds: 300 + _rnd.nextInt(1500)), check);
      return;
    }
    if (_norm(r.language) != 'english') return;
    if (!_sameStage(data)) return;
    final own = _ownSection;
    final host = (data['hostSection'] ?? '').toString().toUpperCase();
    final guests = (data['guestSections'] is List ? data['guestSections'] as List : const [])
        .map((e) => e.toString().toUpperCase())
        .toList();
    if (own != host && !guests.contains(own)) return; // not my section
    _debounce?.cancel();
    // small random wait → 40 phones don't all ask the server in the same second
    _debounce = Timer(Duration(milliseconds: 300 + _rnd.nextInt(1500)), check);
  }

  static void _onStarted(dynamic data) {
    if (!waitingForOwnClass.value || !_sameStage(data)) return;
    _debounce?.cancel();
    _debounce = Timer(Duration(milliseconds: 300 + _rnd.nextInt(1200)), check);
  }

  /// Ask the server which class this student belongs in right now.
  static Future<void> check() async {
    final call = _call;
    final r = _ref;
    if (_busy || call == null || r == null || !_applies) return;
    if (call.state.value.endedAt != null) return stop();
    _busy = true;
    try {
      final res = await http
          .post(
            Uri.parse("${ApiEndpoints.baseUrl}/rtc/prepare-call"),
            headers: _authHeaders(json: true),
            body: jsonEncode({
              "userId": _userId,
              "language": r.language,
              "stage": r.stage,
              "section": _ownSection.toLowerCase(),
              "type": r.type,
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return;
      final data = jsonDecode(res.body);
      if (data is! Map || data['assemblyActive'] == true) return;
      final callId = (data['callId'] ?? '').toString();
      final into = (data['mergedInto'] ?? '').toString();
      if (callId.isEmpty) return;

      if (callId == call.id) {
        mergedInto.value = into.isEmpty ? null : into;
        waitingForOwnClass.value = false;
        return;
      }
      if (data['started'] != true) {
        // e.g. unmerged, but Section B's trainer hasn't started yet → stay here for now
        waitingForOwnClass.value = into.isEmpty;
        return;
      }
      await _switchTo(callId, into);
    } catch (e) {
      debugPrint("Class switch check error: $e");
    } finally {
      _busy = false;
    }
  }

  static Future<void> _switchTo(String callId, String into) async {
    final old = _call;
    final r = _ref;
    if (old == null || r == null) return;
    _switchingFrom = old;
    final bool minimized = GlobalAudioOverlayController.currentCall != null;
    final userName = (() {
      try {
        return (Get.find<AuthController>().userData['name'] ?? 'Student').toString();
      } catch (_) {
        return 'Student';
      }
    })();

    try {
      final client = await StreamManager.clientFor(userId: _userId, userName: userName);
      try {
        await old.leave();
      } catch (_) {}

      Call next = client.makeCall(callType: StreamCallType.defaultType(), id: callId);
      await next.getOrCreate();
      var joined = await next.join(
        connectOptions: CallConnectOptions(camera: TrackOption.disabled(), microphone: TrackOption.disabled()),
      );
      if (joined.isFailure) {
        // couldn't enter the new class → go back into the old one
        debugPrint("Move failed: $joined");
        next = client.makeCall(callType: StreamCallType.defaultType(), id: old.id);
        await next.getOrCreate();
        joined = await next.join(
          connectOptions: CallConnectOptions(camera: TrackOption.disabled(), microphone: TrackOption.disabled()),
        );
        if (joined.isFailure) throw Exception("rejoin failed");
      }
      try {
        await next.setCameraEnabled(enabled: false);
        await next.setMicrophoneEnabled(enabled: false);
      } catch (_) {}

      _call = next;
      final moved = next.id == callId;
      if (moved) {
        mergedInto.value = into.isEmpty ? null : into;
        waitingForOwnClass.value = false;
      }

      if (minimized) {
        // keep the floating bubble — just point it at the new class
        GlobalAudioOverlayController.removeOverlay();
        final ctx = Get.overlayContext ?? Get.context;
        if (ctx != null) {
          GlobalAudioOverlayController.showOverlay(ctx, next, _userId, "Live Class", widgetRef: r);
        }
      } else {
        GlobalAudioOverlayController.removeOverlay();
        Get.until((route) => route.isFirst);
        Get.to(() => StudentAudioRoomScreen(call: next, widgetRef: r, userId: _userId, initialMuted: true));
      }

      if (moved) {
        HapticFeedback.mediumImpact();
        Get.snackbar(
          into.isNotEmpty ? "Moved to ${label(into)}'s class" : "Back in your own class",
          into.isNotEmpty
              ? "Your trainer is away today, so you join ${label(into)}'s class. Your attendance still counts for your own class."
              : "Your trainer is back. You're in your own class again.",
          backgroundColor: AppColors.navy,
          colorText: Colors.white,
          icon: const Icon(Icons.merge_type_rounded, color: Colors.white),
          snackPosition: SnackPosition.TOP,
          margin: const EdgeInsets.all(14),
          duration: const Duration(seconds: 5),
        );
      }
    } catch (e) {
      debugPrint("Class switch error: $e");
      Get.snackbar(
        "Please join again",
        "Your class changed (class merge). Open your stage and tap Join.",
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(14),
      );
      GlobalAudioOverlayController.removeOverlay();
      StreamManager.inCall = false;
      stop();
      Get.until((route) => route.isFirst);
    } finally {
      Future.delayed(const Duration(seconds: 3), () {
        if (identical(_switchingFrom, old)) _switchingFrom = null;
      });
    }
  }
}

class LiveSessionWidget extends StatefulWidget {
  final String language;
  final String stage;
  final String type;

  const LiveSessionWidget({
    super.key,
    required this.language,
    required this.stage,
    required this.type,
  });

  @override
  State<LiveSessionWidget> createState() => _LiveSessionWidgetState();
}

class _JoinFailed implements Exception {
  final String reason;
  const _JoinFailed(this.reason);
  @override
  String toString() => reason;
}

/// After a failed join, Stream finishes leaving the call a moment later and
/// stores the real reason in the call status. Wait for it (max 4 s).
Future<String> _joinFailReason(Call call, Object result) async {
  var status = "${call.state.value.status}";
  for (var i = 0; i < 40 && !status.contains('Disconnected'); i++) {
    await Future.delayed(const Duration(milliseconds: 100));
    status = "${call.state.value.status}";
  }
  final text = "$result | $status";
  return text.length > 600 ? text.substring(0, 600) : text;
}

class _ClassStatus {
  final String callId;
  final bool started;
  final String mergedInto; // "A" when this section is merged into Section A today
  const _ClassStatus(this.callId, this.started, [this.mergedInto = '']);
}

class _PreparedClass {
  final StreamVideo client;
  final String section; // effective section (after merges)
  const _PreparedClass(this.client, this.section);
}

class _LiveSessionWidgetState extends State<LiveSessionWidget> {
  final AuthController authController = Get.find<AuthController>();
  bool isLoading = false;
  bool joinMuted = true;
  Future<_PreparedClass>? _prep;
  bool _ready = false;
  String _mergedInto = ''; // last answer from the server

  bool get isDark => Get.isDarkMode;
  Color get accent => isDark ? AppColors.teal : AppColors.navy;
  Color get surface => isDark ? AppColors.darkSurface : AppColors.surface;
  Color get surface2 => isDark ? AppColors.darkSurface2 : AppColors.surfaceSoft;
  Color get textMain => isDark ? AppColors.darkText : AppColors.text;
  Color get textMuted =>
      isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  Color get borderColor => isDark ? AppColors.darkBorder : AppColors.border;

  String get _userId {
    final user = authController.userData;
    return (user['id'] ?? user['_id']).toString();
  }

  String get _userName =>
      (authController.userData['name'] ?? 'Student').toString();

  // 🗣 Club: one room for every section / timing of this stage, no batch time
  bool get _isClub => widget.type == 'club';
  String get _stageLabel =>
      'Stage ${widget.stage.replaceAll(RegExp(r'[^0-9]'), '')}';
  String get _clubTitle => '${widget.language} $_stageLabel Club';

  @override
  void initState() {
    super.initState();
    // not in THIS class yet → get ready (token, section) while the student reads
    if (!GlobalAudioOverlayController.isSame(widget)) _startPrepare();
  }

  // ⚡ Token, connection and section are fetched while the student reads
  // this page — in parallel — so "Join" is almost instant.
  void _startPrepare() {
    _ready = false;
    final f = _prepare();
    _prep = f;
    f.then(
      (_) {
        if (mounted) setState(() => _ready = true);
      },
      onError: (e) => debugPrint("Class prepare failed: $e"),
    );
  }

  Future<_PreparedClass> _prepare() async {
    final user = authController.userData;
    final String rawSection = (user['onlineSection'] ?? user['section'] ?? 'A')
        .toString()
        .toLowerCase();

    // 🔀 The server decides the class (own section, or the host section on a merge day)
    final client = await StreamManager.clientFor(userId: _userId, userName: _userName);
    return _PreparedClass(client, rawSection);
  }

  /// Asks the server for today's call id and whether the trainer has started.
  /// Guest sections (merged for the day) get the host section's call.
  Future<_ClassStatus> _classStatus(String section) async {
    // 📶 weak internet: one lost request is not a failure → try 3 times
    http.Response? res;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        res = await http
            .post(
              Uri.parse("${ApiEndpoints.baseUrl}/rtc/prepare-call"),
              headers: _authHeaders(json: true),
              body: jsonEncode({
                "userId": _userId,
                "language": widget.language,
                "stage": widget.stage,
                "section": section,
                "type": widget.type,
              }),
            )
            .timeout(const Duration(seconds: 20));
        if (res.statusCode < 500) break;
      } catch (e) {
        debugPrint("prepare-call try ${attempt + 1}/3: $e");
        if (attempt == 2) {
          throw _JoinFailed(
            "Your internet is too weak right now. Please move to a better signal "
            "(or switch Wi-Fi / mobile data) and tap Join again.",
          );
        }
      }
      await Future.delayed(Duration(seconds: 2 + attempt * 2));
    }
    if (res == null) throw _JoinFailed("Could not reach the server. Please tap Join again.");
    final data = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw _JoinFailed("Server: ${data['error'] ?? res.statusCode}");
    }
    if (data['memberError'] != null) debugPrint("Server memberError: ${data['memberError']}");
    return _ClassStatus(
      data['callId'].toString(),
      data['started'] == true,
      (data['mergedInto'] ?? '').toString().toUpperCase(),
    );
  }

  Future<void> _join() async {
    if (isLoading) return;
    setState(() => isLoading = true);

    try {
      _PreparedClass p;
      try {
        p = await (_prep ?? _prepare());
      } catch (_) {
        // First try failed (e.g. network blip) → one fresh attempt
        final retry = _prepare();
        _prep = retry;
        p = await retry;
      }

      // Checked at tap time: has the trainer started today's class?
      final status = await _classStatus(p.section);
      _mergedInto = status.mergedInto;
      if (!status.started) {
        _showNotStartedDialog();
        return;
      }
      final String callId = status.callId;

      // load the call → join → set the mic (Stream 1.5 order)
      final call = p.client.makeCall(
        callType: StreamCallType.defaultType(),
        id: callId,
      );
      // 🎙 Sir's special class (1,500+ people): only me + who is speaking on this
      // phone — not a list of every person rebuilt twice a second
      if (callId.startsWith('assembly_')) call.lightweight = true;
      final loaded = await call.getOrCreate();
      if (loaded.isFailure) debugPrint("getOrCreate failed: $loaded");

      // Stream retries 3 times inside join(). No extra retry here, so the
      // REAL reason is not overwritten.
      // 🎧 AUDIO ONLY: camera never turned on → no camera permission asked
      final result = await call.join(
        connectOptions: CallConnectOptions(
          camera: TrackOption.disabled(),
          microphone: joinMuted ? TrackOption.disabled() : TrackOption.enabled(),
        ),
      );
      if (result.isFailure) {
        final reason = await _joinFailReason(call, result);
        debugPrint("❌ JOIN FAILED: $reason");
        throw _JoinFailed(reason);
      }

      try {
        await call.setCameraEnabled(enabled: false); // audio class: never video
        await call.setMicrophoneEnabled(enabled: !joinMuted);
      } catch (_) {}

      GlobalAudioOverlayController.removeOverlay();
      ClassSwitcher.watch(call, widget, _userId, mergedNow: status.mergedInto);
      Get.to(
        () => StudentAudioRoomScreen(
          call: call,
          widgetRef: widget,
          userId: _userId,
          initialMuted: joinMuted,
        ),
      );
      if (status.mergedInto.isNotEmpty) {
        Get.snackbar(
          "Today you're in ${ClassSwitcher.label(status.mergedInto)}'s class",
          "Your trainer is away, so you join ${ClassSwitcher.label(status.mergedInto)}'s class. Attendance still counts for your own class.",
          backgroundColor: AppColors.navy,
          colorText: Colors.white,
          icon: const Icon(Icons.merge_type_rounded, color: Colors.white),
          snackPosition: SnackPosition.TOP,
          margin: const EdgeInsets.all(14),
          duration: const Duration(seconds: 5),
        );
      }
    } on SocketException {
      _showNoInternetSnackbar();
    } on TimeoutException {
      _showNoInternetSnackbar();
    } catch (e) {
      debugPrint("Join error: $e");
      final live = await _isClassLive();
      if (live == false) {
        // Most common reason: the trainer has not started the class yet
        _showNotStartedDialog();
      } else {
        final reason = e is _JoinFailed ? e.reason : e.toString();
        Get.snackbar(
          "Could not join",
          "Please try again in a moment.\n(${reason})",
          backgroundColor: AppColors.error,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          duration: const Duration(seconds: 12),
        );
      }
      _startPrepare();
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  /// true = trainer is live, false = class not started, null = unknown
  Future<bool?> _isClassLive() async {
    try {
      final res = await http
          .get(
            Uri.parse(
              "${ApiEndpoints.baseUrl}/live/user/get?language=${widget.language}&stage=${widget.stage.toLowerCase().replaceAll(' ', '')}&type=${widget.type}",
            ),
            headers: _authHeaders(),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) return true;
      if (res.statusCode == 404) return false;
    } catch (_) {}
    return null;
  }

  void _showNotStartedDialog() {
    Get.dialog(
      AlertDialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.schedule_rounded, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "Class not started yet",
                style: GoogleFonts.poppins(
                  color: textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          _isClub
              ? "The club opens when your club trainer is live. The trainer opens it during trainer hours — please try again a little later."
              : _ownSlot != null
              ? "${_mergedInto.isNotEmpty ? "Today you join ${ClassSwitcher.label(_mergedInto)}'s class. Its trainer" : "Your trainer"} hasn't started the class yet.\nYour class time is ${_ownSlot!.shortLabel}. Please join then."
              : "${_mergedInto.isNotEmpty ? "Today you join ${ClassSwitcher.label(_mergedInto)}'s class. Its trainer" : "Your trainer"} hasn't started the class yet. Please try again when the class starts.",
          style: GoogleFonts.poppins(color: textMuted, fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              "OK",
              style: GoogleFonts.poppins(color: accent, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // ⏰ Batch time: the student's own timing for this language + stage
  // ---------------------------------------------------------------------
  BatchSlot? get _ownSlot {
    if (_isClub) return null; // 🗣 clubs: join any time
    final user = authController.userData;
    final stageKey = widget.stage.toLowerCase().replaceAll(' ', '');
    final field = widget.language.toLowerCase() == 'hindi' ? 'hindiBatch' : 'englishBatch';
    final map = user[field];
    final perStage = map is Map ? map[stageKey] : null;
    return BatchSlots.find(perStage) ?? BatchSlots.find(user['batchTime']);
  }

  /// Same window as the server: 30 min before start → 15 min after the end
  bool get _outsideMyBatch {
    final slot = _ownSlot;
    if (slot == null) return false;
    final now = DateTime.now();
    final mins = now.hour * 60 + now.minute;
    return mins < slot.startMinutes - 30 || mins > slot.startMinutes + 90 + 15;
  }

  /// Sir's special class is running (also minimized) on this phone
  bool get _inSpecialClass =>
      Get.isRegistered<AssemblyCallController>() && Get.find<AssemblyCallController>().isActive;

  /// in ANOTHER class / club / special class → name of it, else null
  String? get _otherRoom {
    final ac = GlobalAudioOverlayController.currentCall;
    if (ac != null && !GlobalAudioOverlayController.isSame(widget)) {
      return GlobalAudioOverlayController.describe();
    }
    if (ac == null && _inSpecialClass) return "Sir's special class";
    return null;
  }

  /// 🔁 "Leave class & join club": close the other call first, then join this one
  Future<void> _switchAndJoin(String other) async {
    final target = _isClub ? 'the $_clubTitle' : 'this class';
    final ok = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _isClub ? 'Leave the class and join the club?' : 'Leave and join this class?',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w800, fontSize: 16.5),
        ),
        content: Text(
          'You are in $other now (minimized).\nIt will close, and you will join $target.',
          style: GoogleFonts.poppins(fontSize: 12.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('Stay', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.navy,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(_isClub ? 'Join club' : 'Join', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => isLoading = true);
    await GlobalAudioOverlayController.leaveMinimized();
    if (_inSpecialClass) {
      try {
        await Get.find<AssemblyCallController>().leave();
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() => isLoading = false);
    await _join();
  }

  Widget _otherRoomCard(String other) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.yellow.withOpacity(.16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.yellow.withOpacity(.55)),
        ),
        child: Row(
          children: [
            Icon(Icons.swap_horiz_rounded, color: textMain, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'You are in $other (minimized). Tap below to leave it and join ${_isClub ? 'this club' : 'this class'}.',
                style: GoogleFonts.poppins(color: textMain, fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.4),
              ),
            ),
          ],
        ),
      );

  void _returnToClass(Call call) {
    GlobalAudioOverlayController.removeOverlay();
    final me = call.state.value.callParticipants.firstWhereOrNull(
      (p) => p.userId == _userId,
    );
    final bool muted = !(me?.isAudioEnabled ?? false);
    Get.to(
      () => StudentAudioRoomScreen(
        call: call,
        widgetRef: widget,
        userId: _userId,
        initialMuted: muted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // in THIS class / club (minimized) → "Return"; in ANOTHER one → "Leave & join"
    final bool inCall = GlobalAudioOverlayController.isSame(widget);
    final Call? activeCall = inCall ? GlobalAudioOverlayController.currentCall : null;
    final String? otherRoom = inCall ? null : _otherRoom;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: textMain, size: 18),
          onPressed: () => Get.back(),
        ),
        title: Text(
          _isClub ? _clubTitle : "${widget.language} • ${widget.stage.toUpperCase()}",
          style: GoogleFonts.poppins(
            color: textMain,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            // Everything fits on one screen: compact cards on top, Join button
            // always visible at the bottom. (Scrolls only on very small phones.)
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _heroCard(inCall),
                        if (otherRoom != null) ...[
                          const SizedBox(height: 10),
                          _otherRoomCard(otherRoom),
                        ],
                        if (!inCall) ...[
                          if (_outsideMyBatch) ...[
                            const SizedBox(height: 10),
                            _otherBatchCard(),
                          ],
                          const SizedBox(height: 10),
                          _micChoice(),
                          const SizedBox(height: 10),
                          _rulesCard(),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: isLoading
                        ? null
                        : () {
                            final ac = activeCall;
                            if (ac != null) {
                              _returnToClass(ac);
                            } else if (otherRoom != null) {
                              _switchAndJoin(otherRoom);
                            } else {
                              _join();
                            }
                          },
                    icon: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            inCall
                                ? Icons.arrow_forward_rounded
                                : Icons.headset_mic_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                    label: Text(
                      isLoading
                          ? "Joining…"
                          : inCall
                          ? (_isClub ? "Return to the club" : "Return to live class")
                          : otherRoom != null
                          ? (_isClub ? "Leave class & join club" : "Leave & join this class")
                          : _isClub
                          ? "Join the club"
                          : _outsideMyBatch
                          ? "Join this class (other timing)"
                          : "Join live class",
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: inCall ? AppColors.success : accent,
                      disabledBackgroundColor: accent.withOpacity(.7),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heroCard(bool inCall) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.navy, AppColors.navy.withOpacity(.82)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withOpacity(.20),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              inCall ? Icons.headset_rounded : Icons.headset_mic_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isClub
                      ? (inCall ? "You're in the club" : "Speaking club")
                      : inCall ? "You're in a live class" : "Live audio class",
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                Text(
                  _isClub
                      ? "$_clubTitle • all streams & timings"
                      : "${widget.language} • ${widget.stage.toUpperCase()}",
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(.75),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: inCall || _ready
                              ? const Color(0xff12B76A)
                              : const Color(0xffF7DF55),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        inCall
                            ? "Connected"
                            : _ready
                            ? "Ready to join"
                            : "Getting ready…",
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _otherBatchCard() {
    final slot = _ownSlot;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(isDark ? .16 : .12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.warning.withOpacity(.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.schedule_rounded, color: AppColors.warning, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Not your class timing",
                  style: GoogleFonts.poppins(
                    color: textMain,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Your class is ${slot?.shortLabel ?? ''}. You can still join — attendance counts.",
                  style: GoogleFonts.poppins(
                    color: textMuted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _micChoice() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withOpacity(.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              joinMuted ? Icons.mic_off_rounded : Icons.mic_rounded,
              color: accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Join with mic off",
                  style: GoogleFonts.poppins(
                    color: textMain,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  "Recommended. Unmute when you want to speak.",
                  style: GoogleFonts.poppins(color: textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: joinMuted,
            activeColor: accent,
            onChanged: (v) => setState(() => joinMuted = v),
          ),
        ],
      ),
    );
  }

  Widget _rulesCard() {
    Widget rule(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                color: textMuted,
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: surface2,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          rule(Icons.lock_rounded,
              "Trainer may mute everyone — speak when allowed."),
          rule(Icons.record_voice_over_rounded,
              "In speaking practice you'll see “Your turn”."),
          if (_isClub)
            rule(Icons.groups_rounded,
                "Students given club access by their trainer or the admin meet here — practise speaking and improve your skill."),
          rule(Icons.phone_android_rounded,
              _isClub
                  ? "Club attendance is separate: minutes count while the app is open."
                  : "Keep the app open so attendance minutes count."),
        ],
      ),
    );
  }
}

// =========================================================================
// 🎧 STUDENT AUDIO ROOM
// =========================================================================
class StudentAudioRoomScreen extends StatefulWidget {
  final Call call;
  final LiveSessionWidget? widgetRef;
  final String userId;
  final bool initialMuted;

  const StudentAudioRoomScreen({
    super.key,
    required this.call,
    this.widgetRef,
    required this.userId,
    required this.initialMuted,
  });

  @override
  State<StudentAudioRoomScreen> createState() => _StudentAudioRoomScreenState();
}

class _StudentAudioRoomScreenState extends State<StudentAudioRoomScreen>
    with WidgetsBindingObserver {
  bool isToggling = false;
  bool _isPoorConnection = false;
  bool _isExiting = false;
  bool _seenSelf = false;

  String? _attendanceId;
  Timer? _syncTimer;
  Timer? _netTimer;
  Timer? _missingTimer;
  StreamSubscription<CallState>? _sub;

  ClassFlags? _lastFlags;
  DateTime? _lastForcedMute;
  String? _outsideBatchOwn; // set when the server says "not your batch"

  bool get isDark => Get.isDarkMode;
  Color get backgroundColor =>
      isDark ? AppColors.darkBackground : AppColors.background;
  Color get cardColor => isDark ? AppColors.darkSurface : AppColors.surface;
  Color get accent => isDark ? AppColors.teal : AppColors.navy;
  Color get roomText => isDark ? AppColors.darkText : AppColors.text;
  Color get roomSecondary =>
      isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  Color get roomBorder => isDark ? AppColors.darkBorder : AppColors.border;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable();
    StreamManager.inCall = true;

    _recordOnlineJoin();

    _sub = widget.call.state.asStream().listen(_onCallState);
    _onCallState(widget.call.state.value);

    // ✋ raise hand + ask the trainer
    StudentClassChat.instance.attach(widget.call);
    StudentClassChat.instance.onNotice = (text, kind) {
      if (!mounted) return;
      _notice(
        text,
        kind == 'msg' ? Icons.chat_bubble_rounded : (kind == 'ok' ? Icons.mic_rounded : Icons.pan_tool_alt_rounded),
        kind == 'ok' ? AppColors.success : AppColors.navy,
      );
    };

    // 🔀 admin merges / unmerges sections → move to the right class by itself
    ClassSwitcher.watch(widget.call, widget.widgetRef, widget.userId);

    // 👀 manager joins from the admin portal → "Manager <name> joined the class"
    _seenWatchers = widget.call.watchers.value.toSet();
    widget.call.watchers.addListener(_onWatchers);

    _netTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
      final connected = await _checkInternetConnection();
      if (mounted && connected == _isPoorConnection) {
        setState(() => _isPoorConnection = !connected);
      }
    });
  }

  @override
  void dispose() {
    StudentClassChat.instance.onNotice = null; // minimized: hand + messages stay
    widget.call.watchers.removeListener(_onWatchers);
    _sub?.cancel();
    _syncTimer?.cancel();
    _netTimer?.cancel();
    _missingTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _bubbleIfStillInClass(); // 🫧 class still running → bubble on the home page
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Call state: end/kick detection, mic-lock enforcement, notifications
  // ---------------------------------------------------------------------
  void _onCallState(CallState s) {
    if (!mounted || _isExiting) return;
    if (ClassSwitcher.isSwitching(widget.call)) return; // moving to another class — not a real exit

    if (s.endedAt != null) {
      _handleClassExit(message: "The trainer ended the class.");
      return;
    }

    // ⚡ "disconnected" is final: removed by the trainer / class closed / no internet
    // for 3 minutes (shorter drops are fixed by joining again by itself).
    if (s.status.isDisconnected) {
      _handleClassExit(message: "You were removed from the class or the connection was lost.");
      return;
    }

    final me = s.callParticipants.firstWhereOrNull(
      (p) => p.userId == widget.userId,
    );
    // 🛟 joining again after a network drop → nobody is "missing", just wait
    if (!s.status.isConnected) {
      _missingTimer?.cancel();
      _missingTimer = null;
      return;
    }
    if (me != null) {
      _seenSelf = true;
      _missingTimer?.cancel();
      _missingTimer = null;
    } else if ((_seenSelf || s.status.isDisconnected) && _missingTimer == null) {
      // Short network blips can hide us for a moment — wait before leaving
      _missingTimer = Timer(const Duration(seconds: 5), () {
        final still = widget.call.state.value.callParticipants.any(
          (p) => p.userId == widget.userId,
        );
        if (!still) {
          _handleClassExit(
            message: "You were removed from the class or the connection was lost.",
          );
        }
      });
    }

    final flags = ClassFlags.from(s.custom);
    final canSpeak = flags.canSpeak(widget.userId);

    // 🔒 Locked by the trainer → keep the mic off
    if (!canSpeak && me != null && me.isAudioEnabled) {
      final now = DateTime.now();
      if (_lastForcedMute == null ||
          now.difference(_lastForcedMute!).inMilliseconds > 1500) {
        _lastForcedMute = now;
        widget.call.setMicrophoneEnabled(enabled: false);
      }
    }

    final prev = _lastFlags;
    if (prev != null) {
      final bool couldSpeak = prev.canSpeak(widget.userId);
      if (flags.current == widget.userId && prev.current != widget.userId) {
        HapticFeedback.heavyImpact();
        _notice(
          "Your turn to practice! Tap the mic and speak.",
          Icons.record_voice_over_rounded,
          AppColors.success,
        );
      } else if (flags.next == widget.userId && prev.next != widget.userId) {
        _notice("You're next — get ready.", Icons.hourglass_top_rounded, AppColors.warning);
      } else if (flags.micLocked && !prev.micLocked && !canSpeak) {
        _notice(
          "Trainer muted everyone. You can speak when allowed.",
          Icons.lock_rounded,
          AppColors.warning,
        );
      } else if (!flags.micLocked && prev.micLocked) {
        _notice("Mics unlocked — you can speak now.", Icons.lock_open_rounded, AppColors.success);
      } else if (flags.micLocked && canSpeak && !couldSpeak) {
        _notice("The trainer allowed you to speak. Tap the mic.", Icons.mic_rounded, AppColors.success);
      }
    }
    _lastFlags = flags;
  }

  Set<String> _seenWatchers = {};

  void _onWatchers() {
    final now = widget.call.watchers.value.toSet();
    for (final name in now.difference(_seenWatchers)) {
      _notice('Manager $name joined the class', Icons.visibility_rounded, AppColors.navy);
    }
    _seenWatchers = now;
  }

  void _notice(String text, IconData icon, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: color,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 110),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Row(
            children: [
              Icon(icon, color: Colors.white, size: 19),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  // ---------------------------------------------------------------------
  // Attendance: join → sync every minute → leave (server counts minutes)
  // ---------------------------------------------------------------------
  Future<void> _recordOnlineJoin() async {
    try {
      // 📶 weak internet: one lost request must not mean "absent" → try up to 4 times
      http.Response? res;
      for (var attempt = 0; attempt < 4; attempt++) {
        try {
          res = await http
              .post(
                Uri.parse(ApiEndpoints.joinOnlineClass),
                headers: _authHeaders(json: true),
                body: jsonEncode({
                  "userId": widget.userId,
                  "language": widget.widgetRef?.language ?? "English",
                  "stage": widget.widgetRef?.stage ?? "stage1",
                  // 🗣 club → separate club attendance (no batch timing)
                  if (widget.widgetRef?.type == 'club') "type": "club",
                }),
              )
              .timeout(const Duration(seconds: 20));
          if (res.statusCode < 500) break;
        } catch (e) {
          debugPrint("attendance join try ${attempt + 1}/4: $e");
        }
        if (!mounted) return;
        await Future.delayed(Duration(seconds: 3 * (attempt + 1)));
      }
      if (res == null) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['outsideBatch'] == true && mounted) {
          // Another timing: attendance still counts, shown as "joined another timing"
          setState(() => _outsideBatchOwn = data['ownBatch']?.toString() ?? '');
        }
        _attendanceId = data['attendanceId']?.toString();
        GlobalAudioOverlayController.attendanceId = _attendanceId; // minimized class can close it
        if (_attendanceId == null || _attendanceId!.isEmpty) return;
        _syncTimer?.cancel();
        _syncTimer = Timer.periodic(const Duration(minutes: 1), (_) => _syncOnline());
      } else {
        debugPrint("Record Join failed: ${res.statusCode} ${res.body}");
      }
    } catch (e) {
      debugPrint("Record Join Error: $e");
    }
  }

  Future<void> _syncOnline() async {
    final id = _attendanceId;
    if (id == null) return;
    try {
      await http.post(
        Uri.parse(ApiEndpoints.syncOnlineClass),
        headers: _authHeaders(json: true),
        body: jsonEncode({"attendanceId": id}),
      );
    } catch (e) {
      debugPrint("Sync Error: $e");
    }
  }

  Future<void> _recordOnlineLeave() async {
    _syncTimer?.cancel();
    final id = _attendanceId;
    _attendanceId = null;
    GlobalAudioOverlayController.attendanceId = null;
    if (id == null) return;
    try {
      await http.post(
        Uri.parse(ApiEndpoints.leaveOnlineClass),
        headers: _authHeaders(json: true),
        body: jsonEncode({"attendanceId": id}),
      );
    } catch (e) {
      debugPrint("Record Leave Error: $e");
    }
  }

  void _navigateToHome() {
    String lang = widget.widgetRef?.language ?? '';
    if (lang.isEmpty) {
      try {
        lang = Get.find<AuthController>().userData['language']?.toString() ?? 'english';
      } catch (_) {
        lang = 'english';
      }
    }
    final int tabIndex = (lang.toLowerCase() == 'hindi') ? 1 : 0;
    Get.offAll(() => MainNavigationScreen(initialIndex: tabIndex));
  }

  Future<void> _handleClassExit({String? message}) async {
    if (_isExiting || ClassSwitcher.isSwitching(widget.call)) return;
    _isExiting = true;
    ClassSwitcher.stop();
    _missingTimer?.cancel();
    StudentClassChat.instance.detach();

    await _recordOnlineLeave();
    WakelockPlus.disable();
    StreamManager.inCall = false;
    GlobalAudioOverlayController.removeOverlay();
    try {
      await widget.call.leave();
    } catch (_) {}

    if (mounted) {
      _navigateToHome();
      if (message != null) {
        Get.snackbar(
          "Class Ended",
          message,
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // 🛟 Other app / WhatsApp / phone call: the class keeps running in the
    // background (no "Leaving class?" popup any more). Back → refresh the screen.
    if (state == AppLifecycleState.resumed && mounted) setState(() {});
  }

  Future<void> _toggleMic(bool isCurrentlyMuted, bool canSpeak) async {
    if (isCurrentlyMuted && !canSpeak) {
      HapticFeedback.lightImpact();
      _notice(
        "Your trainer has locked the mics. Wait until you're allowed to speak.",
        Icons.lock_rounded,
        AppColors.warning,
      );
      return;
    }
    setState(() => isToggling = true);
    try {
      await widget.call.setMicrophoneEnabled(enabled: isCurrentlyMuted);
    } catch (e) {
      debugPrint("Mic Toggle Error: $e");
    } finally {
      if (mounted) setState(() => isToggling = false);
    }
  }

  // 🫧 Minimize: back button, back SWIPE (left or right edge), arrow or
  // "Minimize" → bubble first, then home. The class keeps running.
  bool _minimizing = false;

  void _minimize() {
    if (_minimizing || _isExiting) return;
    _minimizing = true;
    GlobalAudioOverlayController.showOverlay(
      context,
      widget.call,
      widget.userId,
      "Live Class",
      widgetRef: widget.widgetRef,
    );
    // go home on the next frame (never in the middle of the back gesture)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.until((route) => route.isFirst);
    });
  }

  /// Safety net: the class screen closed some other way while the class is
  /// still running → show the bubble anyway, so the student can always get back.
  void _bubbleIfStillInClass() {
    if (_isExiting || ClassSwitcher.isSwitching(widget.call)) return;
    if (!StreamManager.inCall || GlobalAudioOverlayController.currentCall != null) return;
    final s = widget.call.state.value;
    if (s.endedAt != null || s.status.isDisconnected) return;
    final call = widget.call;
    final userId = widget.userId;
    final ref = widget.widgetRef;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (GlobalAudioOverlayController.currentCall != null || !StreamManager.inCall) return;
      final st = call.state.value;
      if (st.endedAt != null || st.status.isDisconnected) return;
      final ctx = Get.overlayContext ?? Get.context;
      if (ctx == null) return;
      GlobalAudioOverlayController.showOverlay(ctx, call, userId, "Live Class", widgetRef: ref);
    });
  }

  void _confirmLeaveClass() {
    Get.dialog(
      AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Leave class?",
          style: GoogleFonts.poppins(
            color: roomText,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        content: Text(
          "Are you sure you want to leave this live class?",
          style: GoogleFonts.poppins(color: roomSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              "Cancel",
              style: GoogleFonts.poppins(
                color: roomSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              Get.back();
              await _handleClassExit();
            },
            child: Text(
              "Leave",
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final sessionTitle = widget.widgetRef != null
        ? "${widget.widgetRef!.language} • ${widget.widgetRef!.stage.toUpperCase()}"
        : "Live Class";

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _minimize();
      },
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: cardColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: "Minimize",
            icon: Icon(Icons.keyboard_arrow_down_rounded, color: roomText, size: 28),
            onPressed: _minimize,
          ),
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sessionTitle,
                style: GoogleFonts.poppins(
                  color: roomText,
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xff12B76A),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    "Live audio",
                    style: GoogleFonts.poppins(
                      color: AppColors.success,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            // 🔊 Speaker / Phone (ear) / Bluetooth / Headphones + volume
            ClassSoundButton(color: roomText),
            const SizedBox(width: 6),
          ],
        ),
        body: StreamBuilder<CallState>(
          stream: widget.call.state.asStream(),
          initialData: widget.call.state.value,
          builder: (context, snapshot) {
            final callState = snapshot.data ?? widget.call.state.value;

            final seen = <String>{};
            final participants = callState.callParticipants
                .where((p) => seen.add(p.userId))
                .toList();

            final flags = ClassFlags.from(callState.custom);
            final bool canSpeak = flags.canSpeak(widget.userId);

            final me = participants.firstWhereOrNull(
              (p) => p.userId == widget.userId,
            );
            final bool isMuted = me != null ? !me.isAudioEnabled : widget.initialMuted;

            final teachers = participants.where((p) => p.roles.contains('admin')).toList();
            final others = participants
                .where((p) => !p.roles.contains('admin') && p.userId != widget.userId)
                .toList()
              ..sort((a, b) {
                if (a.isSpeaking != b.isSpeaking) return a.isSpeaking ? -1 : 1;
                return a.name.toLowerCase().compareTo(b.name.toLowerCase());
              });

            return LayoutBuilder(
              builder: (context, box) {
                // 🪟 small floating window (or switching to / from it): the screen is
                // only ~180×70 px for a moment → show nothing instead of the full
                // classroom (that caused "RenderFlex overflowed" on minimize / back)
                if (box.maxHeight < 260 || box.maxWidth < 220) {
                  return const SizedBox.shrink();
                }
                return SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    children: [
                      Obx(() {
                        final into = ClassSwitcher.mergedInto.value;
                        if (ClassSwitcher.waitingForOwnClass.value) {
                          return _banner(
                            Icons.hourglass_top_rounded,
                            "Your class is unmerged. You'll move to your own class as soon as your trainer starts it.",
                            AppColors.warning,
                          );
                        }
                        if (into == null || into.isEmpty) return const SizedBox.shrink();
                        return _banner(
                          Icons.merge_type_rounded,
                          "Class merge: you're in ${ClassSwitcher.label(into)}'s class today. Attendance counts for your own class.",
                          AppColors.navy,
                        );
                      }),
                      // 👀 manager watching from the admin portal
                      ValueListenableBuilder<List<String>>(
                        valueListenable: widget.call.watchers,
                        builder: (_, names, __) => names.isEmpty
                            ? const SizedBox.shrink()
                            : _banner(
                                Icons.visibility_rounded,
                                names.length == 1
                                    ? 'Manager ${names.first} is watching the class'
                                    : 'Managers ${names.join(', ')} are watching the class',
                                AppColors.navy,
                              ),
                      ),
                      if (_outsideBatchOwn != null)
                        _banner(
                          Icons.info_outline_rounded,
                          "Joined another timing — your batch is ${BatchSlots.shortOf(_outsideBatchOwn, fallback: 'another time')}. Attendance counted.",
                          AppColors.warning,
                        ),
                      // 🛟 connection lost → the app joins the class again by itself
                      if (callState.status.isReconnecting)
                        _banner(Icons.sync_rounded, "Connection lost — joining your class again…", Colors.orange.shade700)
                      else if (_isPoorConnection || (me?.weakNet ?? false))
                        _banner(Icons.signal_wifi_bad_rounded,
                            "Your internet is weak. The voice may break — move to a better signal.", Colors.orange.shade800)
                      else if (teachers.any((t) => t.weakNet))
                        _banner(Icons.signal_wifi_bad_rounded,
                            "Trainer's internet is weak. The voice may break for a moment.", Colors.orange.shade800),
                      Expanded(
                        child: ListView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                          children: [
                            _practiceCard(flags),
                            if (flags.micLocked) ...[
                              _lockCard(canSpeak),
                              const SizedBox(height: 12),
                            ],
                            for (final t in teachers.take(4)) ...[
                              _trainerCard(t),
                              const SizedBox(height: 14),
                            ],
                            Row(
                              children: [
                                Text(
                                  "Classmates",
                                  style: GoogleFonts.poppins(
                                    color: roomText,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "${widget.call.lightweight ? widget.call.peopleCount : others.length + 1}",
                                  style: GoogleFonts.poppins(
                                    color: roomSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 12,
                              children: [
                                if (me != null) _personBubble(me, flags, isMe: true),
                                // big class: max 80 bubbles (1,500 bubbles froze cheap phones)
                                ...others.take(80).map((p) => _personBubble(p, flags)),
                              ],
                            ),
                            if (others.length > 80)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(
                                  "+ ${others.length - 80} more in class",
                                  style: GoogleFonts.poppins(color: roomSecondary, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ),
                          ],
                        ),
                      ),
                      _bottomBar(isMuted, canSpeak),
                    ],
                  ),
                ),
              ),
            );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _banner(IconData icon, String text, Color color) {
    return Container(
      width: double.infinity,
      color: color,
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 15),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _practiceCard(ClassFlags f) {
    if (f.current.isEmpty) return const SizedBox.shrink();

    final bool myTurn = f.current == widget.userId;
    final bool imNext = f.next == widget.userId;

    final List<Color> colors = myTurn
        ? [AppColors.success, const Color(0xff0E9384)]
        : imNext
        ? [const Color(0xffF5B83D), const Color(0xffE59E1B)]
        : [AppColors.navy, AppColors.navy.withOpacity(.85)];

    final String title = myTurn
        ? "Your turn to practice!"
        : imNext
        ? "You're next — get ready"
        : "${f.currentName} is practicing";
    final String subtitle = myTurn
        ? "Tap the mic below and speak. Your trainer is listening."
        : imNext
        ? "${f.currentName} is speaking now. You'll be called after."
        : (f.nextName.isNotEmpty ? "Next: ${f.nextName}" : "Listen and learn");

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors.first.withOpacity(.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              myTurn
                  ? Icons.mic_rounded
                  : imNext
                  ? Icons.hourglass_top_rounded
                  : Icons.record_voice_over_rounded,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(.88),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (f.total > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "${f.done}/${f.total}",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _lockCard(bool canSpeak) {
    final Color c = canSpeak ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: c.withOpacity(isDark ? .16 : .10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.withOpacity(.35)),
      ),
      child: Row(
        children: [
          Icon(canSpeak ? Icons.lock_open_rounded : Icons.lock_rounded, color: c, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              canSpeak
                  ? "The trainer allowed you to speak."
                  : "Mics are locked by the trainer. You can speak when allowed.",
              style: GoogleFonts.poppins(
                color: roomText,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _trainerCard(CallParticipantState t) {
    final bool speaking = t.isSpeaking;
    final String name = t.name.trim().isEmpty ? 'Trainer' : t.name.trim();
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: speaking ? AppColors.teal : roomBorder,
          width: speaking ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          // 🎓 trainers show the Let's Speak logo (students know who the trainer is)
          TrainerLogoAvatar(radius: 26, ring: speaking),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: roomText,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  t.weakNet ? "Trainer • weak internet" : (speaking ? "Trainer • speaking" : "Trainer"),
                  style: GoogleFonts.poppins(
                    color: t.weakNet ? AppColors.error : (speaking ? AppColors.teal : roomSecondary),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            t.isAudioEnabled ? Icons.mic_rounded : Icons.mic_off_rounded,
            color: t.isAudioEnabled ? AppColors.success : AppColors.error,
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _personBubble(CallParticipantState p, ClassFlags f, {bool isMe = false}) {
    final String name = isMe
        ? "You"
        : (p.name.trim().isEmpty ? "Student" : p.name.trim().split(' ').first);
    final bool speaking = p.isSpeaking;
    final bool practicing = f.current == p.userId;
    final bool micOn = p.isAudioEnabled;

    return SizedBox(
      width: 72,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              _avatar(
                p.name.trim().isEmpty ? "S" : p.name,
                24,
                ring: speaking || practicing,
                ringColor: practicing && !speaking ? const Color(0xffF5B83D) : AppColors.teal,
                color: isMe ? AppColors.teal : null,
              ),
              if (p.weakNet) // 📶 weak internet
                const Positioned(left: -3, top: -3, child: WeakNetDot(size: 18)),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 19,
                  height: 19,
                  decoration: BoxDecoration(
                    color: cardColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: roomBorder),
                  ),
                  child: Icon(
                    micOn ? Icons.mic_rounded : Icons.mic_off_rounded,
                    size: 11,
                    color: micOn ? AppColors.success : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: roomText,
              fontSize: 10.5,
              fontWeight: isMe ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar(
    String name,
    double radius, {
    bool ring = false,
    Color? ringColor,
    Color? color,
  }) {
    const palette = [
      Color(0xFF155A88),
      Color(0xFF7A5AF8),
      Color(0xFF0E9384),
      Color(0xFFDD6B20),
      Color(0xFFC11574),
      Color(0xFF4E5BA6),
    ];
    int sum = 0;
    for (final c in name.codeUnits) {
      sum += c;
    }
    final Color base = color ?? palette[sum % palette.length];
    final String initial = name.trim().isEmpty ? "?" : name.trim()[0].toUpperCase();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.all(ring ? 2 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: ring ? Border.all(color: ringColor ?? AppColors.teal, width: 2.5) : null,
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: base.withOpacity(isDark ? .30 : .14),
        child: Text(
          initial,
          style: GoogleFonts.poppins(
            color: isDark ? Colors.white : base,
            fontSize: radius * .78,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _bottomBar(bool isMuted, bool canSpeak) {
    final bool locked = isMuted && !canSpeak;
    final Color micColor = locked
        ? Colors.grey
        : isMuted
        ? accent
        : AppColors.success;

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 12, 6, 12),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border(top: BorderSide(color: roomBorder)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end, // every label on one line, same baseline
        children: [
          Expanded(child: _sideButton(Icons.picture_in_picture_alt_rounded, "Minimize", accent, _minimize)),
          Expanded(child: _handButton()),
          Expanded(
            flex: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: isToggling ? null : () => _toggleMic(isMuted, canSpeak),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: micColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: micColor.withOpacity(.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: isToggling
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            locked
                                ? Icons.lock_rounded
                                : isMuted
                                ? Icons.mic_off_rounded
                                : Icons.mic_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    locked
                        ? "Mic locked"
                        : isMuted
                        ? "Tap to speak"
                        : "Live • tap to mute",
                    maxLines: 1,
                    style: GoogleFonts.poppins(
                      color: isMuted ? roomText : AppColors.success,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _chatButton()),
          Expanded(child: _sideButton(Icons.call_end_rounded, "Leave", AppColors.error, _confirmLeaveClass)),
        ],
      ),
    );
  }

  // ✋ Raise / lower hand
  Widget _handButton() {
    return Obx(() {
      final up = StudentClassChat.instance.handUp.value;
      return _sideButton(
        up ? Icons.pan_tool_rounded : Icons.pan_tool_outlined,
        up ? "Hand up" : "Raise hand",
        up ? AppColors.warning : accent,
        () async {
          final err = await StudentClassChat.instance.toggleHand();
          if (err != null) {
            _notice(err, Icons.info_outline_rounded, AppColors.warning);
          } else if (StudentClassChat.instance.handUp.value) {
            _notice("Hand raised ✋ Your trainer can see it.", Icons.pan_tool_rounded, AppColors.navy);
          }
        },
        filled: up,
      );
    });
  }

  // 💬 Ask the trainer (red number = new message from the trainer)
  Widget _chatButton() {
    return Obx(() {
      final n = StudentClassChat.instance.unread.value;
      return _sideButton(
        Icons.chat_bubble_outline_rounded,
        "Ask",
        accent,
        () => showStudentChatSheet(context),
        badge: n,
      );
    });
  }

  /// One bottom-bar button: round icon + one-line label (all buttons line up)
  Widget _sideButton(IconData icon, String label, Color color, VoidCallback onTap,
      {bool filled = false, int badge = 0}) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: filled ? color : color.withOpacity(.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: filled ? Colors.white : color, size: 21),
                ),
                if (badge > 0)
                  Positioned(
                    right: -4,
                    top: -3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: cardColor, width: 1.5),
                      ),
                      child: Text(
                        badge > 9 ? "9+" : "$badge",
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: GoogleFonts.poppins(
                  color: filled ? color : roomSecondary,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}