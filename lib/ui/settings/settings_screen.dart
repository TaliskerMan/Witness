import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:witness/core/services/providers.dart';
import 'package:witness/core/services/scheduler_service.dart';

// ── Provider ──────────────────────────────────────────────────────────────────

final FutureProvider<SchedulerSettings> _settingsProvider =
    FutureProvider.autoDispose<SchedulerSettings>((ref) async {
  return ref.watch(schedulerServiceProvider).getSettings();
});

// ── Screen ────────────────────────────────────────────────────────────────────

/// Consumer widget rendering the Settings screen of the application.
///
/// Allows user configurations of auto-scan triggers and scan recurrence intervals.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  SchedulerSettings? _settings;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await ref.read(schedulerServiceProvider).getSettings();
    if (mounted) setState(() => _settings = s);
  }

  Future<void> _save(SchedulerSettings updated) async {
    setState(() {
      _settings = updated;
      _saving = true;
    });
    await ref.read(schedulerServiceProvider).saveSettings(updated);
    ref.invalidate(_settingsProvider);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = _settings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                // ── Scheduled Scans ─────────────────────────────────────
                const _SectionHeader('Scheduled Scans'),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Auto-scan on launch'),
                        subtitle: const Text(
                          'Run a scan automatically when Witness opens, if one is due.',
                        ),
                        value: s.enabled,
                        onChanged: (value) => _save(s.copyWith(enabled: value)),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Scan interval',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 12),
                            _IntervalSelector(
                              currentHours: s.intervalHours,
                              enabled: s.enabled,
                              onChanged: (h) =>
                                  _save(s.copyWith(intervalHours: h)),
                            ),
                          ],
                        ),
                      ),
                      if (s.lastScanAt != null) ...[
                        const Divider(height: 1),
                        ListTile(
                          dense: true,
                          leading: const Icon(Icons.access_time, size: 18),
                          title: const Text('Last scheduled scan'),
                          trailing: Text(
                            DateFormat('dd MMM HH:mm').format(s.lastScanAt!),
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.5),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // ── About ────────────────────────────────────────────────
                const _SectionHeader('About'),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.security),
                        title: const Text('Witness'),
                        subtitle:
                            const Text('Linux Security Review Application'),
                        trailing: Text(
                          'v1.0.0',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.5),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      const ListTile(
                        dense: true,
                        leading: Icon(Icons.shield_outlined, size: 18),
                        title: Text('First, Do No Harm'),
                        subtitle: Text(
                          'Witness never auto-applies changes without your review.',
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.info_outline, size: 18),
                        title: const Text('About Witness'),
                        subtitle: const Text('Chuck Talk · Nordheim Online'),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                        onTap: () => context.push('/about'),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.gavel_outlined, size: 18),
                        title: const Text('License'),
                        subtitle: const Text('GNU Affero GPL v3.0'),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                        onTap: () => context.push('/legal'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

/// Internal widget rendering a themed section divider title in settings page list views.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
      );
}

/// A widget rendering selection chips to configure the background scheduler time interval.
class _IntervalSelector extends StatelessWidget {
  const _IntervalSelector({
    required this.currentHours,
    required this.enabled,
    required this.onChanged,
  });
  final int currentHours;
  final bool enabled;
  final void Function(int) onChanged;

  static const List<({int hours, String label})> _options = [
    (hours: 12, label: 'Every 12 hours'),
    (hours: 24, label: 'Daily'),
    (hours: 48, label: 'Every 2 days'),
    (hours: 168, label: 'Weekly'),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _options.map((opt) {
        final selected = currentHours == opt.hours;
        return ChoiceChip(
          label: Text(opt.label),
          selected: selected,
          onSelected: enabled ? (_) => onChanged(opt.hours) : null,
        );
      }).toList(),
    );
  }
}
