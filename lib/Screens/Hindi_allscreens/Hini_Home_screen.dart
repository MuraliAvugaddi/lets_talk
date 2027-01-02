import 'package:lets_talk/services/net_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lets_talk/Screens/widgets/one_to_one_line.dart'; // 👤 1on1 class line
import 'package:get/get.dart';
import 'package:lets_talk/Screens/club/club_card.dart';
import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/Controllers/classModeController.dart';
import 'package:lets_talk/Controllers/promoController.dart';
import 'package:lets_talk/Screens/home_screen.dart' show UpdateController;
import 'package:lets_talk/services/app_update_checker.dart';
import 'package:lets_talk/services/class_reminder.dart';
import 'package:lets_talk/services/stage_access.dart';
import 'package:lets_talk/Screens/widgets/course_completed.dart'; // 🎓
import 'package:lets_talk/services/material_store.dart';
import 'package:lets_talk/Screens/chat/stage_chat.dart'; // 💬 chat with my trainer
import 'package:lets_talk/Screens/stage_messages_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_meteral_5/Hindi_stage1_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_meteral_5/Hindi_stage2_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_meteral_5/Hindi_stage3_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_meteral_5/Hindi_stage4_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_meteral_5/Hindi_stage5_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_meteral_5/Hindi_stage6_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_meteral_5/Hindi_stage7_screen.dart';
import 'package:lets_talk/Screens/widgets/assembly_join_screen.dart';
import 'package:lets_talk/Screens/widgets/web_app_link_card.dart'; // 💻 app.speakwithsurendra.com
import 'package:lets_talk/Screens/app_colors.dart';

// --- HINDI ONLINE STAGE SCREENS ---
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_online5/Hindi_online_stage1_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_online5/Hindi_online_stage2_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_online5/Hindi_online_stage3_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_online5/Hindi_online_stage4_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_online5/Hindi_online_stage5_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_online5/Hindi_online_stage6_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hindi_online5/Hindi_online_stage7_screen.dart';

// ============================================================
// INTERNET CONNECTION CHECKER HELPER
// ============================================================

/// 📶 offline only when there is NO network at all (a slow network is NOT offline)
Future<bool> _checkInternetConnection() => NetCheck.hasNetwork();

void _showNoInternetSnackbar() {
  Get.snackbar(
    "No Internet Connection",
    "Your internet is not working. Please check your connection.",
    backgroundColor: AppColors.error,
    colorText: Colors.white,
    snackPosition: SnackPosition.BOTTOM,
    margin: const EdgeInsets.all(16),
  );
}

class HindiMainScreen extends StatefulWidget {
  const HindiMainScreen({super.key});

  @override
  State<HindiMainScreen> createState() => _HindiMainScreenState();
}

