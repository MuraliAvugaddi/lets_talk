import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'package:lets_talk/Screens/app_colors.dart';
import 'package:lets_talk/services/stage_messages.dart';

/// 🔔 Bell for the home screen header — red count = new messages
class StageMessagesBell extends StatefulWidget {
  /// circle = round bell (new home header) • false = rounded square (old look)
  final bool circle;
  const StageMessagesBell({super.key, this.circle = false});

  @override
  State<StageMessagesBell> createState() => _StageMessagesBellState();
}

class _StageMessagesBellState extends State<StageMessagesBell> {
  @override
  void initState() {
    super.initState();
    // after the first frame (never change Rx values while building)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) StageMessages.refresh(); // starts live updates too
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Get.to(() => const StageMessagesScreen()),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.11),
          shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: widget.circle ? null : BorderRadius.circular(13),
          border: Border.all(color: Colors.white.withValues(alpha: widget.circle ? 0.22 : 0.16)),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Center(
              child: Icon(
                Icons.notifications_none_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
            Obx(() {
              final n = StageMessages.unread.value;
              if (n <= 0) return const SizedBox.shrink();
              return Positioned(
                right: -4,
                top: -4,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppColors.deepNavy, width: 1.5),
                  ),
                  child: Text(
                    n > 9 ? '9+' : '$n',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// 📨 Messages from the institute — only the ones for this student's stage
class StageMessagesScreen extends StatefulWidget {
  const StageMessagesScreen({super.key});

  @override
  State<StageMessagesScreen> createState() => _StageMessagesScreenState();
}

class _StageMessagesScreenState extends State<StageMessagesScreen> {
  Worker? _seenWorker;
  Set<String> _newIds = {};

  @override
  void initState() {
    super.initState();
    // remember what was new when the page opened (those get a "NEW" tag)
    _newIds = StageMessages.items
        .take(StageMessages.unread.value)
        .map((m) => m.id)
        .toSet();
    // ⚠️ change the 🔔 count only AFTER this page is drawn
    //    (changing it while Flutter is building = red error screen)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      StageMessages.markAllRead();
      StageMessages.refresh(force: true).then((_) {
        if (mounted) StageMessages.markAllRead();
      });
      // a message arrives while the page is open → it is read
      _seenWorker = ever(StageMessages.unread, (int n) {
        if (n > 0 && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) StageMessages.markAllRead();
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _seenWorker?.dispose();
    super.dispose();
  }

  String _when(DateTime t) {
    final now = DateTime.now();
    final d = now.difference(t);
    if (d.inMinutes < 1) return 'Just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(t.year, t.month, t.day);
    final time = DateFormat('h:mm a').format(t);
    if (day == today) return 'Today, $time';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, $time';
    }
    return DateFormat('d MMM, h:mm a').format(t);
  }

  Color _langColor(String language) => language == 'Hindi'
      ? const Color(0xFF3A939B)
      : language == 'All'
      ? AppColors.blue
      : AppColors.navy;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? AppColors.darkBackground : AppColors.background;
    final surface = isDark ? AppColors.darkSurface : AppColors.surface;
    final text = isDark ? AppColors.darkText : AppColors.text;
    final secondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.border;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: AppColors.deepNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: Text(
          'Messages',
          style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.navy,
        backgroundColor: surface,
        onRefresh: () => StageMessages.refresh(force: true),
        child: Obx(() {
          final list = StageMessages.items.toList();
          if (StageMessages.loading.value && list.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.navy),
            );
          }
          if (list.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 120),
                Icon(
                  Icons.notifications_off_outlined,
                  size: 54,
                  color: secondary.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 12),
                Text(
                  'No messages yet',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: text,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Messages from the institute for your stage\nwill appear here.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(color: secondary, fontSize: 12),
                ),
              ],
            );
          }
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final m = list[i];
              final isNew = _newIds.contains(m.id);
              final c = _langColor(m.language);
              return GestureDetector(
                onLongPress: () {
                  Clipboard.setData(ClipboardData(text: m.message));
                  Get.snackbar(
                    'Copied',
                    'Message copied',
                    snackPosition: SnackPosition.BOTTOM,
                    margin: const EdgeInsets.all(12),
                    duration: const Duration(seconds: 1),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isNew ? c.withValues(alpha: 0.55) : border,
                      width: isNew ? 1.3 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.navy.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: c.withValues(alpha: isDark ? 0.20 : 0.10),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              _kindIcon(m.kind),
                              color: isDark ? AppColors.periwinkle : c,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.title.isNotEmpty
                                      ? m.title
                                      : 'Message from institute',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    color: text,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _when(m.createdAt),
                                  style: GoogleFonts.poppins(
                                    color: secondary,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isNew)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.error,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'NEW',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SelectableText(
                        m.message,
                        style: GoogleFonts.poppins(
                          color: text,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                      if (m.group.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.withValues(alpha: isDark ? 0.18 : 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'For: ${m.group}',
                            style: GoogleFonts.poppins(
                              color: isDark ? AppColors.periwinkle : c,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
/// icon for each kind of institute notification
IconData _kindIcon(String kind) {
  switch (kind) {
    case 'special':
      return Icons.mic_rounded;
    case 'rain':
      return Icons.wifi_rounded;
    case 'test':
      return Icons.quiz_rounded;
    case 'fee':
      return Icons.payments_rounded;
    case 'stage':
      return Icons.emoji_events_rounded;
    case 'notice':
      return Icons.campaign_rounded;
    default:
      return Icons.mail_rounded;
  }
}
