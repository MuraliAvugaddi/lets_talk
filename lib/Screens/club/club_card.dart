import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/Screens/app_colors.dart';
import 'package:lets_talk/Screens/widgets/LiveSessionWidget.dart';
import 'package:lets_talk/apis/api_endpoint.dart';
import 'package:lets_talk/apis/api_headers.dart';

/// 🗣 Club of this student's CURRENT stage (from the server)
class ClubInfo {
  final String language;
  final String stage;
  final String title;
  final bool live;
  final String trainer;
  final String hours;
  final int minutesToday;
  final String grantedBy;

  const ClubInfo({
    required this.language,
    required this.stage,
    required this.title,
    required this.live,
    required this.trainer,
    required this.hours,
    required this.minutesToday,
    this.grantedBy = '',
  });

  factory ClubInfo.fromJson(Map j) => ClubInfo(
    language: (j['language'] ?? 'English').toString(),
    stage: (j['stage'] ?? 'stage1').toString(),
    title: (j['title'] ?? 'Club').toString(),
    live: j['live'] == true,
    trainer: (j['trainer'] ?? '').toString(),
    hours: (j['hours'] ?? '').toString(),
    minutesToday: (j['minutesToday'] is num)
        ? (j['minutesToday'] as num).toInt()
        : 0,
    grantedBy: (j['grantedBy'] ?? '').toString(),
  );

  String get stageLabel => 'Stage ${stage.replaceAll(RegExp(r'[^0-9]'), '')}';

  /// card title: "Club-3 | English" / "Club-3 | Hindi"
  String get cardTitle =>
      'Club-${stage.replaceAll(RegExp(r'[^0-9]'), '')} | ${language.toLowerCase() == 'hindi' ? 'Hindi' : 'English'}';
}

/// 🗣 SPEAKING CLUB card on the English / Hindi home screen.
///
/// • Shown ONLY when the student's trainer or the admin gave them access to a
///   club (Stage 1–5). No access → nothing is shown at all.
/// • Access given / removed → the card appears / disappears at once
///   (socket "club_access") and the student also gets a notification.
/// • Open only while the club trainer is live (trainer hours). Shows "LIVE"
///   the moment the trainer starts (socket "club_live"), otherwise checks
///   every 45 seconds while the home screen is open.
/// • No club for this language (stage not open / finished) → nothing is shown.
class ClubCard extends StatefulWidget {
  final String language; // "English" | "Hindi"
  const ClubCard({super.key, required this.language});

  @override
  State<ClubCard> createState() => _ClubCardState();
}

class _ClubCardState extends State<ClubCard> with WidgetsBindingObserver {
  ClubInfo? _club;
  bool _loaded = false;
  Timer? _poll;
  dynamic _socket;

  // 🌙 follow the app's theme (light / dark) — read from the context in build()
  bool _isDark = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _poll = Timer.periodic(const Duration(seconds: 45), (_) => _load());
    _attachSocket();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    try {
      _socket?.off('club_live', _onClubLive);
      _socket?.off('club_access', _onClubAccess);
    } catch (_) {}
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  void _attachSocket() {
    try {
      if (!Get.isRegistered<AuthController>()) return;
      final s = Get.find<AuthController>().socket;
      if (s == null) return;
      _socket = s;
      s.on('club_live', _onClubLive);
      s.on('club_access', _onClubAccess);
    } catch (_) {}
  }

  void _onClubAccess(dynamic data) {
    if (data is Map &&
        (data['language'] ?? '').toString().toLowerCase() !=
            widget.language.toLowerCase())
      return;
    _load();
  }

  void _onClubLive(dynamic data) {
    final c = _club;
    if (c == null || data is! Map) return;
    final lang = (data['language'] ?? '').toString().toLowerCase();
    final stage = (data['stage'] ?? '').toString().toLowerCase();
    if (lang == c.language.toLowerCase() && stage == c.stage.toLowerCase())
      _load();
  }

