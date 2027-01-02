import 'dart:convert';
import 'package:lets_talk/services/net_check.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lets_talk/Screens/widgets/one_to_one_line.dart'; // 👤 1on1 class line
import 'package:get/get.dart';
import 'package:lets_talk/Screens/club/club_card.dart';
import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/Controllers/connectivityController.dart';
import 'package:lets_talk/Controllers/promoController.dart';
import 'package:lets_talk/Controllers/classModeController.dart';
import 'package:lets_talk/Screens/widgets/assembly_join_screen.dart';
import 'package:lets_talk/Screens/widgets/web_app_link_card.dart'; // 💻 app.speakwithsurendra.com
import 'package:lets_talk/Screens/app_colors.dart';
import 'package:lets_talk/services/app_update_checker.dart';
import 'package:lets_talk/services/class_reminder.dart';
import 'package:lets_talk/services/stage_access.dart';
import 'package:lets_talk/Screens/widgets/course_completed.dart'; // 🎓
import 'package:lets_talk/services/material_store.dart';
import 'package:lets_talk/Screens/chat/stage_chat.dart'; // 💬 chat with my trainer
import 'package:lets_talk/Screens/stage_messages_screen.dart';

// ============================================================
// ENGLISH STAGE SCREENS
// ============================================================

import 'package:lets_talk/Screens/English_meteral_5/English_stage1_screen.dart';
import 'package:lets_talk/Screens/English_meteral_5/English_stage2_screen.dart';
import 'package:lets_talk/Screens/English_meteral_5/English_stage3_screen.dart';
import 'package:lets_talk/Screens/English_meteral_5/English_stage4_screen.dart';
import 'package:lets_talk/Screens/English_meteral_5/English_stage5_screen.dart';
import 'package:lets_talk/Screens/English_meteral_5/English_stage6_screen.dart';
import 'package:lets_talk/Screens/English_meteral_5/English_stage7_screen.dart';

// ============================================================
// ENGLISH ONLINE STAGE SCREENS
// ============================================================

import 'package:lets_talk/Screens/English_online_5/English_online_stage1_screen.dart';
import 'package:lets_talk/Screens/English_online_5/English_online_stage2_screen.dart';
import 'package:lets_talk/Screens/English_online_5/English_online_stage3_screen.dart';
import 'package:lets_talk/Screens/English_online_5/English_online_stage4_screen.dart';
import 'package:lets_talk/Screens/English_online_5/English_online_stage5_screen.dart';
import 'package:lets_talk/Screens/English_online_5/English_online_stage6_screen.dart';
import 'package:lets_talk/Screens/English_online_5/English_online_stage7_screen.dart';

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

// ============================================================
// 📲 APP UPDATE — "New version available" popup (Android + iPhone)
// The admin sets the newest version in the admin app (sidebar → App Update).
// ============================================================

class UpdateController extends GetxController {
  @override
  void onReady() {
    super.onReady();
    AppUpdateChecker.check(force: true);
  }
}

