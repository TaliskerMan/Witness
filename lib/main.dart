import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'ui/app_state.dart';
import 'ui/screens/setup_screen.dart';
import 'ui/screens/unlock_screen.dart';
import 'ui/screens/dashboard_screen.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => AppState(),
      child: const HolfApp(),
    ),
  );
}

class HolfApp extends StatelessWidget {
  const HolfApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Holf Vault',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2C3E50), // Nordic Slate Blue
          brightness: Brightness.dark,
          surface: const Color(0xFF1E2124),
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E2124),
          elevation: 0,
        ),
      ),
      home: Consumer<AppState>(
        builder: (context, appState, child) {
          switch (appState.status) {
            case VaultStatus.loading:
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            case VaultStatus.uninitialized:
              return const SetupScreen();
            case VaultStatus.locked:
              return const UnlockScreen();
            case VaultStatus.unlocked:
              return const DashboardScreen();
          }
        },
      ),
    );
  }
}
