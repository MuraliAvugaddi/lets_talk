import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'package:lets_talk/Screens/app_colors.dart';
import 'package:lets_talk/apis/batch_slots.dart';
import 'package:lets_talk/services/class_requests.dart';

// ======================================================================
// 🎨 small palette helper (light + dark)
// ======================================================================
class _P {
  final bool dark;
  _P(BuildContext c) : dark = Theme.of(c).brightness == Brightness.dark;
  Color get bg => dark ? AppColors.darkBackground : const Color(0xFFF1F6FA);
  Color get card => dark ? AppColors.darkSurface : AppColors.surface;
  Color get soft => dark ? AppColors.darkSurface2 : AppColors.surfaceSoft;
  Color get text => dark ? AppColors.darkText : AppColors.text;
  Color get sub => dark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  Color get line => dark ? AppColors.darkBorder : AppColors.border;
}

// ======================================================================
// helpers (shared)
// ======================================================================
class ReqStatus {
  final String label;
  final Color color;
  final IconData icon;
  const ReqStatus(this.label, this.color, this.icon);
}

ReqStatus requestStatus(String s) {
  switch (s) {
    case 'accepted':
      return const ReqStatus(
        'Accepted',
        AppColors.success,
        Icons.check_circle_rounded,
      );
    case 'escalated':
      return const ReqStatus(
        'With manager',
        Color(0xFF7C3AED),
        Icons.support_agent_rounded,
      );
    case 'solved':
      return const ReqStatus(
        'Solved',
        AppColors.success,
        Icons.verified_rounded,
      );
    default:
      return const ReqStatus(
        'Waiting for trainer',
        Color(0xFFD97706),
        Icons.hourglass_top_rounded,
      );
  }
}

class ReqType {
  final String label;
  final String hint;
  final IconData icon;
  final Color color;
  const ReqType(this.label, this.hint, this.icon, this.color);
}

ReqType requestType(String t) {
  switch (t) {
    case 'other_batch':
      return const ReqType(
        'Join another batch',
        'Attend a different timing',
        Icons.swap_horiz_rounded,
        AppColors.navy,
      );
    case 'absent':
      return const ReqType(
        "Can't attend",
        'Tell your trainer you will miss class',
        Icons.event_busy_rounded,
        Color(0xFFE07A3F),
      );
    default:
      return const ReqType(
        'Something else',
        'Ask your trainer anything',
        Icons.chat_bubble_outline_rounded,
        Color(0xFF0E9AA7),
      );
  }
}

Widget statusChip(ReqStatus st) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  decoration: BoxDecoration(
    color: st.color.withValues(alpha: 0.12),
    borderRadius: BorderRadius.circular(20),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(st.icon, size: 12, color: st.color),
      const SizedBox(width: 4),
      Text(
        st.label,
        style: GoogleFonts.poppins(
          color: st.color,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  ),
);

String _ymd(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// the class day of a request ("2026-11-27"); old requests → day it was sent
String requestDay(Map<String, dynamic> r) {
  final f = '${r['forDate'] ?? ''}';
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(f)) return f;
  final t = DateTime.tryParse(
    '${r['createdAt'] ?? r['lastActivityAt'] ?? ''}',
  )?.toLocal();
  return t == null ? '' : _ymd(t);
}

/// "Today" • "Tomorrow" • "Yesterday" • "Mon, 23 Nov"
String dayTitle(String ymd) {
  final d = DateTime.tryParse(ymd);
  if (d == null) return 'Earlier';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = DateTime(d.year, d.month, d.day).difference(today).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  return DateFormat(
    d.year == now.year ? 'EEE, d MMM' : 'EEE, d MMM yyyy',
  ).format(d);
}

String whenText(String iso) {
  final t = DateTime.tryParse(iso)?.toLocal();
  if (t == null) return '';
  final now = DateTime.now();
  final d = now.difference(t);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final time = DateFormat('h:mm a').format(t);
  if (day == today) return 'Today, $time';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday, $time';
  return DateFormat('d MMM, h:mm a').format(t);
}

String _timeOnly(String iso) {
  final t = DateTime.tryParse(iso)?.toLocal();
  return t == null ? '' : DateFormat('h:mm a').format(t);
}

/// "5:30 – 7:00 AM"  →  "6:30 – 8:00 PM"
Widget _batchLine(Map<String, dynamic> r, _P p) {
  final mine = BatchSlots.find(r['batchTime'])?.shortLabel ?? '';
  final want = BatchSlots.find(r['preferredBatch'])?.shortLabel ?? '';
  Widget pill(String t, Color c, {bool strike = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      t,
      style: GoogleFonts.poppins(
        color: c,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        decoration: strike ? TextDecoration.lineThrough : null,
      ),
    ),
  );
  if (mine.isEmpty && want.isEmpty) return const SizedBox.shrink();
  return Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 6,
    runSpacing: 4,
    children: [
      Icon(Icons.schedule_rounded, size: 14, color: p.sub),
      if (mine.isNotEmpty)
        pill(mine, p.sub, strike: want.isNotEmpty || r['type'] == 'absent'),
      if (want.isNotEmpty) ...[
        Icon(Icons.arrow_forward_rounded, size: 14, color: p.sub),
        pill(want, AppColors.teal),
      ],
    ],
  );
}

