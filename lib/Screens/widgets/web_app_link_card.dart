import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:lets_talk/Screens/app_colors.dart';

// =====================================================================
// 💻 WEB APP LINK — last card on the English and Hindi home screens
// "Use Let's Speak on a laptop / computer" → app.speakwithsurendra.com
//   Open → browser · Copy → paste it on the laptop / share it on WhatsApp
// =====================================================================
class WebAppLinkCard extends StatelessWidget {
  const WebAppLinkCard({super.key});

  static const String url = 'https://app.speakwithsurendra.com/';
  static const String shown = 'app.speakwithsurendra.com';

  Future<void> _open() async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok) _copy(message: 'Could not open the browser — link copied instead.');
  }

  void _copy({String message = 'Paste it in Chrome on your laptop or computer.'}) {
    Clipboard.setData(const ClipboardData(text: url));
    Get.snackbar(
      'Link copied',
      message,
      backgroundColor: AppColors.navy,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(14),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.darkText : AppColors.text;
    final secondary = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.deepNavy, AppColors.navy]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.laptop_mac_rounded, color: AppColors.yellow, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Learn on your laptop too',
                      style: GoogleFonts.poppins(color: text, fontSize: 13.5, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Same account, same classes — open it in Chrome.',
                      style: GoogleFonts.poppins(color: secondary, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // the link itself (tap = copy)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _copy,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface2 : AppColors.navy.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.link_rounded, size: 18, color: isDark ? AppColors.teal : AppColors.navy),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      shown,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: isDark ? AppColors.teal : AppColors.navy,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(Icons.copy_rounded, size: 16, color: secondary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _copy,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: Text('Copy link', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: isDark ? AppColors.darkText : AppColors.navy,
                    minimumSize: const Size(0, 40),
                    side: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _open,
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text('Open website', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.teal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
