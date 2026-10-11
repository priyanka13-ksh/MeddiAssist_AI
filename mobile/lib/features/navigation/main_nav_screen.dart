import 'package:flutter/material.dart';
import '../../core/l10n/app_translations.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/guided_tour_dialog.dart';
import '../../core/widgets/language_selector.dart';
import '../../core/widgets/responsive_layout.dart';
import '../about/about_screen.dart';
import '../home/home_screen.dart';
import '../symptoms/symptom_flow_screen.dart';
import '../chat/chat_screen.dart';
import '../appointments/appointments_screen.dart';
import '../profile/profile_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';

/// Hosts the 6 main navigation destinations:
/// Home, Analysis (symptoms entry), Chat, Appointments, Profile, About.
/// Automatically switches to a side NavigationRail on laptop/desktop displays.
class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  static const String _activeTabKey = 'active_nav_tab_index';

  int _index = 0;
  bool _tourShown = false;

  final _screens = const [
    HomeScreen(),
    SymptomFlowScreen(embedded: true),
    ChatScreen(),
    AppointmentsScreen(),
    ProfileScreen(),
    AboutScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedTabIndex();

    // Show first-time guided tour after first frame render
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_tourShown && mounted) {
        _tourShown = true;
        GuidedTourDialog.show(context);
      }
    });
  }

  Future<void> _loadSavedTabIndex() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedIndex = prefs.getInt(_activeTabKey);
      if (savedIndex != null && savedIndex >= 0 && savedIndex < _screens.length) {
        setState(() => _index = savedIndex);
      }
    } catch (_) {}
  }

  void _onTabChanged(int index) {
    setState(() => _index = index);
    SharedPreferences.getInstance().then((prefs) {
      prefs.setInt(_activeTabKey, index);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final isWide = ResponsiveBreakpoints.isWide(context);

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _onTabChanged,
              labelType: NavigationRailLabelType.all,
              leading: Tooltip(
                message: 'MedVision AI — Click to view Quick Tour',
                child: InkWell(
                  onTap: () => GuidedTourDialog.show(context),
                  borderRadius: BorderRadius.circular(30),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16.0),
                    child: AppLogo(size: 44.0, animate: false),
                  ),
                ),
              ),
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const LanguageSelectorWidget(compact: true),
                        const SizedBox(height: 12),
                        Tooltip(
                          message: 'Guided Tour — How to use MedVision AI',
                          child: IconButton(
                            icon: const Icon(Icons.help_outline_rounded, color: Colors.teal),
                            onPressed: () => GuidedTourDialog.show(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: const Tooltip(message: 'Home Dashboard — Overview & Quick Actions', child: Icon(Icons.home_outlined)),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: Text(context.tr('nav_home')),
                ),
                NavigationRailDestination(
                  icon: const Tooltip(message: 'Symptom Assessment — Evaluate Health Symptoms', child: Icon(Icons.monitor_heart_outlined)),
                  selectedIcon: const Icon(Icons.monitor_heart_rounded),
                  label: Text(context.tr('nav_analysis')),
                ),
                NavigationRailDestination(
                  icon: const Tooltip(message: '24/7 AI Chatbot — Ask Health Questions', child: Icon(Icons.chat_bubble_outline_rounded)),
                  selectedIcon: const Icon(Icons.chat_bubble_rounded),
                  label: Text(context.tr('nav_chat')),
                ),
                NavigationRailDestination(
                  icon: const Tooltip(message: 'Appointments — Manage & Schedule Doctors', child: Icon(Icons.calendar_month_outlined)),
                  selectedIcon: const Icon(Icons.calendar_month_rounded),
                  label: Text(context.tr('nav_appointments')),
                ),
                NavigationRailDestination(
                  icon: const Tooltip(message: 'User Profile & Family Profiles', child: Icon(Icons.person_outline_rounded)),
                  selectedIcon: const Icon(Icons.person_rounded),
                  label: Text(context.tr('nav_profile')),
                ),
                NavigationRailDestination(
                  icon: const Tooltip(message: 'About Application — Features & Technology Info', child: Icon(Icons.info_outline_rounded)),
                  selectedIcon: const Icon(Icons.info_rounded),
                  label: Text(context.tr('nav_about')),
                ),
              ],
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: IndexedStack(index: _index, children: _screens),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: _onTabChanged,
        type: BottomNavigationBarType.fixed,
        items: [
          BottomNavigationBarItem(icon: const Tooltip(message: 'Home Dashboard', child: Icon(Icons.home_outlined)), activeIcon: const Icon(Icons.home_rounded), label: context.tr('nav_home')),
          BottomNavigationBarItem(icon: const Tooltip(message: 'Symptom Check', child: Icon(Icons.monitor_heart_outlined)), activeIcon: const Icon(Icons.monitor_heart_rounded), label: context.tr('nav_analysis')),
          BottomNavigationBarItem(icon: const Tooltip(message: 'AI Assistant', child: Icon(Icons.chat_bubble_outline_rounded)), activeIcon: const Icon(Icons.chat_bubble_rounded), label: context.tr('nav_chat')),
          BottomNavigationBarItem(icon: const Tooltip(message: 'Appointments', child: Icon(Icons.calendar_month_outlined)), activeIcon: const Icon(Icons.calendar_month_rounded), label: context.tr('nav_appointments')),
          BottomNavigationBarItem(icon: const Tooltip(message: 'Profile', child: Icon(Icons.person_outline_rounded)), activeIcon: const Icon(Icons.person_rounded), label: context.tr('nav_profile')),
          BottomNavigationBarItem(icon: const Tooltip(message: 'About MedVision AI', child: Icon(Icons.info_outline_rounded)), activeIcon: const Icon(Icons.info_rounded), label: context.tr('nav_about')),
        ],
      ),
    );
  }
}