Widget _dayHeader(String ymd, int count, _P p) {
  final d = DateTime.tryParse(ymd);
  final title = dayTitle(ymd);
  final full = d == null ? '' : DateFormat('EEEE, d MMMM').format(d);
  final isNear = ['Today', 'Tomorrow', 'Yesterday'].contains(title);
  return Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
    child: Row(
      children: [
        Icon(
          Icons.calendar_today_rounded,
          size: 14,
          color: AppColors.navy.withValues(alpha: 0.8),
        ),
        const SizedBox(width: 6),
        Text(
          title,
          style: GoogleFonts.poppins(
            color: p.text,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (isNear && full.isNotEmpty) ...[
          const SizedBox(width: 6),
          Text(full, style: GoogleFonts.poppins(color: p.sub, fontSize: 11)),
        ],
        const SizedBox(width: 8),
        Expanded(child: Divider(color: p.line, height: 1)),
        const SizedBox(width: 8),
        Text(
          '$count',
          style: GoogleFonts.poppins(
            color: p.sub,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

// ======================================================================
// 🙋 MESSAGE MY TRAINER — requests list (grouped by day)
// ======================================================================
class ClassRequestsScreen extends StatefulWidget {
  const ClassRequestsScreen({super.key});

  @override
  State<ClassRequestsScreen> createState() => _ClassRequestsScreenState();
}

class _ClassRequestsScreenState extends State<ClassRequestsScreen> {
  String filter = 'all'; // all | waiting | done

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ClassRequests.refresh();
      ClassRequests.loadClasses();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _P(context);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: AppColors.deepNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: Text(
          'Message my trainer',
          style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        elevation: 2,
        onPressed: () => showNewRequestSheet(context),
        icon: const Icon(Icons.edit_rounded),
        label: Text(
          'New request',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.navy,
        onRefresh: ClassRequests.refresh,
        child: Obx(() {
          final all = ClassRequests.items.toList();
          ClassRequests.tick.value; // rebuild on updates
          if (ClassRequests.loading.value && all.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.navy),
            );
          }
          if (all.isEmpty) return _empty(p);

          // answered by trainer (accepted) or manager (solved) = done
          bool isDone(Map r) =>
              r['status'] == 'accepted' || r['status'] == 'solved';
          final done = all.where(isDone).length;
          final waiting = all.length - done;
          final list = all.where((r) {
            if (filter == 'waiting') return !isDone(r);
            if (filter == 'done') return isDone(r);
            return true;
          }).toList();

          // group by class day, newest day first
          final groups = <String, List<Map<String, dynamic>>>{};
          for (final r in list) {
            groups.putIfAbsent(requestDay(r), () => []).add(r);
          }
          final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 100),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterPill(
                      'All',
                      all.length,
                      filter == 'all',
                      () => setState(() => filter = 'all'),
                    ),
                    _FilterPill(
                      'Waiting',
                      waiting,
                      filter == 'waiting',
                      () => setState(() => filter = 'waiting'),
                    ),
                    _FilterPill(
                      'Done',
                      done,
                      filter == 'done',
                      () => setState(() => filter = 'done'),
                    ),
                  ],
                ),
              ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Text(
                    'Nothing here',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(color: p.sub),
                  ),
                ),
              for (final d in days) ...[
                _dayHeader(d, groups[d]!.length, p),
                for (final r in groups[d]!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _StudentRequestCard(r: r),
                  ),
              ],
            ],
          );
        }),
      ),
    );
  }

  Widget _empty(_P p) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(28),
    children: [
      const SizedBox(height: 60),
      Center(
        child: Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            color: AppColors.teal.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.forum_rounded,
            size: 40,
            color: AppColors.teal,
          ),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'No requests yet',
        textAlign: TextAlign.center,
        style: GoogleFonts.poppins(
          color: p.text,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        "Can't come to your batch? Want to join another timing?\nTap “New request” — your trainer gets a notification.",
        textAlign: TextAlign.center,
        style: GoogleFonts.poppins(color: p.sub, fontSize: 12.5, height: 1.5),
      ),
    ],
  );
}

