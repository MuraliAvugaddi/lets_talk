import 'dart:convert';
import 'dart:io';
import 'package:lets_talk/Screens/widgets/admin_material_section.dart';
import 'package:lets_talk/services/material_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:lets_talk/apis/api_headers.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lets_talk/Screens/app_colors.dart';
import 'package:lets_talk/apis/api_endpoint.dart';
import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/services/stage_access.dart';
import 'package:path_provider/path_provider.dart';

class EnglishStage2Screen extends StatefulWidget {
  const EnglishStage2Screen({super.key});

  @override
  State<EnglishStage2Screen> createState() => _EnglishStage2ScreenState();
}

class _EnglishStage2ScreenState extends State<EnglishStage2Screen> {
  // Pull-to-refresh handler for the entire screen view
  Future<void> _onRefresh() async {
    await MaterialStore.syncStage('English', 'stage2', force: true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark ? AppColors.darkBackground : AppColors.background;
    final surface = isDark ? AppColors.darkSurface : AppColors.surface;
    final surfaceSoft = isDark ? AppColors.darkSurface2 : AppColors.surfaceSoft;
    final text = isDark ? AppColors.darkText : AppColors.text;
    final secondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.border;

    final List<Map<String, dynamic>> daysData = [
      {
        "day": "Day 1",
        "title": "Stage 2 Orientation & Demo",
        "subtitle": "Overview of modal expressions & imperative forms",
        "pdfPath": null,
        "isPractice": false,
      },
      {
        "day": "Day 2",
        "title": "Order (1 & 2)",
        "subtitle": "Giving commands, instructions & imperative rules",
        "pdfPath": "assets/images/satge2/Day-2_ST-2_Eng (Order-1&2).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 3",
        "title": "Request (1 & 2)",
        "subtitle": "Polite requests & conversational phrasing",
        "pdfPath": "assets/images/satge2/Day-3_ST-2_Eng (Request-1&2).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 4",
        "title": "Permission (1 & 2)",
        "subtitle": "Asking, granting & denying permission",
        "pdfPath": "assets/images/satge2/Day-4_ST-2_Eng (Permission 1&2).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 5",
        "title": "Suggestion (1 & 2)",
        "subtitle": "Offering advice, recommendations & ideas",
        "pdfPath": "assets/images/satge2/Day-5_ST-2_Eng (Suggestion 1&2).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 6",
        "title": "Practice on Imperative Sentences",
        "subtitle": "Consolidated drills on orders, requests & suggestions",
        "pdfPath":
            "assets/images/satge2/Day-6_ST-2_Eng (🔴Practice on Imperative sentences).pdf",
        "isPractice": true,
      },
      {
        "day": "Day 7",
        "title": "Past Habit (1)",
        "subtitle": "Expressing past routines and states",
        "pdfPath": "assets/images/satge2/Day-7_ST-2_Eng (Past habit-1).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 8",
        "title": "Past Habit (2, 3 & 4)",
        "subtitle": "Advanced past habitual structures",
        "pdfPath":
            "assets/images/satge2/Day-8_ST-2_Eng (Past habit-2,3 & 4).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 9",
        "title": "Present Habit (2, 3 & 4)",
        "subtitle": "Ongoing lifestyle habits & tendencies",
        "pdfPath":
            "assets/images/satge2/Day-9_ST-2_Eng (Present habit-2,3 & 4).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 10",
        "title": "Future Habit (2 & 4)",
        "subtitle": "Forming future habitual expressions",
        "pdfPath":
            "assets/images/satge2/Day-10_ST-2_Eng (Future habit-2 & 4).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 11",
        "title": "Past Permanent Ability vs Past Simple",
        "subtitle": "Could vs managed to / was able to comparison",
        "pdfPath":
            "assets/images/satge2/Day-11_ST-2_Eng (Past permanent ability comparison with past simple).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 12",
        "title": "Past Temporary Ability vs Past Continuous",
        "subtitle": "Situational capabilities in the past",
        "pdfPath":
            "assets/images/satge2/Day-12_ST-2_Eng (Past temporary ability comparison with past continuous).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 13",
        "title": "Present Permanent Ability vs Present Simple",
        "subtitle": "Inherent skills & general present capabilities",
        "pdfPath":
            "assets/images/satge2/Day-13_ST-2_Eng (Present permanent ability comparison with present simple).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 14",
        "title": "Present Temporary Ability vs Present Continuous",
        "subtitle": "Short-term capacity vs ongoing activities",
        "pdfPath":
            "assets/images/satge2/Day-14_ST-2_Eng (Present temporary ability comparison with Present continuous).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 15",
        "title": "Future Ability Comparison",
        "subtitle": "Permanent & temporary abilities in future tenses",
        "pdfPath":
            "assets/images/satge2/Day-15_ST-2_Eng (Future permanent & temporary ability comparison with future simple & continuous).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 16",
        "title": "Practice on Ability, Simple & Continuous",
        "subtitle": "Integrated exercises across all ability forms",
        "pdfPath":
            "assets/images/satge2/Day-16_ST-2_Eng (🔴 Practice on Ability, Simple & Continuous).pdf",
        "isPractice": true,
      },
      {
        "day": "Day 17",
        "title": "Past Willingness (1)",
        "subtitle": "Desire and willingness expressions in past",
        "pdfPath":
            "assets/images/satge2/Day-17_ST-2_Eng (Past willingness-1).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 18",
        "title": "Past Willingness (2)",
        "subtitle": "Complex past intentions & reluctance",
        "pdfPath":
            "assets/images/satge2/Day-18_ST-2_Eng (Past willingness-2).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 19",
        "title": "Present Willingness (1)",
        "subtitle": "Readiness and voluntary actions in present",
        "pdfPath":
            "assets/images/satge2/Day-19_ST-2_Eng (Present willingness-1).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 20",
        "title": "Present Willingness (2)",
        "subtitle": "Nuanced willingness and preference phrasing",
        "pdfPath":
            "assets/images/satge2/Day-20_ST-2_Eng (Present willingness-2).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 21",
        "title": "Practice on Past & Present Willingness (1 & 2)",
        "subtitle": "Drills and conversational applications",
        "pdfPath":
            "assets/images/satge2/Day-21_ST-2_Eng (🔴Practice on Past & Present willingness-1&2).pdf",
        "isPractice": true,
      },
      {
        "day": "Day 22",
        "title": "Past, Present & Future Willingness (3)",
        "subtitle": "Comprehensive tri-tense willingness structures",
        "pdfPath":
            "assets/images/satge2/Day-22_ST-2_Eng (Past, Present & Future willingness-3).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 23",
        "title": "Past, Present & Future Compulsion",
        "subtitle": "Have to / Had to / Will have to obligation models",
        "pdfPath":
            "assets/images/satge2/Day-23_ST-2_Eng (Past, Present & Future compulsion).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 24",
        "title": "Lower Modals",
        "subtitle": "May, might, can & could nuance exploration",
        "pdfPath": "assets/images/satge2/Day-24_ST-2_Eng (Lower modals).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 25",
        "title": "Integration of Lower Modals",
        "subtitle": "Practical usage of probability and permission",
        "pdfPath":
            "assets/images/satge2/Day-25_ST-2_Eng (Integration of lower modals).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 26",
        "title": "Integration of Would (Used To)",
        "subtitle": "Hypotheticals vs repeated past habitual actions",
        "pdfPath":
            "assets/images/satge2/Day-26_ST-2_Eng (Integration of would [used to]).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 27",
        "title": "Gerund",
        "subtitle": "Verb-nouns (-ing forms) as subjects and objects",
        "pdfPath": "assets/images/satge2/Day-27_ST-2_Eng (Gerund).pdf",
        "isPractice": false,
      },
      {
        "day": "Day 28",
        "title": "It Function",
        "subtitle": "Dummy subject 'It' in weather, time & conditions",
        "pdfPath": "assets/images/satge2/Day-28_ST-2_Eng (It function).pdf",
        "isPractice": false,
      },
    ];

    final systemBarColor = AppColors.navy;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: systemBarColor,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: background,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(
          top: false, // 🎨 blue header goes behind the status bar (Android 15)
          bottom: false,
          child: Column(
            children: [
              // Fixed app bar (clean, with back button and title only, refresh button removed)
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(24),
                    bottomRight: Radius.circular(24),
                  ),
                ),
                child: Padding(
                  // status bar height + 8 → header text stays below the clock
                  padding: EdgeInsets.fromLTRB(
                    10,
                    MediaQuery.paddingOf(context).top + 8,
                    10,
                    10,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 46,
                        child: Row(
                          children: [
                            _HeaderButton(
                              icon: Icons.arrow_back_ios_new_rounded,
                              onTap: Get.back,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Learning Materials',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      height: 1.15,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Stage 2 • 28 lessons',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      SizedBox(
                        height: 34,
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.teal.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppColors.teal.withValues(alpha: 0.28),
                                ),
                              ),
                              child: const Icon(
                                Icons.menu_book_rounded,
                                color: AppColors.yellow,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                'Stage 2 — Accuracy',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              constraints: const BoxConstraints(minWidth: 58),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.10),
                                ),
                              ),
                              child: Text(
                                '28 days',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w600,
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

              // Pinned / Non-scrolling Attendance Widget
              const StageAttendanceWidget(stageName: 'Stage 2'),

              // Scrollable area for Course Hero and Lessons wrapped with RefreshIndicator (Swipe-down to refresh)
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _onRefresh,
                  color: AppColors.teal,
                  backgroundColor: surface,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                        sliver: SliverToBoxAdapter(
                          child: _CourseHero(
                            isDark: isDark,
                            title: 'Your learning library',
                            subtitle:
                                'Open a lesson to study the material and build your English step by step.',
                          ),
                        ),
                      ),

                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Stage 2 Lessons',
                                  style: GoogleFonts.poppins(
                                    color: text,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.teal.withValues(
                                    alpha: isDark ? 0.16 : 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '28 lessons',
                                  style: GoogleFonts.poppins(
                                    color: isDark
                                        ? AppColors.teal
                                        : AppColors.deepNavy,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 28),
                        sliver: SliverList.separated(
                          itemCount: daysData.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final dayItem = daysData[index];
                            final String day = dayItem['day'];
                            final String title = MaterialStore.titleForDay('English', 'stage2', day) ?? dayItem['title'];
                            final String subtitle = dayItem['subtitle'];
                            final String? pdfPath = dayItem['pdfPath'];
                            final bool isPractice =
                                dayItem['isPractice'] ?? false;
                            final bool isPdfAvailable = pdfPath != null || MaterialStore.hasDay('English', 'stage2', day);

                            return _LessonCard(
                              day: day,
                              title: title,
                              subtitle: subtitle,
                              isPractice: isPractice,
                              isPdfAvailable: isPdfAvailable,
                              isDark: isDark,
                              surface: surface,
                              surfaceSoft: surfaceSoft,
                              text: text,
                              secondary: secondary,
                              border: border,
                              onTap: () {
                                if (isPdfAvailable) {
                                  openLessonPdf(
                                    language: 'English',
                                    stage: 'stage2',
                                    dayLabel: day,
                                    title: title,
                                    fallback: () {
                                    // offline + the new PDF not saved yet, and no copy inside the app
                                    if (pdfPath == null) {
                                      Get.snackbar('Please connect to the internet', 'This lesson downloads once, then opens without internet.',
                                          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
                                      return;
                                    }
                                    Get.to(() => PdfViewerScreen(title: '$day: $title', assetPath: pdfPath));
                                  },
                                  );
                                } else {
                                  _showDemoDialog(
                                    context,
                                    isDark,
                                    text,
                                    secondary,
                                    surface,
                                    border,
                                  );
                                }
                              },
                            );
                          },
                        ),
                      ),
                      // 📥 new / updated PDFs from the admin (saved offline on the phone)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                        sliver: SliverToBoxAdapter(
                          child: AdminMaterialSection(language: 'English', stage: 'stage2', builtInDays: daysData.length),
                        ),
                      ),

                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _showDemoDialog(
    BuildContext context,
    bool isDark,
    Color text,
    Color secondary,
    Color surface,
    Color border,
  ) {
    Get.dialog(
      Dialog(
        backgroundColor: surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: AppColors.yellow.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_lesson_rounded,
                  color: AppColors.navy,
                  size: 27,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Day 1 Demo Class',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Day 1 is an interactive Demo Class & Orientation session conducted live by the teacher. No PDF reading is required.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: secondary,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: Get.back,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Got it',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.70 : 0.35),
    );
  }
}

// --- STAGE ATTENDANCE WIDGET ---
const double instituteLat = 17.729417;
const double instituteLng = 83.312231;
const double allowedRadius = 100.0; // same as the server (indoor GPS can be 30–60 m off)

class StageAttendanceWidget extends StatefulWidget {
  final String stageName;

  // language: 'Hindi' on Hindi screens → the server knows which course it is
  final String language;

  const StageAttendanceWidget({super.key, required this.stageName, this.language = 'English'});

  @override
  State<StageAttendanceWidget> createState() => _StageAttendanceWidgetState();
}

class _StageAttendanceWidgetState extends State<StageAttendanceWidget> {
  final authController = Get.find<AuthController>();

  bool isAttendanceLoading = false;
  bool isMarkedToday = false;
  String? currentBatchSlot;
  String attendanceStatusText = "Not Marked";

  Color _deepOceanBlue(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.teal : AppColors.navy;
  }

  Color _tealMist(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.teal : AppColors.teal;
  }

  Color _goldenYellow(BuildContext context) => AppColors.yellow;

  Color _cardColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkSurface : AppColors.surface;
  }

  Color _primaryText(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkText : AppColors.text;
  }

  Color _secondaryText(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  }

  Color _borderColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkBorder : AppColors.border;
  }

  @override
  void initState() {
    super.initState();
    _calculateCurrentBatch();
    _checkIfAlreadyMarkedToday();
  }

  void _calculateCurrentBatch() {
    final now = DateTime.now();
    final int currentMinutes = now.hour * 60 + now.minute;

    String? slot;
    if (currentMinutes >= 330 && currentMinutes < 420) {
      slot = "5:30 AM - 7:00 AM";
    } else if (currentMinutes >= 420 && currentMinutes < 510) {
      slot = "7:00 AM - 8:30 AM";
    } else if (currentMinutes >= 540 && currentMinutes < 630) {
      slot = "9:00 AM - 10:30 AM";
    } else if (currentMinutes >= 630 && currentMinutes < 720) {
      slot = "10:30 AM - 12:00 PM";
    } else if (currentMinutes >= 930 && currentMinutes < 1020) {
      slot = "3:30 PM - 5:00 PM";
    } else if (currentMinutes >= 1020 && currentMinutes < 1110) {
      slot = "5:00 PM - 6:30 PM";
    } else if (currentMinutes >= 1110 && currentMinutes < 1400) {
      slot = "6:30 PM - 8:00 PM";
    }

    if (mounted) setState(() => currentBatchSlot = slot);
  }

  Future<void> _checkIfAlreadyMarkedToday() async {
    final userData = authController.userData;
    final userId = userData['id'] ?? userData['_id'];
    if (userId == null) return;

    final now = DateTime.now();
    final todayStr = "${now.day}-${now.month}-${now.year}";

    try {
      final response = await http.get(
        Uri.parse("${ApiEndpoints.myAttendance}?userId=$userId"),
        headers: ApiHeaders.auth(), // 🔐 login token
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List records = data['records'] ?? [];

        final todayRecord = records.firstWhere(
          (r) =>
              r['date'] == todayStr &&
              r['stage']?.toString().toLowerCase() ==
                  widget.stageName.toLowerCase(),
          orElse: () => null,
        );

        if (todayRecord != null && mounted) {
          setState(() {
            isMarkedToday = true;
            attendanceStatusText = todayRecord['status'] ?? "Present";
          });
        }
      }
    } catch (_) {}
  }

  Future<void> markAttendance() async {
    setState(() => isAttendanceLoading = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        Get.defaultDialog(
          title: "Enable GPS",
          titlePadding: const EdgeInsets.only(top: 20, bottom: 8),
          titleStyle: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: _primaryText(context),
          ),
          middleText:
              "Your device GPS is turned off. Please turn it on to check in.",
          middleTextStyle: GoogleFonts.poppins(
            color: _secondaryText(context),
            fontSize: 13,
          ),
          backgroundColor: _cardColor(context),
          radius: 16,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 10,
          ),
          confirm: SizedBox(
            height: 40,
            child: ElevatedButton(
              onPressed: () async {
                Get.back();
                await Geolocator.openLocationSettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _deepOceanBlue(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                "Open Settings",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          cancel: SizedBox(
            height: 40,
            child: TextButton(
              onPressed: () => Get.back(),
              child: Text(
                "Cancel",
                style: GoogleFonts.poppins(color: _secondaryText(context)),
              ),
            ),
          ),
        );
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          Get.snackbar(
            "Permission Denied",
            "Location permission is required to check in.",
            backgroundColor: AppColors.error,
            colorText: Colors.white,
          );
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        Get.defaultDialog(
          title: "Permission Required",
          titlePadding: const EdgeInsets.only(top: 20, bottom: 8),
          titleStyle: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: _primaryText(context),
          ),
          middleText:
              "Location permission is permanently blocked. Please allow location in App Settings.",
          middleTextStyle: GoogleFonts.poppins(
            color: _secondaryText(context),
            fontSize: 13,
          ),
          backgroundColor: _cardColor(context),
          radius: 16,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 10,
          ),
          confirm: SizedBox(
            height: 40,
            child: ElevatedButton(
              onPressed: () async {
                Get.back();
                await Geolocator.openAppSettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _deepOceanBlue(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                "Open Settings",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          cancel: SizedBox(
            height: 40,
            child: TextButton(
              onPressed: () => Get.back(),
              child: Text(
                "Cancel",
                style: GoogleFonts.poppins(color: _secondaryText(context)),
              ),
            ),
          ),
        );
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      double distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        instituteLat,
        instituteLng,
      );

      if (distance > allowedRadius) {
        Get.snackbar(
          "Out of Range",
          "You are ${distance.toInt()}m away. You must be inside the institute (${allowedRadius.toInt()}m) to check in.",
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
        return;
      }

      final userData = authController.userData;
      final response = await http.post(
        Uri.parse(ApiEndpoints.markAttendance),
        headers: ApiHeaders.json(), // 🔐 login token (server needs it)
        body: jsonEncode({
          "userId": userData['id'] ?? userData['_id'],
          "stage": widget.stageName,
          "language": widget.language,
          "batchTime": currentBatchSlot ?? "General Batch",
          "lat": position.latitude,
          "lng": position.longitude,
        }),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        setState(() {
          isMarkedToday = true;
          attendanceStatusText = body['record']?['status'] ?? "Present";
        });
        Get.snackbar(
          "Checked In!",
          "Marked $attendanceStatusText for ${widget.stageName}",
          backgroundColor: _tealMist(context),
          colorText: Colors.white,
        );
      } else {
        final body = jsonDecode(response.body);
        Get.snackbar(
          "Notice",
          body['message'] ?? "Attendance already marked.",
          backgroundColor: AppColors.yellow,
          colorText: _primaryText(context),
        );
      }
    } catch (e) {
      Get.snackbar(
        "Error",
        "Check-in failed: $e",
        backgroundColor: AppColors.error,
        colorText: Colors.white,
      );
    } finally {
      if (mounted) setState(() => isAttendanceLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final String userMode = (authController.userData['mode'] ?? "online")
          .toString()
          .toLowerCase();

      // 🎓 finished stage (promoted / dropout) → study material only, no attendance button
      if (userMode != "offline" ||
          !StageAccess.live(authController.userData, widget.language, StageAccess.key(widget.stageName))) {
        return const SizedBox.shrink();
      }

      if (isMarkedToday) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _tealMist(context).withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _tealMist(context).withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: _goldenYellow(context),
                size: 28,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attendanceStatusText,
                      style: GoogleFonts.poppins(
                        color: _goldenYellow(context),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      "${widget.stageName} • ${currentBatchSlot ?? 'Active Session'}",
                      style: GoogleFonts.poppins(
                        color: _secondaryText(context),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }

      if (currentBatchSlot != null) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardColor(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Mark Classroom Attendance",
                style: GoogleFonts.poppins(
                  color: _primaryText(context),
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "Current Batch: $currentBatchSlot",
                style: GoogleFonts.poppins(
                  color: _secondaryText(context),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: isAttendanceLoading ? null : markAttendance,
                  icon: Icon(
                    Icons.location_on_rounded,
                    size: 18,
                    color: _goldenYellow(context),
                  ),
                  label: Text(
                    isAttendanceLoading
                        ? "Verifying GPS Location..."
                        : "I Am Here (Check-In)",
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _deepOceanBlue(context),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _cardColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borderColor(context)),
        ),
        child: Text(
          "Class check-in will open when your scheduled batch starts.",
          style: GoogleFonts.poppins(
            color: _secondaryText(context),
            fontSize: 12,
          ),
          textAlign: TextAlign.center,
        ),
      );
    });
  }
}

class _CourseHero extends StatelessWidget {
  final bool isDark;
  final String title;
  final String subtitle;

  const _CourseHero({
    required this.isDark,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 17),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [AppColors.darkSurface2, AppColors.deepNavy]
              : [AppColors.blue, AppColors.navy],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: isDark ? 0.20 : 0.12),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.yellow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'STAGE 2',
                  style: GoogleFonts.poppins(
                    color: AppColors.deepNavy,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'COURSE MATERIAL',
                style: GoogleFonts.poppins(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  final String day;
  final String title;
  final String subtitle;
  final bool isPractice;
  final bool isPdfAvailable;
  final bool isDark;
  final Color surface;
  final Color surfaceSoft;
  final Color text;
  final Color secondary;
  final Color border;
  final VoidCallback onTap;

  const _LessonCard({
    required this.day,
    required this.title,
    required this.subtitle,
    required this.isPractice,
    required this.isPdfAvailable,
    required this.isDark,
    required this.surface,
    required this.surfaceSoft,
    required this.text,
    required this.secondary,
    required this.border,
    required this.onTap,
  });

  String get dayNumber {
    final match = RegExp(r'\d+').firstMatch(day);
    return match?.group(0) ?? day;
  }

  @override
  Widget build(BuildContext context) {
    final accent = isPractice ? AppColors.yellow : AppColors.navy;
    final cardBorder = isPractice
        ? AppColors.yellow.withValues(alpha: 0.55)
        : border;

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 78),
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cardBorder),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : AppColors.navy).withValues(
                  alpha: isDark ? 0.14 : 0.055,
                ),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 54,
                decoration: BoxDecoration(
                  gradient: isPractice
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.yellow, AppColors.warning],
                        )
                      : LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.blue, AppColors.deepNavy],
                        ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'DAY',
                      style: GoogleFonts.poppins(
                        color: isPractice ? AppColors.deepNavy : Colors.white,
                        fontSize: 7,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      dayNumber,
                      style: GoogleFonts.poppins(
                        color: isPractice ? AppColors.deepNavy : Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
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
                        if (isPractice) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.yellow.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'PRACTICE',
                              style: GoogleFonts.poppins(
                                color: isDark
                                    ? AppColors.yellow
                                    : AppColors.deepNavy,
                                fontSize: 7,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: text,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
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
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          isPdfAvailable
                              ? Icons.picture_as_pdf_rounded
                              : Icons.play_circle_outline_rounded,
                          color: isPractice ? accent : AppColors.teal,
                          size: 10,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isPdfAvailable ? 'PDF lesson' : 'Live demo class',
                          style: GoogleFonts.poppins(
                            color: secondary.withValues(alpha: 0.9),
                            fontSize: 8,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  isPdfAvailable
                      ? Icons.arrow_forward_rounded
                      : Icons.play_arrow_rounded,
                  color: AppColors.teal,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PdfViewerScreen extends StatefulWidget {
  final String title;
  final String assetPath;

  const PdfViewerScreen({
    super.key,
    required this.title,
    required this.assetPath,
  });

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  String? localPath;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPdfFromAsset();
  }

  Future<void> _loadPdfFromAsset() async {
    try {
      final bytes = await rootBundle.load(widget.assetPath);
      final dir = await getTemporaryDirectory();
      final filename = widget.assetPath.split('/').last;
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      if (mounted) {
        setState(() {
          localPath = file.path;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? AppColors.darkBackground : AppColors.background;
    final text = isDark ? AppColors.darkText : AppColors.text;
    final secondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    final pdfSystemBarColor = AppColors.navy;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: pdfSystemBarColor,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: background,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(
          top: false, // 🎨 blue header goes behind the status bar (Android 15)
          bottom: false,
          child: Column(
            children: [
              Container(
                // status bar height + 58 → blue also behind the clock
                height: 58 + MediaQuery.paddingOf(context).top,
                padding: EdgeInsets.fromLTRB(
                  8,
                  MediaQuery.paddingOf(context).top,
                  8,
                  0,
                ),
                decoration: const BoxDecoration(color: AppColors.navy),
                child: Row(
                  children: [
                    _HeaderButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onTap: Get.back,
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.teal,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Stage 2  •  Lesson material',
                            style: GoogleFonts.poppins(
                              color: Colors.white.withValues(alpha: 0.68),
                              fontSize: 8.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _HeaderButton(
                      icon: Icons.refresh_rounded,
                      onTap: _loadPdfFromAsset,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: AppColors.teal),
                      )
                    : localPath != null
                    ? Stack(
                        children: [
                          Positioned.fill(
                            child: Container(
                              color: isDark
                                  ? AppColors.darkBackground
                                  : const Color(0xFFF5F8FA),
                              padding: EdgeInsets.zero,
                              child: PDFView(
                                filePath: localPath,
                                enableSwipe: true,
                                swipeHorizontal: false,
                                autoSpacing: false,
                                pageFling: false, // smooth scroll (no jumping to the last page)
                                pageSnap: false,
                                fitPolicy: FitPolicy.WIDTH,
                                backgroundColor: isDark
                                    ? AppColors.darkBackground
                                    : const Color(0xFFF5F8FA),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 14,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.darkSurface2
                                      : AppColors.deepNavy,
                                  borderRadius: BorderRadius.circular(22),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.18,
                                      ),
                                      blurRadius: 12,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.menu_book_rounded,
                                      color: AppColors.yellow,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      'Swipe to read lesson',
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 62,
                                height: 62,
                                decoration: BoxDecoration(
                                  color: AppColors.error10,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.error_outline_rounded,
                                  color: AppColors.error,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Unable to load document',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  color: text,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Please try opening the lesson again.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  color: secondary,
                                  fontSize: 11,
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
      ),
    );
  }
}