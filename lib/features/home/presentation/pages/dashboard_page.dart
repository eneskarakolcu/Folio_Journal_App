import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_translations.dart';
import '../../../../core/providers/locale_provider.dart';
import '../../../journal/presentation/pages/home_tab.dart';
import '../../../journal/presentation/pages/calendar_tab.dart';
import '../../../tasks/presentation/pages/tasks_tab.dart';
import '../../../journal/presentation/pages/analytics_tab.dart';
import '../../../ai_assistant/presentation/pages/assistant_tab.dart';
import '../../../profile/presentation/pages/settings_tab.dart';
import 'package:google_fonts/google_fonts.dart';

final dashboardIndexProvider = StateProvider<int>((ref) => 0);

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(dashboardIndexProvider);
    final currentLocale = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF6F4627), // Temanın premium koyu kahverengisi
        elevation: 0,
        toolbarHeight: 56,
        centerTitle: true,
        title: Text(
          'Folio',
          style: GoogleFonts.playfairDisplay(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
            color: const Color(0xFFFCF9F4), // Temanın kirli beyaz/krem arka plan rengi yazıda kullanıldı
          ),
        ),
      ),
      body: IndexedStack(
        index: currentIndex,
        children: const [
          HomeTab(),
          CalendarTab(),
          TasksTab(),
          AnalyticsTab(),
          AssistantTab(),
          SettingsTab(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: const Color(0xFF6F4627).withValues(alpha: 0.1),
              width: 1,
            ),
          ),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF6F4627),
                );
              }
              return TextStyle(
                fontSize: 12,
                color: const Color(0xFF2C2520).withValues(alpha: 0.6),
              );
            }),
          ),
          child: NavigationBar(
            selectedIndex: currentIndex,
            onDestinationSelected: (index) {
              ref.read(dashboardIndexProvider.notifier).state = index;
            },
            backgroundColor: Colors.white,
            elevation: 0,
            indicatorColor: const Color(0xFF6F4627).withValues(alpha: 0.1),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home_rounded, color: Color(0xFF6F4627)),
                label: translate(currentLocale, 'tab_home'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.calendar_month_outlined),
                selectedIcon: const Icon(Icons.calendar_month_rounded, color: Color(0xFF6F4627)),
                label: translate(currentLocale, 'tab_calendar'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.check_box_outlined),
                selectedIcon: const Icon(Icons.check_box_rounded, color: Color(0xFF6F4627)),
                label: translate(currentLocale, 'tab_tasks'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.bar_chart_outlined),
                selectedIcon: const Icon(Icons.bar_chart_rounded, color: Color(0xFF6F4627)),
                label: translate(currentLocale, 'tab_analytics'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.auto_awesome_outlined),
                selectedIcon: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF6F4627)),
                label: translate(currentLocale, 'tab_assistant'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.settings_outlined),
                selectedIcon: const Icon(Icons.settings_rounded, color: Color(0xFF6F4627)),
                label: translate(currentLocale, 'tab_settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
