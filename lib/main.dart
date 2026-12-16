// Auto-incremented to version 1.0.4+5 for build release on 2026-07-20 (Rule_017)
// Auto-incremented to version 1.0.3+4 for build release on 2026-07-20 (Rule_017)
// Auto-incremented to version 1.0.2+3 for build release on 2026-07-20 (Rule_017)
// Auto-incremented to version 1.0.1+2 for build release on 2026-07-20 (Rule_017)
// Auto-incremented to version 1.0.1+10 for build release on 2026-06-16 (Rule_017)
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:witness/app.dart';

/// Main entry point for the Witness security auditing application.
///
/// It initializes Flutter widget bindings and starts the application wrapped inside
/// a Riverpod [ProviderScope] for state management.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: WitnessApp()));
}
