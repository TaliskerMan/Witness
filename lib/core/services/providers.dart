import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:witness/core/db/database.dart';
import 'package:witness/core/services/scan_repository.dart';
import 'package:witness/core/services/scheduler_service.dart';

/// Single [AppDatabase] instance shared across the whole app.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Convenience provider for [ScanRepository], which wraps [AppDatabase].
final scanRepositoryProvider = Provider<ScanRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return ScanRepository(db);
});

/// Convenience provider for [SchedulerService].
final schedulerServiceProvider = Provider<SchedulerService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final repo = ref.watch(scanRepositoryProvider);
  return SchedulerService(db, repo);
});
