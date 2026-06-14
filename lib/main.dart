import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

/// Main entry point for the Witness security auditing application.
///
/// It initializes Flutter widget bindings and starts the application wrapped inside
/// a Riverpod [ProviderScope] for state management.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: WitnessApp()));
}