// ============================================================
// ENGLISH LEARN SCREEN
// ============================================================

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> with WidgetsBindingObserver {
  final AuthController authController = Get.find<AuthController>();
  final ConnectivityController netController =
      Get.find<ConnectivityController>();

  // 🪜 Learning path levels (same as the Hindi tab): 1 = Beginner, 2 = Intermediate, 3 = Advanced
  //    null = not chosen yet → the level of the student's current stage opens
  int? _openLevel;
  bool _levelChosen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    if (!Get.isRegistered<UpdateController>()) {
      Get.put(UpdateController());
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
      // ⏰ back from Settings ("Alarms & reminders" turned on) → reminders on the exact minute
      ClassReminder.refresh(authController.userData);
      // 📲 a new version may have been released while the app was in the background
      AppUpdateChecker.check();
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
      fetchAdminNotification(),
      ClassModeController.to.fetch(),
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

  // 📢 Manager notice — AuthController keeps it live (socket + 30 s check)
  Future<void> fetchAdminNotification() => authController.fetchNotice();

  // 📚 study material: current stage OR finished stage (promoted / dropout)
  bool _isStageLocked(String stageKey) =>
      !StageAccess.material(authController.userData, 'English', stageKey);

  // 🎙 live class: only the CURRENT stage (not finished stages, not dropouts)
  bool _isLiveLocked(String stageKey) =>
      !StageAccess.live(authController.userData, 'English', stageKey);

  int _unlockedStages() {
    int count = 0;

    for (int i = 1; i <= 7; i++) {
      if (!_isStageLocked('stage$i')) {
        count++;
      }
    }

    return count;
  }

  void _showAccessDeniedDialog(String title) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color surface = isDark ? AppColors.darkSurface : AppColors.surface;

    final Color text = isDark ? AppColors.darkText : AppColors.text;

    final Color secondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    Get.dialog(
      Dialog(
        backgroundColor: surface,
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.yellow15,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.yellow,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Access Restricted',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Please contact your institute admin to unlock $title.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: secondary,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Understood',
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

  Future<void> _openStage(
    BuildContext context,
    Widget destination,
    String title,
    bool isLocked,
  ) async {
    final bool hasInternet = await _checkInternetConnection();
    if (!hasInternet) {
      _showNoInternetSnackbar();
      return;
    }

    if (isLocked) {
      _showAccessDeniedDialog(title);
      return;
    }

    Navigator.of(context).push(MaterialPageRoute(builder: (_) => destination));
  }

  Future<void> _openOnlineStage(
    BuildContext context,
    Widget destination,
    bool isLocked,
  ) async {
    final bool hasInternet = await _checkInternetConnection();
    if (!hasInternet) {
      _showNoInternetSnackbar();
      return;
    }

    if (isLocked) {
      _showAccessDeniedDialog('Online Class');
      return;
    }

    Navigator.of(context).push(MaterialPageRoute(builder: (_) => destination));
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final Color background = isDark
        ? AppColors.darkBackground
        : AppColors.background;

    final Color surface = isDark ? AppColors.darkSurface : AppColors.surface;

    final Color surfaceSoft = isDark
        ? AppColors.darkSurface2
        : AppColors.surfaceSoft;

    final Color text = isDark ? AppColors.darkText : AppColors.text;

    final Color secondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    final Color border = isDark ? AppColors.darkBorder : AppColors.border;

    // 🚀 Force status bar icons to be white immediately for the gradient header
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
            // ==================================================
            // FIXED / NON-SCROLLING APP BAR
            // ==================================================
            _buildFixedHeader(
              context: context,
              isDark: isDark,
              text: text,
              secondary: secondary,
            ),

            // ==================================================
            // FIXED OFFLINE BAR
            // ==================================================
            Obx(() {
              if (netController.isConnected.value) {
                return const SizedBox.shrink();
              }

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.error10,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      color: AppColors.error,
                      size: 15,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'No internet connection',
                      style: GoogleFonts.poppins(
                        color: AppColors.error,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }),

            // ==================================================
            // SCROLLABLE CONTENT ONLY
            // ==================================================
            Expanded(
              child: RefreshIndicator(
                color: AppColors.navy,
                backgroundColor: surface,
                onRefresh: _refreshAllData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                  child: Obx(
                    () => _buildLearningContent(
                      context: context,
                      isDark: isDark,
                      surface: surface,
                      surfaceSoft: surfaceSoft,
                      text: text,
                      secondary: secondary,
                      border: border,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // FIXED HEADER
  // ============================================================

  Widget _buildFixedHeader({
    required BuildContext context,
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
                        'English',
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
                  'English Learning',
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

  // ============================================================
  // MAIN LEARNING CONTENT
  // ============================================================

  Widget _buildLearningContent({
    required BuildContext context,
    required bool isDark,
    required Color surface,
    required Color surfaceSoft,
    required Color text,
    required Color secondary,
    required Color border,
  }) {
    final bool isOnlineStudent =
        (authController.userData['mode'] ?? 'online')
            .toString()
            .toLowerCase() ==
        'online';
    final classMode = ClassModeController.to;
    // 🌧 Rain day: offline students get the online class buttons too
    //    admin may move only some stages online → only those stages show
    final bool rainForMe =
        !isOnlineStudent &&
        classMode.rainCoversAny(authController.userData['englishAccess']);
    // 🎙 Sir's special class: NO extra card — every student taps the SAME stage
    //    "Join" as every day and the server takes them to Sir's class.
    //    (offline students get their stage Join buttons for that time too)
    final bool showOnlineClasses =
        isOnlineStudent || rainForMe || classMode.assemblyOn;

    final int unlocked = _unlockedStages();
    final int progressPercent = ((unlocked / 7) * 100).round();

    // 📚 7 stages
    final List<Map<String, dynamic>> stagesData = [
      {
        'title': 'Stage 1 – Foundation',
        'subtitle': 'Foundational English',
        'description': 'Build your basic English foundation',
        'stageNum': 1,
        'destination': EnglishStage1Screen(),
        'isLocked': _isStageLocked('stage1'),
      },
      {
        'title': 'Stage 2 – Accuracy',
        'subtitle': 'Basic Grammar',
        'description': 'Learn essential grammar patterns',
        'stageNum': 2,
        'destination': const EnglishStage2Screen(),
        'isLocked': _isStageLocked('stage2'),
      },
      {
        'title': 'Stage 3 – Progression',
        'subtitle': 'Conversational Skills',
        'description': 'Speak naturally in daily situations',
        'stageNum': 3,
        'destination': const EnglishStage3Screen(),
        'isLocked': _isStageLocked('stage3'),
      },
      {
        'title': 'Stage 4 – Clarity',
        'subtitle': 'Vocabulary Expansion',
        'description': 'Grow your vocabulary and confidence',
        'stageNum': 4,
        'destination': EnglishStage4Screen(),
        'isLocked': _isStageLocked('stage4'),
      },
      {
        'title': 'Stage 5 – Confidence',
        'subtitle': 'Fluency Practice',
        'description': 'Improve your speaking fluency',
        'stageNum': 5,
        'destination': const EnglishStage5Screen(),
        'isLocked': _isStageLocked('stage5'),
      },
      {
        'title': 'Stage 6 – Fluency',
        'subtitle': 'Advanced Speaking',
        'description': 'Strengthen advanced communication',
        'stageNum': 6,
        'destination': const EnglishStage6Screen(),
        'isLocked': _isStageLocked('stage6'),
      },
      {
        'title': 'Stage 7 – Mastery',
        'subtitle': 'Mastery & Accent',
        'description': 'Polish your English communication',
        'stageNum': 7,
        'destination': const EnglishStage7Screen(),
        'isLocked': _isStageLocked('stage7'),
      },
    ];

    final List<Map<String, dynamic>> onlineClassesData =
        [
              {
                'label': 'Stage 1',
                'stageNum': 1,
                'dest': const EnglishOnlineStage1Screen(),
                'isLocked': _isLiveLocked('stage1'),
              },
              {
                'label': 'Stage 2',
                'stageNum': 2,
                'dest': const EnglishOnlineStage2Screen(),
                'isLocked': _isLiveLocked('stage2'),
              },
              {
                'label': 'Stage 3',
                'stageNum': 3,
                'dest': const EnglishOnlineStage3Screen(),
                'isLocked': _isLiveLocked('stage3'),
              },
              {
                'label': 'Stage 4',
                'stageNum': 4,
                'dest': const EnglishOnlineStage4Screen(),
                'isLocked': _isLiveLocked('stage4'),
              },
              {
                'label': 'Stage 5',
                'stageNum': 5,
                'dest': const EnglishOnlineStage5Screen(),
                'isLocked': _isLiveLocked('stage5'),
              },
              {
                'label': 'Stage 6',
                'stageNum': 6,
                'dest': const EnglishOnlineStage6Screen(),
                'isLocked': _isLiveLocked('stage6'),
              },
              {
                'label': 'Stage 7',
                'stageNum': 7,
                'dest': const EnglishOnlineStage7Screen(),
                'isLocked': _isLiveLocked('stage7'),
              },
            ]
            // offline student on an "online day": only the stages the admin moved online
            .where(
              (e) =>
                  isOnlineStudent ||
                  classMode.assemblyOn ||
                  classMode.rainCovers('stage${e['stageNum']}'),
            )
            // 🎓 finished stage → no "join class" (its material stays open below)
            .where(
              (e) => !StageAccess.finished(
                authController.userData,
                'English',
                'stage${e['stageNum']}',
              ),
            )
            .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (rainForMe) _buildRainNotice(),

        if (authController.adminMessage.value != null &&
            authController.isMessageVisible.value)
          _buildAdminNotice(
            context: context,
            isDark: isDark,
            surface: surface,
            text: text,
            secondary: secondary,
          ),

        _buildJourneyCard(
          context: context,
          isDark: isDark,
          surface: surface,
          text: text,
          secondary: secondary,
          unlocked: unlocked,
          progressPercent: progressPercent,
        ),

        const SizedBox(height: 18),

        // 🎓 course completed → celebration card instead of "join class"
        if (StageAccess.completed(authController.userData, 'English'))
          const CourseCompletedCard(language: 'English')
        else ...[
          if (showOnlineClasses)
            _buildInteractiveClasses(
              context: context,
              isDark: isDark,
              surface: surface,
              secondary: secondary,
              onlineClassesData: onlineClassesData,
            ),

          if (showOnlineClasses) const SizedBox(height: 20),
        ],

        // 🗣 English club of my current stage (online + offline, every section)
        const ClubCard(language: 'English'),

        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'English Study Material👇',
                    style: GoogleFonts.poppins(
                      color: text,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Learn stage by stage and build your confidence',
                    maxLines: 1,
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
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.teal.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$unlocked unlocked',
                style: GoogleFonts.poppins(
                  color: AppColors.blue,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // 🪜 3 levels → tap a level to see its stages (same as the Hindi tab)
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
                for (final stage in stagesData.where(
                  (s) => (level['stages'] as List<int>).contains(s['stageNum']),
                ))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _buildStageCard(
                      context: context,
                      isDark: isDark,
                      surface: surface,
                      border: border,
                      text: text,
                      secondary: secondary,
                      title: stage['title'] as String,
                      subtitle: stage['subtitle'] as String,
                      description: stage['description'] as String,
                      stageNum: stage['stageNum'] as int,
                      destination: stage['destination'] as Widget,
                      isLocked: stage['isLocked'] as bool,
                    ),
                  ),
              ],
            ),
          ),

        // 💻 same app in the browser (laptop / computer)
        const WebAppLinkCard(),
      ],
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
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD6336C).withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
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

  Widget _buildAdminNotice({
    required BuildContext context,
    required bool isDark,
    required Color surface,
    required Color text,
    required Color secondary,
  }) {
    return GestureDetector(
      onTap: () =>
          _showFullNotice(text: text, secondary: secondary, surface: surface),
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
              onPressed: authController
                  .dismissNotice, // stays closed until a NEW notice is posted
              icon: Icon(Icons.close_rounded, color: secondary, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  /// Tap the notice → read the whole message
  void _showFullNotice({
    required Color text,
    required Color secondary,
    required Color surface,
  }) {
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

  Widget _buildJourneyCard({
    required BuildContext context,
    required bool isDark,
    required Color surface,
    required Color text,
    required Color secondary,
    required int unlocked,
    required int progressPercent,
  }) {
    final bool hasStarted = unlocked > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.20)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // 🖼 Let's Speak logo (was the ✨ stars icon)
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
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasStarted
                          ? 'Keep your English journey going'
                          : 'Start your English journey',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: text,
                        fontSize: 14,
                        height: 1.18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hasStarted
                          ? 'You have $unlocked of 7 stages unlocked.'
                          : 'Your learning path starts here.',
                      maxLines: 1,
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
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: isDark ? 0.20 : 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  '$progressPercent%',
                  style: GoogleFonts.poppins(
                    // 🌙 dark mode: bright teal (blue was hard to read on the dark card)
                    color: isDark ? AppColors.teal : AppColors.blue,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              minHeight: 5,
              value: unlocked / 7,
              backgroundColor: AppColors.teal.withValues(alpha: 0.10),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.teal),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveClasses({
    required BuildContext context,
    required bool isDark,
    required Color surface,
    required Color secondary,
    required List<Map<String, dynamic>> onlineClassesData,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.70)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.05),
            blurRadius: 13,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.videocam_rounded,
                  color: AppColors.teal,
                  size: 19,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select your stage & Join👇',
                      style: GoogleFonts.poppins(
                        color: isDark ? AppColors.darkText : AppColors.text,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      oneToOneLine('English') ?? 'Online live sessions', // 👤 1on1 student: trainer + time
                      style: GoogleFonts.poppins(
                        color: secondary,
                        fontSize: 8.8,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.yellow.withValues(
                    alpha: isDark ? 0.18 : 0.13,
                  ),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  oneToOneLine('English') != null ? '1on1' : 'ONLINE',
                  style: GoogleFonts.poppins(
                    // 🌙 dark mode: yellow text (navy was invisible on the dark card)
                    color: isDark ? AppColors.yellow : AppColors.deepNavy,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          SizedBox(
            height: 74,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: onlineClassesData.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = onlineClassesData[index];

                return _buildOnlineClassItem(
                  context: context,
                  isDark: isDark,
                  label: item['label'] as String,
                  stageNum: item['stageNum'] as int,
                  destination: item['dest'] as Widget,
                  isLocked: item['isLocked'] as bool,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOnlineClassItem({
    required BuildContext context,
    required bool isDark,
    required String label,
    required int stageNum,
    required Widget destination,
    required bool isLocked,
  }) {
    // 🎨 unlocked → the stage's level colour (poster): 1–2 teal, 3–4 yellow, 5–7 blue
    final Color accent = _stageColor(stageNum);
    final Color ink = _stageInk(stageNum, isDark);
    final Color iconColor = isLocked ? AppColors.textSecondary : ink;

    return SizedBox(
      width: 56,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          await _openOnlineStage(context, destination, isLocked);
        },
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: isLocked
                        ? (isDark
                              ? AppColors.darkSurface2
                              : AppColors.surfaceSoft)
                        : accent.withValues(alpha: isDark ? 0.10 : 0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isLocked
                          ? (isDark ? AppColors.darkBorder : AppColors.border)
                          : accent.withValues(alpha: isDark ? 0.40 : 0.32),
                      width: 1.1,
                    ),
                  ),
                  child: Icon(
                    isLocked
                        ? Icons.lock_outline_rounded
                        : Icons.videocam_rounded,
                    color: iconColor,
                    size: 18,
                  ),
                ),
                if (!isLocked)
                  Positioned(
                    right: 0,
                    top: 0,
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
                        size: 11,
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
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: isLocked
                    ? AppColors.textSecondary
                    : (isDark ? AppColors.darkText : AppColors.deepNavy),
                fontSize: 8.5,
                fontWeight: isLocked ? FontWeight.w500 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageCard({
    required BuildContext context,
    required bool isDark,
    required Color surface,
    required Color border,
    required Color text,
    required Color secondary,
    required String title,
    required String subtitle,
    required String description,
    required int stageNum,
    required Widget destination,
    required bool isLocked,
  }) {
    // 🎨 poster colours: stage 1–2 teal, 3–4 yellow, 5–7 blue
    final Color accent = _stageColor(stageNum);
    final Color ink = _stageInk(stageNum, isDark);

    final Color iconBackground = isLocked
        ? (isDark ? AppColors.darkSurface2 : AppColors.surfaceSoft)
        : accent.withValues(alpha: 0.10);

    final Color iconBorder = isLocked
        ? (isDark ? AppColors.darkBorder : AppColors.border)
        : accent.withValues(alpha: 0.35);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await _openStage(context, destination, title, isLocked);
      },
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isLocked
                ? border.withValues(alpha: 0.85)
                : accent.withValues(alpha: 0.35),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withValues(alpha: 0.045),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: iconBorder),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    stageNum.toString().padLeft(2, '0'),
                    style: GoogleFonts.poppins(
                      color: isLocked ? secondary : ink,
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Icon(
                    _stageIcon(stageNum),
                    color: isLocked ? secondary : ink,
                    size: 17,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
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
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!isLocked && stageNum == 1) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            'START',
                            style: GoogleFonts.poppins(
                              color: ink,
                              fontSize: 6.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: secondary,
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        isLocked
                            ? Icons.lock_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        color: isLocked ? secondary : ink,
                        size: 11,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          isLocked ? 'Locked' : description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: isLocked ? secondary : ink,
                            fontSize: 8.3,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 7),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isLocked
                    ? (isDark ? AppColors.darkSurface2 : AppColors.surfaceSoft)
                    : AppColors.navy.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isLocked ? Icons.lock_rounded : Icons.chevron_right_rounded,
                color: isLocked ? secondary : AppColors.navy,
                size: 17,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 🪜 LEVELS (Beginner • Intermediate • Advanced) — same as the Hindi tab
  // ============================================================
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
      if (!_isStageLocked('stage$i')) newest = i;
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
    final int unlocked = nums.where((n) => !_isStageLocked('stage$n')).length;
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

  // 🎨 colours from the "7 stages towards mastery" poster
  static const Color _posterTeal = Color(0xFF3A939B); // stage 1–2
  static const Color _posterTealText = Color(0xFF2FA79B);
  static const Color _posterYellow = Color(0xFFF8C032); // stage 3–4
  static const Color _posterYellowText = Color(0xFFD6A420);
  static const Color _posterBlue = Color(0xFF12509A); // stage 5–7

  Color _stageColor(int stageNum) => stageNum <= 2
      ? _posterTeal
      : stageNum <= 4
      ? _posterYellow
      : _posterBlue;

  /// readable text colour (yellow text is darker so it shows on white)
  Color _stageInk(int stageNum, bool isDark) => stageNum <= 2
      ? _posterTealText
      : stageNum <= 4
      ? (isDark ? _posterYellow : _posterYellowText)
      : (isDark ? AppColors.periwinkle : _posterBlue);

  IconData _stageIcon(int stageNum) {
    switch (stageNum) {
      case 1:
        return Icons.translate_rounded;
      case 2:
        return Icons.menu_book_rounded;
      case 3:
        return Icons.forum_rounded;
      case 4:
        return Icons.auto_stories_rounded;
      case 5:
        return Icons.record_voice_over_rounded;
      case 6:
        return Icons.mic_rounded;
      case 7:
        return Icons.workspace_premium_rounded;
      default:
        return Icons.school_rounded;
    }
  }
}