class _FilterPill extends StatelessWidget {
  final String label;
  final int count;
  final bool sel;
  final VoidCallback onTap;
  const _FilterPill(this.label, this.count, this.sel, this.onTap);

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: sel ? AppColors.navy : p.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: sel ? AppColors.navy : p.line),
          ),
          child: Text(
            '$label  $count',
            style: GoogleFonts.poppins(
              color: sel ? Colors.white : p.text,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _StudentRequestCard extends StatelessWidget {
  final Map<String, dynamic> r;
  const _StudentRequestCard({required this.r});

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    final st = requestStatus('${r['status']}');
    final ty = requestType('${r['type']}');
    final msgs = (r['messages'] as List?) ?? const [];
    final last = msgs.isEmpty
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(msgs.last as Map);
    final unread = ClassRequests.isUnread(r);
    final who = last['role'] == 'student' ? 'You' : '${last['byName'] ?? ''}';

    // clean card: soft shadow, teal outline only when there is a new reply
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: p.dark
            ? null
            : [
                BoxShadow(
                  color: AppColors.navy.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Get.to(() => RequestChatScreen(id: '${r['id']}')),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: unread ? AppColors.teal : p.line.withValues(alpha: 0.7),
                width: unread ? 1.5 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: ty.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(ty.icon, size: 18, color: ty.color),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ty.label,
                              style: GoogleFonts.poppins(
                                color: p.text,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${r['classLabel'] ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: p.sub,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (unread)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _batchLine(r, p),
                  if ('${last['text'] ?? ''}'.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${who.isEmpty ? '' : '$who: '}${last['text']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: p.text.withValues(alpha: 0.85),
                        fontSize: 12,
                        height: 1.4,
                        fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      statusChip(st),
                      const Spacer(),
                      Text(
                        whenText('${r['lastActivityAt']}'),
                        style: GoogleFonts.poppins(color: p.sub, fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// ✏️ NEW REQUEST — full page (keyboard never hides the Send button)
// ======================================================================
Future<void> showNewRequestSheet(BuildContext context) async {
  if (ClassRequests.classes.isEmpty) await ClassRequests.loadClasses();
  if (ClassRequests.classes.isEmpty) {
    Get.snackbar(
      'No class yet',
      'You can message a trainer after the institute gives you a class.',
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(12),
    );
    return;
  }
  await Get.to(() => const NewRequestScreen());
}

class NewRequestScreen extends StatefulWidget {
  const NewRequestScreen({super.key});

  @override
  State<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends State<NewRequestScreen> {
  late final List<Map<String, dynamic>> classes = ClassRequests.classes
      .toList();
  int pickedClass = 0;
  String type = 'other_batch';
  String batch = '';
  DateTime day = DateTime.now();
  final msgCtrl = TextEditingController();
  final msgFocus = FocusNode();
  bool sending = false;

  @override
  void dispose() {
    msgCtrl.dispose();
    msgFocus.dispose();
    super.dispose();
  }

  Map<String, dynamic> get c => classes[pickedClass];
  List get trainers => (c['trainerNames'] as List?) ?? const [];
  String get myBatch => '${c['batchTime'] ?? ''}';

  bool get canSend =>
      !sending &&
      (type != 'other_batch' || batch.isNotEmpty) &&
      (type != 'other' || msgCtrl.text.trim().isNotEmpty);

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  Future<void> _pickDay() async {
    final d = await showDatePicker(
      context: context,
      initialDate: day.isBefore(_today) ? _today : day,
      firstDate: _today,
      lastDate: _today.add(const Duration(days: 30)),
      helpText: 'Which class day?',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(
            ctx,
          ).colorScheme.copyWith(primary: AppColors.navy),
        ),
        child: child!,
      ),
    );
    if (d != null) setState(() => day = d);
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    setState(() => sending = true);
    final err = await ClassRequests.send(
      language: '${c['language']}',
      stage: '${c['stage']}',
      type: type,
      preferredBatch: batch,
      message: msgCtrl.text.trim(),
      forDate: _ymd(day),
    );
    if (!mounted) return;
    setState(() => sending = false);
    if (err == null) {
      Get.back();
      Get.snackbar(
        'Sent ✅',
        'Your trainer got a notification. You will be notified when they reply.',
        backgroundColor: AppColors.success,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(12),
      );
    } else {
      Get.snackbar(
        'Not sent',
        err,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(12),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    final dayIsToday = _ymd(day) == _ymd(_today);
    final dayIsTomorrow =
        _ymd(day) == _ymd(_today.add(const Duration(days: 1)));

    return Scaffold(
      backgroundColor: p.bg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: AppColors.deepNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: Text(
          'New request',
          style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                children: [
                  // 1) class
                  _Section(
                    n: 1,
                    title: classes.length > 1 ? 'Which class?' : 'Your class',
                    child: Column(
                      children: [
                        for (var i = 0; i < classes.length; i++)
                          _OptionTile(
                            selected: pickedClass == i,
                            icon: '${classes[i]['language']}' == 'Hindi'
                                ? Icons.translate_rounded
                                : Icons.school_rounded,
                            color: AppColors.navy,
                            title: '${classes[i]['classLabel']}',
                            subtitle:
                                ((classes[i]['trainerNames'] as List?) ??
                                        const [])
                                    .isEmpty
                                ? 'Goes to the manager'
                                : 'Trainer: ${((classes[i]['trainerNames'] as List?) ?? const []).join(', ')}',
                            onTap: () => setState(() {
                              pickedClass = i;
                              batch = '';
                            }),
                          ),
                      ],
                    ),
                  ),

                  // 2) what
                  _Section(
                    n: 2,
                    title: 'What do you need?',
                    child: Column(
                      children: [
                        for (final t in const [
                          'other_batch',
                          'absent',
                          'other',
                        ])
                          _OptionTile(
                            selected: type == t,
                            icon: requestType(t).icon,
                            color: requestType(t).color,
                            title: requestType(t).label,
                            subtitle: requestType(t).hint,
                            onTap: () => setState(() => type = t),
                          ),
                      ],
                    ),
                  ),

                  // 3) which day
                  _Section(
                    n: 3,
                    title: 'For which day?',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Chip(
                          label: 'Today',
                          sub: DateFormat('EEE, d MMM').format(_today),
                          sel: dayIsToday,
                          onTap: () => setState(() => day = _today),
                        ),
                        _Chip(
                          label: 'Tomorrow',
                          sub: DateFormat(
                            'EEE, d MMM',
                          ).format(_today.add(const Duration(days: 1))),
                          sel: dayIsTomorrow,
                          onTap: () => setState(
                            () => day = _today.add(const Duration(days: 1)),
                          ),
                        ),
                        _Chip(
                          label: (!dayIsToday && !dayIsTomorrow)
                              ? DateFormat('EEE, d MMM').format(day)
                              : 'Pick a date',
                          sub: 'Calendar',
                          icon: Icons.calendar_month_rounded,
                          sel: !dayIsToday && !dayIsTomorrow,
                          onTap: _pickDay,
                        ),
                      ],
                    ),
                  ),

                  // 4) which batch
                  if (type == 'other_batch')
                    _Section(
                      n: 4,
                      title: 'Join which batch?',
                      trailing: myBatch.isNotEmpty
                          ? Text(
                              'Yours: ${BatchSlots.shortOf(myBatch, fallback: myBatch)}',
                              style: GoogleFonts.poppins(
                                color: p.sub,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final g in [
                            [
                              'Morning',
                              BatchSlots.morning,
                              Icons.wb_sunny_rounded,
                            ],
                            [
                              'Evening',
                              BatchSlots.evening,
                              Icons.nights_stay_rounded,
                            ],
                          ]) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6, top: 2),
                              child: Row(
                                children: [
                                  Icon(
                                    g[2] as IconData,
                                    size: 14,
                                    color: p.sub,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    g[0] as String,
                                    style: GoogleFonts.poppins(
                                      color: p.sub,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final b in g[1] as List<BatchSlot>)
                                  _Chip(
                                    label: b.shortLabel,
                                    sub:
                                        b.label ==
                                            BatchSlots.find(myBatch)?.label
                                        ? 'Your batch'
                                        : b.title,
                                    sel: batch == b.label,
                                    disabled:
                                        b.label ==
                                        BatchSlots.find(myBatch)?.label,
                                    onTap: () =>
                                        setState(() => batch = b.label),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),

                  // 5) message
                  _Section(
                    n: type == 'other_batch' ? 5 : 4,
                    title: type == 'other'
                        ? 'Your message'
                        : 'Message (optional)',
                    child: TextField(
                      controller: msgCtrl,
                      focusNode: msgFocus,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: 500,
                      textCapitalization: TextCapitalization.sentences,
                      scrollPadding: const EdgeInsets.only(bottom: 140),
                      onChanged: (_) => setState(() {}),
                      style: GoogleFonts.poppins(color: p.text, fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: type == 'absent'
                            ? 'e.g. I have a family function'
                            : 'e.g. I have work in the morning today',
                        hintStyle: GoogleFonts.poppins(
                          color: p.sub.withValues(alpha: 0.7),
                          fontSize: 12.5,
                        ),
                        filled: true,
                        fillColor: p.soft,
                        contentPadding: const EdgeInsets.all(14),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: p.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: AppColors.teal,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ---- sticky bottom bar (moves up with the keyboard) ----
            Container(
              decoration: BoxDecoration(
                color: p.card,
                border: Border(top: BorderSide(color: p.line)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.send_to_mobile_rounded,
                            size: 14,
                            color: p.sub,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${trainers.isEmpty ? 'To the manager' : 'To ${trainers.join(', ')}'}  •  ${dayTitle(_ymd(day))}'
                              '${type == 'other_batch' && batch.isNotEmpty ? '  •  ${BatchSlots.shortOf(batch)}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: p.sub,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: canSend ? _send : null,
                          icon: sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                          label: Text(
                            sending
                                ? 'Sending…'
                                : (type == 'other_batch' && batch.isEmpty)
                                ? 'Choose a batch'
                                : (type == 'other' &&
                                      msgCtrl.text.trim().isEmpty)
                                ? 'Write your message'
                                : trainers.isEmpty
                                ? 'Send to manager'
                                : 'Send to trainer',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.teal,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: AppColors.teal.withValues(
                              alpha: 0.35,
                            ),
                            disabledForegroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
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
}

class _Section extends StatelessWidget {
  final int n;
  final String title;
  final Widget child;
  final Widget? trailing;
  const _Section({
    required this.n,
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.navy,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$n',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    color: p.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _OptionTile({
    required this.selected,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: selected ? AppColors.teal.withValues(alpha: 0.08) : p.soft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.teal : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        color: p.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(color: p.sub, fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.teal : p.sub.withValues(alpha: 0.5),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final String? sub;
  final IconData? icon;
  final bool sel;
  final bool disabled;
  final VoidCallback onTap;
  const _Chip({
    required this.label,
    this.sub,
    this.icon,
    required this.sel,
    this.disabled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    return Opacity(
      opacity: disabled ? 0.45 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: disabled ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minWidth: 96),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: sel ? AppColors.teal : p.soft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: sel ? AppColors.teal : p.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: sel ? Colors.white : AppColors.navy,
                ),
                const SizedBox(width: 6),
              ],
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      color: sel ? Colors.white : p.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (sub != null)
                    Text(
                      sub!,
                      style: GoogleFonts.poppins(
                        color: sel
                            ? Colors.white.withValues(alpha: 0.85)
                            : p.sub,
                        fontSize: 9.5,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================================
// 💬 ONE REQUEST — chat with trainer / manager
// ======================================================================
class RequestChatScreen extends StatefulWidget {
  final String id;
  const RequestChatScreen({super.key, required this.id});

  @override
  State<RequestChatScreen> createState() => _RequestChatScreenState();
}

class _RequestChatScreenState extends State<RequestChatScreen> {
  Map<String, dynamic>? r;
  bool loading = true;
  bool sending = false;
  final ctrl = TextEditingController();
  Worker? _w;

  @override
  void initState() {
    super.initState();
    _load();
    _w = ever(
      ClassRequests.tick,
      (_) => _load(),
    ); // trainer / manager answered → reload
  }

  @override
  void dispose() {
    _w?.dispose();
    ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final d = await ClassRequests.get(widget.id);
    if (!mounted) return;
    setState(() {
      r = d ?? r;
      loading = false;
    });
    ClassRequests.markSeen(widget.id);
  }

  Future<void> _send() async {
    final t = ctrl.text.trim();
    if (t.isEmpty) return;
    setState(() => sending = true);
    final err = await ClassRequests.reply(widget.id, t);
    if (!mounted) return;
    setState(() => sending = false);
    if (err == null) {
      ctrl.clear();
      _load();
    } else {
      Get.snackbar(
        'Not sent',
        err,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(12),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    final solved = r?['status'] == 'solved';
    final ty = requestType('${r?['type'] ?? 'other'}');
    final msgs = ((r?['messages'] as List?) ?? const [])
        .map((m) => Map<String, dynamic>.from(m as Map))
        .toList();

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: AppColors.deepNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ty.label,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${r?['classLabel'] ?? ''}',
              style: GoogleFonts.poppins(fontSize: 10.5, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: loading && r == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.navy),
            )
          : Column(
              children: [
                _RequestSummary(r: r ?? const {}),
                Expanded(
                  child: ChatMessages(msgs: msgs, meRole: 'student'),
                ),
                if (!solved)
                  ChatComposer(
                    ctrl: ctrl,
                    sending: sending,
                    hint: 'Write a reply…',
                    onSend: _send,
                  )
                else
                  Container(
                    width: double.infinity,
                    color: p.card,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          '✅ This request is closed. Need more help? Send a new request.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: p.sub,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// top card: day • batch • progress (Sent → Trainer → Manager → Done)
class _RequestSummary extends StatelessWidget {
  final Map<String, dynamic> r;
  const _RequestSummary({required this.r});

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    final status = '${r['status'] ?? 'open'}';
    final escalated =
        status == 'escalated' || '${r['escalatedByName'] ?? ''}'.isNotEmpty;
    final trainers = ((r['trainerNames'] as List?) ?? const []).join(', ');

    // steps: label, done, current
    final steps = <List<dynamic>>[
      ['Sent', true, false],
      [
        status == 'accepted' ? 'Accepted' : 'Trainer',
        status != 'open',
        status == 'open',
      ],
      if (escalated) ['Manager', status == 'solved', status == 'escalated'],
      ['Done', status == 'accepted' || status == 'solved', false],
    ];

    String note() {
      switch (status) {
        case 'accepted':
          return '${r['acceptedByName'] ?? 'Your trainer'} accepted your request.';
        case 'escalated':
          return 'Sent to the manager — they will help you soon.';
        case 'solved':
          return 'Solved by ${r['solvedByName'] ?? 'the manager'}.';
        default:
          return 'Waiting for ${trainers.isEmpty ? 'your trainer' : trainers}.';
      }
    }

    final day = requestDay(r);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_rounded, size: 15, color: AppColors.navy),
              const SizedBox(width: 6),
              Text(
                day.isEmpty
                    ? ''
                    : 'For ${dayTitle(day)}${['Today', 'Tomorrow'].contains(dayTitle(day)) ? ' • ${DateFormat('EEE, d MMM').format(DateTime.parse(day))}' : ''}',
                style: GoogleFonts.poppins(
                  color: p.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              statusChip(requestStatus(status)),
            ],
          ),
          const SizedBox(height: 8),
          _batchLine(r, p),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                _Step(
                  label: steps[i][0] as String,
                  done: steps[i][1] as bool,
                  current: steps[i][2] as bool,
                ),
                if (i < steps.length - 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      margin: const EdgeInsets.only(bottom: 16),
                      color:
                          (steps[i + 1][1] as bool || steps[i + 1][2] as bool)
                          ? AppColors.teal
                          : p.line,
                    ),
                  ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            note(),
            style: GoogleFonts.poppins(color: p.sub, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String label;
  final bool done;
  final bool current;
  const _Step({required this.label, required this.done, required this.current});

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    final c = done
        ? AppColors.teal
        : (current ? const Color(0xFFD97706) : p.line);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: done
                ? AppColors.teal
                : (current ? c.withValues(alpha: 0.15) : p.soft),
            shape: BoxShape.circle,
            border: Border.all(color: c, width: 1.5),
          ),
          child: done
              ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
              : current
              ? Icon(Icons.more_horiz_rounded, size: 13, color: c)
              : null,
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: GoogleFonts.poppins(
            color: done || current ? p.text : p.sub,
            fontSize: 9.5,
            fontWeight: done || current ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

// ======================================================================
// 💬 chat parts (bubbles with day dividers + composer)
// ======================================================================
class ChatMessages extends StatelessWidget {
  final List<Map<String, dynamic>> msgs;
  final String meRole; // 'student'
  const ChatMessages({super.key, required this.msgs, required this.meRole});

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    // build rows oldest → newest with day dividers, then show reversed (newest at bottom, auto-scrolled)
    final rows = <Widget>[];
    String lastDay = '';
    for (final m in msgs) {
      final t = DateTime.tryParse('${m['at']}')?.toLocal();
      final d = t == null ? '' : _ymd(t);
      if (d.isNotEmpty && d != lastDay) {
        lastDay = d;
        rows.add(
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: p.line.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                dayTitle(d),
                style: GoogleFonts.poppins(
                  color: p.sub,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        );
      }
      rows.add(_bubble(context, m, p));
    }

    return ListView(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      children: rows.reversed.toList(),
    );
  }

  Widget _bubble(BuildContext context, Map<String, dynamic> m, _P p) {
    final role = '${m['role']}';
    if (role == 'system') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Text(
            '${m['text']}',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: p.sub,
              fontSize: 10.5,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }
    final mine = role == meRole;
    final who = mine
        ? 'You'
        : '${m['byName'] ?? ''} • ${role == 'teacher'
              ? 'Trainer'
              : role == 'student'
              ? 'Student'
              : 'Manager'}';
    final roleColor = role == 'manager' || role == 'admin'
        ? const Color(0xFF7C3AED)
        : AppColors.navy;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: mine ? AppColors.navy : p.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
          border: mine ? null : Border.all(color: p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  who,
                  style: GoogleFonts.poppins(
                    color: roleColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            SelectableText(
              '${m['text']}',
              style: GoogleFonts.poppins(
                color: mine ? Colors.white : p.text,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 2),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                _timeOnly('${m['at']}'),
                style: GoogleFonts.poppins(
                  color: mine ? Colors.white70 : p.sub,
                  fontSize: 9,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatComposer extends StatelessWidget {
  final TextEditingController ctrl;
  final bool sending;
  final String hint;
  final VoidCallback onSend;
  const ChatComposer({
    super.key,
    required this.ctrl,
    required this.sending,
    required this.hint,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final p = _P(context);
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: ctrl,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  style: GoogleFonts.poppins(color: p.text, fontSize: 13.5),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: hint,
                    hintStyle: GoogleFonts.poppins(color: p.sub, fontSize: 13),
                    filled: true,
                    fillColor: p.soft,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 46,
                height: 46,
                child: IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: AppColors.teal),
                  onPressed: sending ? null : onSend,
                  icon: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 20,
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
