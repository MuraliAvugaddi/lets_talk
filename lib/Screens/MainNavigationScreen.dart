import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:lets_talk/Screens/widgets/mycoureses.dart';
import 'package:line_icons/line_icons.dart';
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
class _MainNavigationScreenState extends State<MainNavigationScreen> with WidgetsBindingObserver {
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
      bottomNavigationBar: Container(
        color: navBackground,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: SafeArea(
          top: false,
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            decoration: BoxDecoration(
              color: navBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.28 : 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: GNav(
              key: ValueKey(tabs.join(',')), // tabs changed → fresh bar
              selectedIndex: selectedIndex,
              onTabChange: (index) {
                if (selectedIndex == index) return;
                setState(() {
                  _selectedTab = tabs[index];
                });
              },
              backgroundColor: Colors.transparent,
              // 3 tabs (only one course) → spread evenly with bigger buttons
              // 4 tabs (English + Hindi) → same as before
              mainAxisAlignment: tabs.length <= 3
                  ? MainAxisAlignment.spaceEvenly
                  : MainAxisAlignment.spaceBetween,
              gap: tabs.length <= 3 ? 7 : 5,
              iconSize: tabs.length <= 3 ? 23 : 22,
              tabBorderRadius: 15,
              padding: EdgeInsets.symmetric(
                horizontal: tabs.length <= 3 ? 18 : 11,
                vertical: 9,
              ),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              color: inactiveColor,
              activeColor: selectedText,
              tabBackgroundColor: selectedBackground,
              tabs: [
                if (tabs.contains(0))
                  GButton(
                    icon: LineIcons.book,
                    text: 'English',
                    textStyle: GoogleFonts.poppins(
                      color: selectedText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (tabs.contains(1))
                  GButton(
                    icon: LineIcons.language,
                    text: 'Hindi',
                    textStyle: GoogleFonts.poppins(
                      color: selectedText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                GButton(
                  icon: LineIcons.fileContract,
                  text: 'Test',
                  textStyle: GoogleFonts.poppins(
                    color: selectedText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                GButton(
                  icon: LineIcons.user,
                  text: 'Account',
                  textStyle: GoogleFonts.poppins(
                    color: selectedText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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