  Future<void> _load() async {
    try {
      final res = await http
          .get(
            Uri.parse('${ApiEndpoints.baseUrl}/clubs/mine'),
            headers: ApiHeaders.auth(),
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) {
        if (mounted && !_loaded) setState(() => _loaded = true);
        return;
      }
      final data = jsonDecode(res.body);
      final list = (data is Map && data['clubs'] is List)
          ? data['clubs'] as List
          : const [];
      ClubInfo? mine;
      for (final j in list) {
        if (j is Map &&
            (j['language'] ?? '').toString().toLowerCase() ==
                widget.language.toLowerCase()) {
          mine = ClubInfo.fromJson(j);
        }
      }
      if (!mounted) return;
      setState(() {
        _club = mine;
        _loaded = true;
      });
    } catch (_) {
      if (mounted && !_loaded) setState(() => _loaded = true);
    }
  }

  void _open() {
    final c = _club;
    if (c == null) return;
    Get.to(
      () =>
          LiveSessionWidget(language: c.language, stage: c.stage, type: 'club'),
    )?.then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    _isDark = Theme.of(context).brightness == Brightness.dark;
    final c = _club;
    if (!_loaded || c == null) return const SizedBox.shrink();

    final bool live = c.live;
    final Color surface = _isDark ? AppColors.darkSurface : AppColors.surface;
    final Color text = _isDark ? AppColors.darkText : AppColors.text;
    final Color muted = _isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;
    final Color border = _isDark ? AppColors.darkBorder : AppColors.border;
    const Color green = Color(0xFF12B76A);

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _open,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: live
                    ? green.withValues(alpha: 0.55)
                    : border.withValues(alpha: 0.70),
                width: live ? 1.4 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: (live ? green : AppColors.navy).withValues(
                    alpha: live ? 0.12 : 0.05,
                  ),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // ── header band ──
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: live
                          ? [const Color(0xFF0E7A55), green]
                          : [AppColors.deepNavy, AppColors.navy],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(19),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.forum_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.cardTitle, // "Club-3 | English"
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              c.grantedBy.isNotEmpty
                                  ? 'Access given by ${c.grantedBy} • extra speaking practice'
                                  : 'Extra speaking practice • all sections & timings',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: Colors.white.withValues(alpha: 0.80),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _StatusPill(live: live),
                    ],
                  ),
                ),
                // ── body ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 11, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        live
                            ? 'Your club trainer is live now. Join and practise speaking to improve your skill.'
                            : 'You were given access to this club to improve your speaking. The club opens when the club trainer is live.',
                        style: GoogleFonts.poppins(
                          color: muted,
                          fontSize: 10.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (c.trainer.isNotEmpty)
                            _chip(
                              Icons.person_rounded,
                              c.trainer,
                              text,
                              border,
                            ),
                          if (!live && c.hours.isNotEmpty)
                            _chip(
                              Icons.schedule_rounded,
                              c.hours,
                              text,
                              border,
                            ),
                          if (c.minutesToday > 0)
                            _chip(
                              Icons.timer_outlined,
                              '${c.minutesToday} min today',
                              text,
                              border,
                            ),
                        ],
                      ),
                      const SizedBox(height: 11),
                      SizedBox(
                        width: double.infinity,
                        height: 42,
                        child: ElevatedButton.icon(
                          onPressed: _open,
                          icon: Icon(
                            live
                                ? Icons.headset_mic_rounded
                                : Icons.forum_outlined,
                            size: 18,
                          ),
                          label: Text(
                            live ? 'Join the club' : 'Open club',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: live ? green : AppColors.navy,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color text, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: _isDark ? AppColors.darkSurface2 : AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: _isDark ? AppColors.teal : AppColors.navy,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: text,
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "● LIVE" (blinking) or "Closed"
class _StatusPill extends StatefulWidget {
  final bool live;
  const _StatusPill({required this.live});

  @override
  State<_StatusPill> createState() => _StatusPillState();
}

class _StatusPillState extends State<_StatusPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: widget.live ? 0.95 : 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.live)
            FadeTransition(
              opacity: _blink,
              child: Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFFE53935),
                  shape: BoxShape.circle,
                ),
              ),
            )
          else
            Icon(
              Icons.lock_clock_rounded,
              size: 11,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          const SizedBox(width: 5),
          Text(
            widget.live ? 'LIVE' : 'Closed',
            style: GoogleFonts.poppins(
              color: widget.live ? const Color(0xFF0E7A55) : Colors.white,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