class _HindiMainScreenState extends State<HindiMainScreen>
    with WidgetsBindingObserver {
  final AuthController authController = Get.find<AuthController>();

  // 🪜 Learning path levels: 1 = Beginner, 2 = Intermediate, 3 = Advanced
  //    null = not chosen yet → the level of the student's current stage opens
  int? _openLevel;
  bool _levelChosen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // 🌐 Hindi-only students never open the English tab → start the app-wide
    //    helpers here too (each one runs only once, safe if both tabs exist)
    if (!Get.isRegistered<UpdateController>()) {
      Get.put(UpdateController()); // 📲 "new version available" popup
    }
    PromoController.to; // 🎬 posters & reels popup
    ClassModeController.to; // 🌐 offline-online day / 🎙 special class

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAllData();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      PromoController.to.onPaused();
    }
    if (state == AppLifecycleState.resumed) {
      PromoController.to.onResumed();
      _refreshAllData();
      ClassReminder.refresh(authController.userData); // ⏰ class reminders
      AppUpdateChecker.check(); // 📲 new version released meanwhile?
    }
  }

  Future<void> _refreshAllData() async {
    final bool hasInternet = await _checkInternetConnection();
    if (!hasInternet) {
      _showNoInternetSnackbar();
      return;
    }
    await Future.wait([
      authController.refreshProfile(),
      authController.fetchNotice(), // 📢 notice from manager
      ClassModeController.to
          .fetch(), // 🌐 offline-online day / 🎙 special class
    ]);
    if (mounted) {
      setState(() {});
      _showPromoPopup();
    }
    // 📚 new / updated study material from the admin → saved on the phone
    MaterialStore.syncForUser(authController.userData, force: true);
    // 💬 replies from my trainer / manager (red count on Profile → Message my trainer)
    StageChat.start();
    StageChat.attach(() => authController.socket);
  }

  // 🎬 Admin poster / reel popup (once per app open, X closes it)
  void _showPromoPopup() {
    final rawMode = authController.userData['mode']
        ?.toString()
        .toLowerCase()
        .trim();
    final String userMode = (rawMode == 'offline') ? 'offline' : 'online';
    PromoController.to.showIfNeeded(context, mode: userMode);
  }

  // 📚 study material: current stage OR finished stage (promoted / dropout)
  bool _isLocked(String key) =>
      !StageAccess.material(authController.userData, 'Hindi', key);

  // 🎙 live class: only the CURRENT stage
  bool _isLiveLocked(String key) =>
      !StageAccess.live(authController.userData, 'Hindi', key);

  int _unlockedCount() {
    var count = 0;
    for (var i = 1; i <= 7; i++) {
      if (_isLocked('stage$i') == false) count++;
    }
    return count;
  }

  Future<void> _openStage(
    BuildContext context,
    String title,
    bool locked,
    Widget destination,
  ) async {
    final bool hasInternet = await _checkInternetConnection();
    if (!hasInternet) {
      _showNoInternetSnackbar();
      return;
    }

    if (locked) {
      _showAccessDeniedDialog(context, title);
      return;
    }

    Get.to(() => destination);
  }

  void _showAccessDeniedDialog(BuildContext context, String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.surface;
    final text = isDark ? AppColors.darkText : AppColors.text;
    final secondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    Get.dialog(
      Dialog(
        backgroundColor: surface,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: AppColors.yellow.withValues(alpha: 0.28)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.yellow.withValues(alpha: 0.13),
                ),
                child: const Icon(
                  Icons.lock_person_rounded,
                  color: AppColors.yellow,
                  size: 29,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Stage Locked',
                style: GoogleFonts.poppins(
                  color: text,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Your access to $title is locked. Please contact your institute admin to unlock this stage.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: secondary,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 21),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: Get.back,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(
                    'Got it',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? AppColors.darkBackground : AppColors.background;
    final surface = isDark ? AppColors.darkSurface : AppColors.surface;
    final soft = isDark ? AppColors.darkSurface2 : AppColors.surfaceSoft;
    final text = isDark ? AppColors.darkText : AppColors.text;
    final secondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.border;

    final stages = <Map<String, dynamic>>[
      {
        'title': 'Stage 1 – Foundation',
        'subtitle': 'Foundational Hindi',
        'description': 'Build your basic Hindi foundation',
        'icon': Icons.translate_rounded,
        'destination': const HindiStage1Screen(),
      },
      {
        'title': 'Stage 2 – Accuracy',
        'subtitle': 'Basic Grammar',
        'description': 'Learn essential grammar patterns',
        'icon': Icons.menu_book_rounded,
        'destination': const HindiStage2Screen(),
      },
      {
        'title': 'Stage 3 – Progression',
        'subtitle': 'Conversational Skills',
        'description': 'Speak naturally in daily situations',
        'icon': Icons.forum_rounded,
        'destination': const HindiStage3Screen(),
      },
      {
        'title': 'Stage 4 – Clarity',
        'subtitle': 'Vocabulary Expansion',
        'description': 'Grow your vocabulary and confidence',
        'icon': Icons.auto_stories_rounded,
        'destination': const HindiStage4Screen(),
      },
      {
        'title': 'Stage 5 – Confidence',
        'subtitle': 'Fluency Practice',
        'description': 'Improve your speaking fluency',
        'icon': Icons.record_voice_over_rounded,
        'destination': const HindiStage5Screen(),
      },
      {
        'title': 'Stage 6 – Fluency',
        'subtitle': 'Advanced Speaking',
        'description': 'Strengthen advanced communication',
        'icon': Icons.mic_rounded,
        'destination': const HindiStage6Screen(),
      },
      {
        'title': 'Stage 7 – Mastery',
        'subtitle': 'Mastery & Accent',
        'description': 'Polish your Hindi communication',
        'icon': Icons.workspace_premium_rounded,
        'destination': const HindiStage7Screen(),
      },
    ];

    final onlineStages = <Map<String, dynamic>>[
      {
        'label': 'Stage 1 – Foundation',
        'destination': const HindiOnlineStage1Screen(),
      },
      {
        'label': 'Stage 2 – Accuracy',
        'destination': const HindiOnlineStage2Screen(),
      },
      {
        'label': 'Stage 3 – Progression',
        'destination': const HindiOnlineStage3Screen(),
      },
      {
        'label': 'Stage 4 – Clarity',
        'destination': const HindiOnlineStage4Screen(),
      },
      {
        'label': 'Stage 5 – Confidence',
        'destination': const HindiOnlineStage5Screen(),
      },
      {
        'label': 'Stage 6 – Fluency',
        'destination': const HindiOnlineStage6Screen(),
      },
      {
        'label': 'Stage 7 – Mastery',
        'destination': const HindiOnlineStage7Screen(),
      },
    ];

    // 🎨 status bar = same navy as the header, white icons (from the first frame)
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: Column(
          children: [
            // FIXED APP BAR — this stays on screen while the content scrolls.
            _buildAppBar(
              context,
              isDark: isDark,
              text: text,
              secondary: secondary,
            ),

            // ONLY THIS AREA SCROLLS.
            Expanded(
              child: SafeArea(
                top: false,
                bottom: false,
                child: RefreshIndicator(
                  color: AppColors.teal,
                  backgroundColor: surface,
                  onRefresh: _refreshAllData,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                        sliver: SliverToBoxAdapter(
                          child: Obx(
                            () => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 🎙 Sir's special class: no extra card — the normal
                                //    stage "Join" takes the student to Sir's class
                                if (ClassModeController.to.rainCoversAny(
                                      authController.userData['hindiAccess'],
                                    ) &&
                                    (authController.userData['mode'] ??
                                                'online')
                                            .toString()
                                            .toLowerCase() ==
                                        'offline')
                                  _buildRainNotice(),
                                // 📢 Notice from manager (same as the English home)
                                if (authController.adminMessage.value != null &&
                                    authController.isMessageVisible.value)
                                  _buildAdminNotice(
                                    surface: surface,
                                    text: text,
                                    secondary: secondary,
                                  ),
                                _buildProgressHero(
                                  isDark: isDark,
                                  unlocked: _unlockedCount(),
                                ),
                                const SizedBox(height: 20),
                                // 🎓 course completed → celebration card instead of "join class"
                                if (StageAccess.completed(
                                  authController.userData,
                                  'Hindi',
                                ))
                                  const CourseCompletedCard(language: 'Hindi')
                                else
                                  _buildOnlineCard(
                                    context,
                                    isDark: isDark,
                                    surface: surface,
                                    soft: soft,
                                    text: text,
                                    secondary: secondary,
                                    border: border,
                                    // 🎓 finished stages → no "join class" (material stays open below)
                                    stages: [
                                      for (
                                        var i = 0;
                                        i < onlineStages.length;
                                        i++
                                      )
                                        if (!StageAccess.finished(
                                          authController.userData,
                                          'Hindi',
                                          'stage${i + 1}',
                                        ))
                                          {...onlineStages[i], 'number': i + 1},
                                    ],
                                  ),
                                const SizedBox(height: 24),
                                // 🗣 Hindi club of my current stage (all students of that stage)
                                const ClubCard(language: 'Hindi'),
                                _buildSectionHeader(
                                  text: text,
                                  secondary: secondary,
                                  unlocked: _unlockedCount(),
                                ),
                                const SizedBox(height: 12),
                                // 🪜 3 levels → tap a level to see its stages
                                for (final level in _levels)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _buildLevelCard(
                                      isDark: isDark,
                                      surface: surface,
                                      border: border,
                                      text: text,
                                      secondary: secondary,
                                      level: level,
                                      openByDefault: _defaultLevel(),
                                      stageCards: [
                                        for (final number
                                            in level['stages'] as List<int>)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            child: _buildStageCard(
                                              context,
                                              isDark: isDark,
                                              surface: surface,
                                              soft: soft,
                                              text: text,
                                              secondary: secondary,
                                              border: border,
                                              number: number,
                                              title:
                                                  stages[number - 1]['title']
                                                      as String,
                                              subtitle:
                                                  stages[number - 1]['subtitle']
                                                      as String,
                                              description:
                                                  stages[number -
                                                          1]['description']
                                                      as String,
                                              icon:
                                                  stages[number - 1]['icon']
                                                      as IconData,
                                              locked: _isLocked('stage$number'),
                                              destination:
                                                  stages[number -
                                                          1]['destination']
                                                      as Widget,
                                              levelColor: _levelColor(
                                                level['num'] as int,
                                              ),
                                              levelInk: _levelInk(
                                                level['num'] as int,
                                                isDark,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                // 💻 same app in the browser (laptop / computer)
                                const WebAppLinkCard(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(
    BuildContext context, {
    required bool isDark,
    required Color text,
    required Color secondary,
  }) {
    final topInset = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18, topInset + 10, 18, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [AppColors.deepNavy, AppColors.navy]
              : const [AppColors.deepNavy, AppColors.navy],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.20),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Obx(() {
        final rawName = authController.userData['name']?.toString().trim();
        final name = (rawName == null || rawName.isEmpty) ? 'Learner' : rawName;
        final initial = name.substring(0, 1).toUpperCase();

        return Column(
          children: [
            Row(
              children: [
                Container(
                  width: 47,
                  height: 47,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      initial,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good to see you',
                        style: GoogleFonts.poppins(
                          color: Colors.white.withValues(alpha: 0.70),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.language_rounded,
                        color: AppColors.teal,
                        size: 16,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'हिंदी',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // 🔔 messages from the institute for MY stage (red count = new)
                const StageMessagesBell(),
              ],
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                const Icon(
                  Icons.menu_book_rounded,
                  color: AppColors.yellow,
                  size: 17,
                ),
                const SizedBox(width: 7),
                Text(
                  'Hindi Learning',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '3 levels • 7 stages',
                  style: GoogleFonts.poppins(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        );
      }),
    );
  }

  Widget _buildProgressHero({required bool isDark, required int unlocked}) {
    final progress = unlocked / 7;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: isDark ? 0.10 : 0.055),
            blurRadius: 17,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // 🖼 Let's Speak logo (same as the English home, was the ✨ stars icon)
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: AppColors.navy.withValues(alpha: 0.12),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: Image.asset(
                    "assets/images/let'sspeak new logo with sir photo.png",
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.navy,
                      size: 23,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      unlocked == 0
                          ? 'Start your Hindi journey'
                          : 'Keep your Hindi journey going',
                      style: GoogleFonts.poppins(
                        color: isDark ? AppColors.darkText : AppColors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      unlocked == 0
                          ? 'Your learning path starts here.'
                          : 'You have $unlocked of 7 stages unlocked.',
                      style: GoogleFonts.poppins(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '${(progress * 100).round()}%',
                  style: GoogleFonts.poppins(
                    color: AppColors.teal,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppColors.teal.withValues(alpha: 0.10),
              valueColor: const AlwaysStoppedAnimation(AppColors.teal),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 🪜 LEVELS (Beginner • Intermediate • Advanced)
  // ============================================================

  // 🎨 colours from the "7 stages towards mastery" poster
  static const Color _posterTeal = Color(0xFF3A939B); // stage 1–2 blocks
  static const Color _posterTealText = Color(0xFF2FA79B); // stage 1–2 text
  static const Color _posterYellow = Color(0xFFF8C032); // stage 3–4 blocks
  static const Color _posterYellowText = Color(0xFFD6A420); // stage 3–4 text
  static const Color _posterBlue = Color(0xFF12509A); // stage 5–7 blocks + text

  static const List<Map<String, dynamic>> _levels = [
    {
      'num': 1,
      'name': 'Beginner Level',
      'range': 'Stage 1 – 2',
      'stages': [1, 2],
    },
    {
      'num': 2,
      'name': 'Intermediate Level',
      'range': 'Stage 3 – 4',
      'stages': [3, 4],
    },
    {
      'num': 3,
      'name': 'Advanced Level',
      'range': 'Stage 5 – 7',
      'stages': [5, 6, 7],
    },
  ];

  Color _levelColor(int level) => level == 1
      ? _posterTeal
      : level == 2
      ? _posterYellow
      : _posterBlue;

  /// colour for text/icons on white (yellow text is hard to read → amber)
  Color _levelInk(int level, bool isDark) => level == 1
      ? _posterTealText
      : level == 2
      ? (isDark ? _posterYellow : _posterYellowText)
      : (isDark ? AppColors.periwinkle : _posterBlue);

  int _levelOfStage(int stageNum) => stageNum <= 2
      ? 1
      : stageNum <= 4
      ? 2
      : 3;

  /// The level of the student's newest unlocked stage opens by itself
  int _defaultLevel() {
    int newest = 1;
    for (var i = 1; i <= 7; i++) {
      if (!_isLocked('stage$i')) newest = i;
    }
    return _levelOfStage(newest);
  }

  Widget _buildLevelCard({
    required bool isDark,
    required Color surface,
    required Color border,
    required Color text,
    required Color secondary,
    required Map<String, dynamic> level,
    required int openByDefault,
    required List<Widget> stageCards,
  }) {
    final int lvl = level['num'] as int;
    final bool isOpen = (_levelChosen ? _openLevel : openByDefault) == lvl;
    final Color color = _levelColor(lvl);
    final Color ink = _levelInk(lvl, isDark);
    final List<int> nums = level['stages'] as List<int>;
    final int unlocked = nums.where((n) => !_isLocked('stage$n')).length;
    final bool allLocked = unlocked == 0;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isOpen ? color.withValues(alpha: 0.55) : border,
          width: isOpen ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: isOpen ? 0.08 : 0.04),
            blurRadius: isOpen ? 16 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // ---------- level header (tap = open / close) ----------
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() {
              _levelChosen = true;
              _openLevel = isOpen ? null : lvl;
            }),
            child: Padding(
              padding: const EdgeInsets.all(11),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [color, color.withValues(alpha: 0.78)],
                      ),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.30),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '$lvl',
                        style: GoogleFonts.poppins(
                          color: lvl == 2 ? AppColors.deepNavy : Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LEVEL $lvl',
                          style: GoogleFonts.poppins(
                            color: ink,
                            fontSize: 9,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          level['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: text,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              allLocked
                                  ? Icons.lock_outline_rounded
                                  : Icons.layers_rounded,
                              color: allLocked ? secondary : ink,
                              size: 11,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${level['range']} • $unlocked/${nums.length} unlocked',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  color: secondary,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: isDark ? 0.20 : 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: ink,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ---------- stages of this level ----------
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !isOpen
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    child: Column(children: stageCards),
                  ),
          ),
        ],
      ),
    );
  }

  // 📢 Notice from manager — tap to read all, X hides it until a NEW notice
  Widget _buildAdminNotice({
    required Color surface,
    required Color text,
    required Color secondary,
  }) {
    return GestureDetector(
      onTap: () => _showFullNotice(text: text, surface: surface),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: AppColors.yellow.withValues(alpha: 0.42)),
          boxShadow: [
            BoxShadow(
              color: AppColors.yellow.withValues(alpha: 0.07),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.yellow.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.campaign_rounded,
                color: AppColors.yellow,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notice from Manager',
                    style: GoogleFonts.poppins(
                      color: AppColors.yellow,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    authController.adminMessage.value ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: secondary,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              splashRadius: 18,
              onPressed: authController.dismissNotice,
              icon: Icon(Icons.close_rounded, color: secondary, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  void _showFullNotice({required Color text, required Color surface}) {
    final msg = authController.adminMessage.value ?? '';
    if (msg.isEmpty) return;
    Get.dialog(
      Dialog(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.yellow.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: AppColors.yellow,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Notice from Manager',
                    style: GoogleFonts.poppins(
                      color: text,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.5,
                ),
                child: SingleChildScrollView(
                  child: Text(
                    msg,
                    style: GoogleFonts.poppins(
                      color: text,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Get.back(),
                  child: Text(
                    'OK',
                    style: GoogleFonts.poppins(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 🎙 Special class card (everyone joins one class)
  // (not shown any more — students join Sir's class from their normal stage Join)
  // ignore: unused_element
  Widget _buildAssemblyCard() {
    final cm = ClassModeController.to;
    return GestureDetector(
      onTap: () => Get.to(
        () => AssemblyJoinScreen(
          title: cm.assemblyTitle,
          startTime: cm.assemblyTime,
        ),
      ),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7B2FF7), Color(0xFFD6336C)],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.record_voice_over_rounded,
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
                    cm.assemblyTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Today ${cm.assemblyTime.isNotEmpty ? 'at ${cm.assemblyTime} ' : ''}• all students join one class',
                    maxLines: 2,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Join',
                style: GoogleFonts.poppins(
                  color: const Color(0xFF7B2FF7),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 🌐 Offline classes online today (reason from admin)
  Widget _buildRainNotice() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: AppColors.blue.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.blue.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          const Text('🌐', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${ClassModeController.to.onlineReason.isNotEmpty ? '${ClassModeController.to.onlineReason} • ' : ''}${ClassModeController.to.rainStagesText.isNotEmpty ? '${ClassModeController.to.rainStagesText}: ' : ''}Today your class is ONLINE. Join from "Interactive Classes" at your usual time — your trainer teaches there.',
              style: GoogleFonts.poppins(
                color: AppColors.blue,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnlineCard(
    BuildContext context, {
    required bool isDark,
    required Color surface,
    required Color soft,
    required Color text,
    required Color secondary,
    required Color border,
    required List<Map<String, dynamic>> stages,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: isDark ? 0.09 : 0.045),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 41,
                height: 41,
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.videocam_rounded,
                  color: AppColors.teal,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select your stage & Join👇',
                      style: GoogleFonts.poppins(
                        color: text,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      oneToOneLine('Hindi') ??
                          'Online live sessions', // 👤 1on1 student: trainer + time

                      style: GoogleFonts.poppins(
                        color: secondary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.yellow.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  oneToOneLine('Hindi') != null ? '1on1' : 'ONLINE',
                  style: GoogleFonts.poppins(
                    color: isDark ? AppColors.yellow : AppColors.deepNavy,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: stages.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = stages[index];
                final number = (item['number'] as int?) ?? index + 1;
                final locked = _isLiveLocked('stage$number');

                return _buildOnlineStage(
                  context,
                  label: item['label'] as String,
                  number: number,
                  locked: locked,
                  soft: soft,
                  secondary: secondary,
                  onTap: () => _openStage(
                    context,
                    'Online ${item['label']}',
                    locked,
                    item['destination'] as Widget,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnlineStage(
    BuildContext context, {
    required String label,
    required int number,
    required bool locked,
    required Color soft,
    required Color secondary,
    required VoidCallback onTap,
  }) {
    // 🎨 unlocked → its level colour (soft): 1–2 teal, 3–4 yellow, 5–7 blue
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lvl = _levelOfStage(number);
    final accent = _levelColor(lvl);
    final ink = _levelInk(lvl, isDark);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 66,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 51,
                  height: 51,
                  decoration: BoxDecoration(
                    color: locked
                        ? soft
                        : accent.withValues(alpha: isDark ? 0.10 : 0.06),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: locked
                          ? AppColors.border.withValues(alpha: 0.65)
                          : accent.withValues(alpha: isDark ? 0.40 : 0.32),
                      width: 1.1,
                    ),
                  ),
                  child: Icon(
                    locked
                        ? Icons.lock_outline_rounded
                        : Icons.videocam_rounded,
                    color: locked ? secondary : ink,
                    size: 21,
                  ),
                ),
                if (!locked)
                  Positioned(
                    right: -2,
                    top: -3,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 10,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                color: locked
                    ? secondary
                    : (isDark ? AppColors.darkText : AppColors.navy),
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required Color text,
    required Color secondary,
    required int unlocked,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hindi Study Material👇',
                style: GoogleFonts.poppins(
                  color: text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Learn stage by stage and build your confidence',
                style: GoogleFonts.poppins(color: secondary, fontSize: 10.5),
              ),
            ],
          ),
        ),
        if (unlocked > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.teal.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              '$unlocked unlocked',
              style: GoogleFonts.poppins(
                color: AppColors.teal,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStageCard(
    BuildContext context, {
    required bool isDark,
    required Color surface,
    required Color soft,
    required Color text,
    required Color secondary,
    required Color border,
    required int number,
    required String title,
    required String subtitle,
    required String description,
    required IconData icon,
    required bool locked,
    required Widget destination,
    Color levelColor = AppColors.teal, // 🪜 level colour
    Color levelInk = AppColors.teal, // readable text colour of the level
  }) {
    final accent = locked ? secondary : levelInk;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openStage(context, title, locked, destination),
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: locked ? border : levelColor.withValues(alpha: 0.35),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.navy.withValues(alpha: isDark ? 0.075 : 0.04),
                blurRadius: 13,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 57,
                  height: 57,
                  decoration: BoxDecoration(
                    color: locked ? soft : accent.withValues(alpha: 0.095),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: locked ? border : accent.withValues(alpha: 0.20),
                    ),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Icon(
                          icon,
                          color: locked ? secondary : accent,
                          size: 25,
                        ),
                      ),
                      Positioned(
                        top: 5,
                        left: 7,
                        child: Text(
                          number.toString().padLeft(2, '0'),
                          style: GoogleFonts.poppins(
                            color: locked
                                ? secondary.withValues(alpha: 0.48)
                                : accent.withValues(alpha: 0.70),
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: text,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (!locked && number == 1) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: levelColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'START',
                                style: GoogleFonts.poppins(
                                  color: levelInk,
                                  fontSize: 6.8,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: secondary,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (!locked)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(
                                Icons.check_circle_outline_rounded,
                                color: levelInk,
                                size: 12,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: locked
                                    ? secondary.withValues(alpha: 0.82)
                                    : levelInk,
                                fontSize: 9.5,
                                fontWeight: locked
                                    ? FontWeight.w500
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 35,
                  height: 35,
                  decoration: BoxDecoration(
                    color: locked
                        ? soft
                        : AppColors.navy.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    locked
                        ? Icons.lock_rounded
                        : Icons.arrow_forward_ios_rounded,
                    color: locked ? secondary : AppColors.navy,
                    size: locked ? 14 : 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
