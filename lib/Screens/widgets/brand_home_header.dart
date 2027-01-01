import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/Screens/app_colors.dart';
import 'package:lets_talk/Screens/stage_messages_screen.dart';

/// 🎨 NEW HOME HEADER (English + Hindi home screens)
///
///  [logo] | SPEAK WITH              (🌐 English)  (🔔)
///         | SURENDRA  ← yellow
///         | Learning English through real-life skills
///  [P]  Good to see you,  |  📖 English Learning
///       Purna             |     3 levels • 7 stages
///
/// [language] = 'English' or 'Hindi'
/// [web] = true on the website (flat card with space around it)
class BrandHomeHeader extends StatelessWidget {
  final String language;
  final bool web;

  const BrandHomeHeader({super.key, required this.language, this.web = false});

  static const String _logo = 'assets/images/logo_bubble_white.png';

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final topInset = web ? 0.0 : MediaQuery.of(context).padding.top;
    final isHindi = language == 'Hindi';

    return Container(
      width: double.infinity,
      margin: web ? const EdgeInsets.fromLTRB(12, 12, 12, 0) : EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.deepNavy, Color(0xFF0B3A5C)],
        ),
        borderRadius: web
            ? BorderRadius.circular(20)
            : const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
        boxShadow: web
            ? null
            : [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.22),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, topInset + 10, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ───── row 1: logo | brand text | language | bell ─────
                Row(
                  children: [
                    Image.asset(
                      _logo,
                      width: 62,
                      height: 66,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.record_voice_over_rounded, color: Colors.white),
                      ),
                    ),
                    Container(
                      width: 1.5,
                      height: 52,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                    Expanded(
                      // shrinks on small phones instead of overflowing
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SPEAK WITH',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                height: 1.0,
                                letterSpacing: 0.3,
                              ),
                            ),
                            Text(
                              'SURENDRA',
                              style: GoogleFonts.poppins(
                                color: AppColors.yellow,
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                height: 1.05,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isHindi
                                  ? 'Learning Hindi through real-life skills'
                                  : 'Learning English through real-life skills',
                              style: GoogleFonts.poppins(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 9,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _languagePill(isHindi ? 'हिंदी' : 'English'),
                    const SizedBox(width: 8),
                    // 🔔 messages from the institute for MY stage (red count = new)
                    const StageMessagesBell(circle: true),
                  ],
                ),
                const SizedBox(height: 14),

                // ───── row 2: avatar + name | 📖 language learning ─────
                Obx(() {
                  final rawName = auth.userData['name']?.toString().trim();
                  final name = (rawName == null || rawName.isEmpty) ? 'Learner' : rawName;
                  final initial = name.substring(0, 1).toUpperCase();

                  return Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                        ),
                        child: Text(
                          initial,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Good to see you,',
                              style: GoogleFonts.poppins(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                height: 1.1,
                              ),
                            ),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1.5,
                        height: 38,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.menu_book_rounded, color: AppColors.yellow, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                '$language Learning',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 24),
                            child: Text(
                              '3 levels • 7 stages',
                              style: GoogleFonts.poppins(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _languagePill(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language_rounded, color: AppColors.teal, size: 16),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
}
