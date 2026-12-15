import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/Screens/app_colors.dart';
import 'package:lets_talk/services/stage_access.dart';

// =========================================================================
// 🎓 COURSE COMPLETED (student)
//   Shown on the English / Hindi home instead of "Select your stage & Join"
//   when the student finished the course:
//     • study material of ALL 7 stages stays open (list below on the home)
//     • no live classes / attendance / tests for this course any more
//   Tap → the Course Completed screen.
// =========================================================================
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

class CourseCompletedCard extends StatelessWidget {
  final String language; // English | Hindi
  const CourseCompletedCard({super.key, required this.language});

  @override
  Widget build(BuildContext context) {
    final user = Get.find<AuthController>().userData;
    final at = StageAccess.completedAt(user, language);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Get.to(() => CourseCompletedScreen(language: language)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [Color(0xFF0E7A55), Color(0xFF16A66A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(color: AppColors.success.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 8)),
            ],
          ),
          child: Row(children: [
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(16)),
              child: const Text('🎓', style: TextStyle(fontSize: 28)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$language course completed!',
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(
                  at == null
                      ? 'All 7 stages\' study material is open for you.'
                      : 'On ${at.day} ${_months[at.month - 1]} ${at.year} • all 7 stages\' material is open.',
                  style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.9), fontSize: 11.5),
                ),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ]),
        ),
      ),
    );
  }
}

class CourseCompletedScreen extends StatelessWidget {
  final String language;
  const CourseCompletedScreen({super.key, required this.language});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.darkText : AppColors.text;
    final secondary = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final surface = isDark ? AppColors.darkSurface : Colors.white;
    final user = Get.find<AuthController>().userData;
    final at = StageAccess.completedAt(user, language);
    final name = (user['name'] ?? '').toString().trim();

    Widget point(IconData icon, Color c, String title, String sub) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: c, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: GoogleFonts.poppins(color: text, fontSize: 13.5, fontWeight: FontWeight.w700)),
                Text(sub, style: GoogleFonts.poppins(color: secondary, fontSize: 11.5)),
              ]),
            ),
          ]),
        );

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: text,
        title: Text('Course Completed', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: text)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0E7A55), Color(0xFF16A66A)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(children: [
                    const Text('🎓', style: TextStyle(fontSize: 56)),
                    const SizedBox(height: 8),
                    Text(
                      name.isEmpty ? 'Congratulations!' : 'Congratulations, $name!',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'You completed the $language course — all 7 stages.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.92), fontSize: 13.5),
                    ),
                    if (at != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                        child: Text('Completed on ${at.day} ${_months[at.month - 1]} ${at.year}',
                            style: GoogleFonts.poppins(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(height: 18),
                point(Icons.menu_book_rounded, AppColors.success, 'All study material stays open',
                    'Stage 1 to Stage 7 — read and practise any time.'),
                point(Icons.videocam_off_rounded, AppColors.navy, 'Live classes have ended',
                    'No more $language classes, attendance or tests for you.'),
                point(Icons.support_agent_rounded, AppColors.blue, 'Want to learn more?',
                    'Talk to the institute about the next course.'),
                const SizedBox(height: 10),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: Text('Open study material', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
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
