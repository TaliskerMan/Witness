import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:witness/core/models/finding.dart';
import 'package:witness/ui/about/about_screen.dart';
import 'package:witness/ui/about/legal_screen.dart';
import 'package:witness/ui/dashboard/dashboard_screen.dart';
import 'package:witness/ui/finding_detail/finding_detail_screen.dart';
import 'package:witness/ui/history/scan_history_screen.dart';
import 'package:witness/ui/settings/settings_screen.dart';

/// Root widget of the Witness security auditing application.
///
/// It configures the global router using GoRouter, defines the application routes,
/// and applies custom light and dark Material 3 themes.
class WitnessApp extends ConsumerWidget {
  const WitnessApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/finding',
          builder: (context, state) {
            final finding = state.extra! as Finding;
            return FindingDetailScreen.forFinding(finding);
          },
        ),
        GoRoute(
          path: '/history',
          builder: (context, state) => const ScanHistoryScreen(),
        ),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsScreen(),
        ),
        GoRoute(
          path: '/about',
          builder: (context, state) => const AboutScreen(),
        ),
        GoRoute(
          path: '/legal',
          builder: (context, state) => const LegalScreen(),
        ),
      ],
    );

    return MaterialApp.router(
      title: 'Witness',
      darkTheme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C4DFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF1E1E2C),
          surfaceContainerHighest: const Color(0xFF2D2D44),
          primary: const Color(0xFF7C4DFF),
          secondary: const Color(0xFF03DAC6),
        ),
        scaffoldBackgroundColor: const Color(0xFF12121A),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF12121A),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: Colors.white,
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF1E1E2C),
          elevation: 6,
          shadowColor: Colors.black.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF2D2D44)),
          ),
        ),
        dividerTheme:
            const DividerThemeData(color: Color(0xFF2D2D44), thickness: 1),
      ),
      theme: ThemeData.light(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6200EA),
          surface: const Color(0xFFFFFFFF),
          surfaceContainerHighest: const Color(0xFFF0F2F5),
          primary: const Color(0xFF6200EA),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF8F9FA),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          foregroundColor: Colors.black87,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: Colors.black87,
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 3,
          shadowColor: Colors.black.withValues(alpha: 0.05),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE9ECEF)),
          ),
        ),
        dividerTheme:
            const DividerThemeData(color: Color(0xFFE9ECEF), thickness: 1),
      ),
      routerConfig: router,
    );
  }
}
