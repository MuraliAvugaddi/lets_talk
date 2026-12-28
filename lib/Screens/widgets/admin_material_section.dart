import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:lets_talk/Screens/app_colors.dart';
import 'package:lets_talk/services/material_store.dart';

/// 📚 Open a lesson: the admin's NEWER PDF for this day if there is one
/// (saved on the phone), otherwise the material inside the app ([fallback]).
Future<void> openLessonPdf({
  required String language,
  required String stage,
  required String dayLabel, // "Day 6"
  required String title,
  required VoidCallback fallback,
}) async {
  final day = int.tryParse(dayLabel.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  final item = day > 0 ? MaterialStore.itemForDay(language, stage, day) : null;
  if (item == null) {
    fallback();
    return;
    
  }
  final file = await MaterialStore.ensure(item);
  if (file == null) {
    fallback(); // offline + not saved yet → the copy inside the app
    return;
  }
  Get.to(() => MaterialPdfScreen(title: '$dayLabel: ${item.title.isNotEmpty ? item.title : title}', file: file, stage: stage));
}

/// 📥 Lessons the admin uploaded for this stage — same look as the lesson list
/// of Stage 1. Each PDF downloads once (automatically) and opens offline.
/// Shows nothing when the admin has not uploaded anything for this stage.
class AdminMaterialSection extends StatefulWidget {
  final String language; // English / Hindi
  final String stage; // stage6
  /// true on stages without lessons inside the app (they become the main list)
  final bool comingSoonStage;

  /// how many days the app's own lesson list has (Day 1 … N). A re-uploaded day
  /// (e.g. Day 25) REPLACES that day in its own place in the list — this section
  /// only shows the EXTRA days after N (Day 29, 30 …), below the list.
  final int builtInDays;

  const AdminMaterialSection({
    super.key,
    required this.language,
    required this.stage,
    this.comingSoonStage = false,
    this.builtInDays = 0,
  });

  @override
  State<AdminMaterialSection> createState() => _AdminMaterialSectionState();
}

class _AdminMaterialSectionState extends State<AdminMaterialSection> {
  /// 📅 month-wise stages (English Stage 5 / 6 / 7): the month the student opened
  int? _month;

  @override
  void initState() {
    super.initState();
    // new / updated PDFs of this stage are saved in the background
    MaterialStore.syncStage(widget.language, widget.stage);
  }

  String get _stageNo => widget.stage.replaceAll(RegExp(r'[^0-9]'), '');

  Future<void> _open(MaterialItem m) async {
    HapticFeedback.selectionClick();
    final file = await MaterialStore.ensure(m);
    if (!mounted) return;
    if (file == null) {
      Get.snackbar(
        'Could not download',
        MaterialStore.errors[m.id] ??
            'Please check your internet once — after the first download it opens without internet.',
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
      );
      return;
    }
    Get.to(() => MaterialPdfScreen(title: '${m.dayLabel}: ${m.title}', file: file, stage: widget.stage));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.surface;
    final text = isDark ? AppColors.darkText : AppColors.text;
    final secondary = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.border;

    return Obx(() {
      // touch the Rx values so the list updates live
      MaterialStore.progress.length;
      MaterialStore.saved.length;
      MaterialStore.errors.length;
      var all = MaterialStore.itemsFor(widget.language, widget.stage);
      // 🔁 days that are already in the lesson list open from there (same place) → not repeated here
      if (!widget.comingSoonStage) {
        all = all.where((m) => m.month != 0 || m.day > widget.builtInDays).toList()
          ..sort((a, b) => a.day.compareTo(b.day));
      }
      // 📅 English Stage 5 / 6 / 7 → Month 1 / Month 2 / Month 3 tabs
      final int months = MaterialStore.monthsFor(widget.language, widget.stage);
      // month-wise stages always show their month tabs (even before uploads)
      if (all.isEmpty && months == 0) return const SizedBox.shrink();
      int month = 0;
      if (months > 0) {
        final withData = all.map((m) => m.month).where((m) => m >= 1 && m <= months).toSet();
        // default: the newest month that has lessons (or Month 1)
        month = _month ?? (withData.isEmpty ? 1 : withData.reduce((a, b) => a > b ? a : b));
      }
      final list = months > 0 ? all.where((m) => m.month == month).toList() : all;

      final ready = list.where(MaterialStore.isSaved).length;
      final heading = widget.comingSoonStage ? 'Stage $_stageNo Lessons' : 'More lessons';
      final chip = widget.comingSoonStage
          ? '${list.length} lesson${list.length == 1 ? '' : 's'}'
          : (ready == list.length ? '✓ saved offline' : '$ready/${list.length} saved');

      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---- heading: same as "Stage 1 Lessons • 28 lessons" ----
            Row(
              children: [
                Expanded(
                  child: Text(
                    heading,
                    style: GoogleFonts.poppins(color: text, fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.teal.withValues(alpha: isDark ? 0.16 : 0.10),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    chip,
                    style: GoogleFonts.poppins(
                      color: isDark ? AppColors.teal : AppColors.deepNavy,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (!widget.comingSoonStage) ...[
              const SizedBox(height: 3),
              Text(
                'From your institute • saved on your phone, opens without internet',
                style: GoogleFonts.poppins(color: secondary, fontSize: 9.5),
              ),
            ],
            if (months > 0) ...[
              const SizedBox(height: 10),
              _monthTabs(all, months, month, isDark: isDark, text: text, secondary: secondary, border: border),
            ],
            const SizedBox(height: 10),
            if (months > 0 && list.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 14),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: [
                    Icon(Icons.event_note_rounded, color: secondary, size: 26),
                    const SizedBox(height: 6),
                    Text(
                      'Month $month lessons are not uploaded yet',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(color: text, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'They appear here as soon as the institute uploads them.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(color: secondary, fontSize: 9.5),
                    ),
                  ],
                ),
              ),
            ...list.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _lessonCard(m, isDark: isDark, surface: surface, text: text, secondary: secondary, border: border),
              ),
            ),
          ],
        ),
      );
    });
  }

  /// 📅 Month 1 · Month 2 · Month 3 — tap to see that month's days
  Widget _monthTabs(
    List<MaterialItem> all,
    int months,
    int selected, {
    required bool isDark,
    required Color text,
    required Color secondary,
    required Color border,
  }) {
    return Row(
      children: [
        for (var i = 1; i <= months; i++) ...[
          if (i > 1) const SizedBox(width: 8),
          Expanded(
            child: Builder(builder: (_) {
              final count = all.where((m) => m.month == i).length;
              final on = i == selected;
              return Material(
                color: on
                    ? AppColors.navy
                    : (isDark ? AppColors.darkSurface : AppColors.surface),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _month = i);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: on ? AppColors.navy : border),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Month $i',
                          style: GoogleFonts.poppins(
                            color: on ? Colors.white : text,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          count == 0 ? 'coming soon' : '$count day${count == 1 ? '' : 's'}',
                          style: GoogleFonts.poppins(
                            color: on ? Colors.white.withValues(alpha: 0.8) : secondary,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  /// Same design as the lesson cards inside the app (DAY block • title • line • "PDF lesson" • arrow)
  Widget _lessonCard(
    MaterialItem m, {
    required bool isDark,
    required Color surface,
    required Color text,
    required Color secondary,
    required Color border,
  }) {
    final p = MaterialStore.progress[m.id];
    final isSaved = MaterialStore.isSaved(m);
    final err = MaterialStore.errors[m.id];

    // bottom line: PDF lesson • status
    final String status = p != null
        ? 'Downloading ${p > 0 ? '${(p * 100).round()}%' : '…'}'
        : err != null
        ? err
        : isSaved
        ? 'PDF lesson • saved offline'
        : 'PDF lesson${m.sizeLabel.isNotEmpty ? ' • ${m.sizeLabel}' : ''}';
    final Color statusColor = err != null && p == null ? AppColors.error : secondary.withValues(alpha: 0.9);

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: p != null ? null : () => _open(m),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 78),
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : AppColors.navy).withValues(alpha: isDark ? 0.14 : 0.055),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // DAY block
              Container(
                width: 46,
                height: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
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
                        color: Colors.white,
                        fontSize: 7,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${m.day}',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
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
                        Expanded(
                          child: Text(
                            m.title.isNotEmpty ? m.title : 'Day ${m.day}',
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
                        if (m.version > 1) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.yellow.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              'UPDATED',
                              style: GoogleFonts.poppins(
                                color: isDark ? AppColors.yellow : AppColors.deepNavy,
                                fontSize: 6.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (m.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        m.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(color: secondary, fontSize: 9, fontWeight: FontWeight.w500),
                      ),
                    ],
                    const SizedBox(height: 3),
                    if (p != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 2),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: p > 0 ? p : null,
                            minHeight: 3,
                            backgroundColor: AppColors.teal.withValues(alpha: 0.12),
                            valueColor: const AlwaysStoppedAnimation(AppColors.teal),
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        Icon(
                          err != null && p == null
                              ? Icons.error_outline_rounded
                              : (isSaved ? Icons.offline_pin_rounded : Icons.picture_as_pdf_rounded),
                          color: err != null && p == null ? AppColors.error : AppColors.teal,
                          size: 10,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            status,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(color: statusColor, fontSize: 8, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // arrow (same as the app lessons)
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.teal.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: p != null
                    ? const Padding(
                        padding: EdgeInsets.all(9),
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.teal),
                      )
                    : Icon(
                        isSaved || err == null ? Icons.arrow_forward_rounded : Icons.refresh_rounded,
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

/// "Materials coming soon" — hidden as soon as the admin uploads something
class MaterialComingSoon extends StatelessWidget {
  final String language;
  final String stage;
  final Widget child;

  const MaterialComingSoon({super.key, required this.language, required this.stage, required this.child});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      MaterialStore.items.length;
      return MaterialStore.itemsFor(language, stage).isEmpty ? child : const SizedBox.shrink();
    });
  }
}

/// PDF viewer for a downloaded (offline) material file
class MaterialPdfScreen extends StatefulWidget {
  final String title;
  final File file;
  final String stage;

  const MaterialPdfScreen({super.key, required this.title, required this.file, required this.stage});

  @override
  State<MaterialPdfScreen> createState() => _MaterialPdfScreenState();
}

class _MaterialPdfScreenState extends State<MaterialPdfScreen> {
  int _page = 0;
  int _pages = 0;
  bool _error = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? AppColors.darkBackground : const Color(0xFFF5F8FA);
    final stageLabel = 'Stage ${widget.stage.replaceAll(RegExp(r'[^0-9]'), '')}';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.navy,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: Column(
          children: [
            Container(
              height: 58 + MediaQuery.paddingOf(context).top,
              padding: EdgeInsets.fromLTRB(8, MediaQuery.paddingOf(context).top, 8, 0),
              color: AppColors.navy,
              child: Row(
                children: [
                  IconButton(
                    onPressed: Get.back,
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: AppColors.teal, borderRadius: BorderRadius.circular(11)),
                    child: const Icon(Icons.picture_as_pdf_rounded, color: Colors.white, size: 20),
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
                          style: GoogleFonts.poppins(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '$stageLabel  •  Saved on phone',
                          style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.68), fontSize: 8.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _error
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(30),
                        child: Text(
                          'This PDF could not be opened. Pull down on the stage screen to download it again.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(fontSize: 13),
                        ),
                      ),
                    )
                  : Stack(
                      children: [
                        Positioned.fill(
                          child: PDFView(
                            filePath: widget.file.path,
                            enableSwipe: true,
                            swipeHorizontal: false,
                            autoSpacing: false,
                            pageFling: false, // smooth scroll (no jumping to the last page)
                            pageSnap: false,
                            fitPolicy: FitPolicy.WIDTH,
                            backgroundColor: background,
                            onRender: (pages) => setState(() => _pages = pages ?? 0),
                            onPageChanged: (page, total) => setState(() {
                              _page = page ?? 0;
                              _pages = total ?? _pages;
                            }),
                            onError: (_) => setState(() => _error = true),
                          ),
                        ),
                        if (_pages > 0)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 14,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.darkSurface2 : AppColors.deepNavy,
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: Text(
                                  'Page ${_page + 1} of $_pages',
                                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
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
    );
  }
}
