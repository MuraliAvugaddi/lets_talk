import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lets_talk/Screens/widgets/mycoureses.dart';
import 'package:lets_talk/Controllers/authContoller.dart';
import 'package:lets_talk/Screens/Test_screens/Test_Main_screen.dart';
import 'package:lets_talk/Screens/account_screen.dart';
import 'package:lets_talk/Screens/Hindi_allscreens/Hini_Home_screen.dart';
import 'package:lets_talk/Screens/home_screen.dart';
import 'package:lets_talk/services/status_bar.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex; // 🚀 Added parameter
  const MainNavigationScreen({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

// Tabs (always the same numbers, also for initialIndex):
//   0 = English, 1 = Hindi, 2 = Test, 3 = Account
// 🌐 Only the student's course is shown:
//   • has English / Hindi stages (current or finished) → those tabs
//   • no stages yet (new student) → the language chosen at sign-up
//   • the admin opens the other course too → both tabs appear by themselves
class _MainNavigationScreenState extends State<MainNavigationScreen>
    with WidgetsBindingObserver {
  late int _selectedTab;
  final List<Timer> _barTimers = [];

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialIndex; // 🚀 Initialize with passed tab
    WidgetsBinding.instance.addObserver(this);
    // 🎨 keep the status bar navy while the home opens
    //    (notification / alarm permission popups and the first network load
    //     can make Android reset it to white after ~1 s)
    WidgetsBinding.instance.addPostFrameCallback((_) => _fixStatusBar());
    for (final ms in const [600, 1500, 3000]) {
      _barTimers.add(Timer(Duration(milliseconds: ms), _fixStatusBar));
    }
  }

  @override
  void dispose() {
    for (final t in _barTimers) {
      t.cancel();
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _fixStatusBar();
      _barTimers.add(Timer(const Duration(milliseconds: 400), _fixStatusBar));
    }
  }

  /// only when the home is on screen (not over a PDF / class / other page)
  void _fixStatusBar() {
    if (!mounted) return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    StatusBar.force();
  }

  // 0 English, 1 Hindi, 2 Test, 3 Account — simple words + clear icons
  static const List<IconData> _icons = [
    Icons.menu_book_rounded,
    Icons.translate_rounded,
    Icons.assignment_turned_in_rounded,
    Icons.person_rounded,
  ];
  static const List<String> _labels = [
    'English',
    'Hindi',
    'Tests',
    'My Profile',
  ];

  static final List<Widget> _screens = <Widget>[
    const LearnScreen(),
    const HindiMainScreen(),
    const TestScreen(),
    const AccountScreen(),
  ];

  /// Which tabs this student sees (0 English, 1 Hindi, 2 Test, 3 Account)
  static List<int> visibleTabs(Map u) {
    final courses = myCourses(u);
    return [
      if (courses.contains('English')) 0,
      if (courses.contains('Hindi')) 1,
      2,
      3,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final auth = Get.find<AuthController>();
      final tabs = visibleTabs(Map<String, dynamic>.from(auth.userData));
      if (!tabs.contains(_selectedTab)) _selectedTab = tabs.first;
      return _buildShell(context, tabs, tabs.indexOf(_selectedTab));
    });
  }

  Widget _buildShell(BuildContext context, List<int> tabs, int selectedIndex) {
    final theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    const Color lightNavBackground = Color(0xFFF7FBFD);
    const Color lightSelectedBackground = Color(0xFF155A88);
    const Color lightSelectedText = Colors.white;
    const Color lightInactive = Color(0xFF678196);
    const Color lightBorder = Color(0xFFD5E5EE);

    const Color darkNavBackground = Color(0xFF102B3A);
    const Color darkSelectedBackground = Color(0xFF267B9A);
    const Color darkSelectedText = Color(0xFF7DE3D8);
    const Color darkInactive = Color(0xFFA7BBC7);
    const Color darkBorder = Color(0xFF285267);

    final Color navBackground = isDark ? darkNavBackground : lightNavBackground;
    final Color selectedBackground = isDark
        ? darkSelectedBackground
        : lightSelectedBackground;
    final Color selectedText = isDark ? darkSelectedText : lightSelectedText;
    final Color inactiveColor = isDark ? darkInactive : lightInactive;
    final Color borderColor = isDark ? darkBorder : lightBorder;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: IndexedStack(
        index: selectedIndex,
        children: [for (final t in tabs) _screens[t]],
      ),
      // 🧭 BIG, CLEAR BOTTOM BAR (easy for older students):
      //    every tab always shows its icon AND its name; the open tab gets a
      //    coloured pill + bold name; whole area is tappable (min 64 px tall)
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: navBackground,
          border: Border(top: BorderSide(color: borderColor)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.28 : 0.06),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 70,
            child: Row(
              children: [
                for (int i = 0; i < tabs.length; i++)
                  Expanded(
                    child: _NavItem(
                      icon: _icons[tabs[i]],
                      label: _labels[tabs[i]],
                      selected: i == selectedIndex,
                      selectedBackground: selectedBackground,
                      activeColor: isDark ? selectedText : selectedBackground,
                      inactiveColor: inactiveColor,
                      onTap: () {
                        if (selectedIndex == i) return;
                        HapticFeedback.selectionClick();
                        setState(() => _selectedTab = tabs[i]);
                      },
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

/// one tab: icon in a pill (coloured when open) + its name underneath — always visible
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color selectedBackground;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.selectedBackground,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        splashColor: selectedBackground.withOpacity(0.10),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: selected ? 58 : 44,
              height: 32,
              decoration: BoxDecoration(
                color: selected ? selectedBackground : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                size: 24,
                color: selected ? Colors.white : inactiveColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
