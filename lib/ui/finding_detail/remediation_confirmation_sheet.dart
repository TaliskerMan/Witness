import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:witness/core/models/finding.dart';
import 'package:witness/helpers/process_runner.dart';
import 'package:witness/helpers/trusted_fix_commands.dart';

/// A stateful bottom sheet widget that prompts the user to acknowledge risks before applying a fix.
class RemediationConfirmationSheet extends StatefulWidget {
  const RemediationConfirmationSheet({required this.finding, super.key});
  final Finding finding;

  @override
  State<RemediationConfirmationSheet> createState() =>
      _RemediationConfirmationSheetState();
}

class _RemediationConfirmationSheetState
    extends State<RemediationConfirmationSheet> {
  bool _understandRisk = false;
  bool _isFixing = false;

  Future<void> _applyFix() async {
    setState(() {
      _isFixing = true;
    });

    if (widget.finding.fixCommand != null) {
      // The stored fixCommand comes from the user-owned database, so it is not
      // trusted. Re-check it against the built-in list at the moment of
      // execution and refuse anything else (a poisoned row would otherwise run
      // as root through pkexec).
      if (!TrustedFixCommands.contains(widget.finding.fixCommand)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Refused: this fix command is not one of Witness\'s built-in '
              'commands. The stored finding may have been modified. Run a new scan.',
            ),
          ),
        );
        setState(() {
          _isFixing = false;
        });
        return;
      }

      // H-01 / H-02: fixCommand values are compile-time constants defined in each
      // scan module. We execute them via sh -c because they contain shell syntax
      // like && and redirections. This is safe because the command was just
      // verified to be one of those constants.
      const executable = '/bin/sh';
      final arguments = ['-c', widget.finding.fixCommand!];

      final result = await ProcessRunner.runPrivileged(executable, arguments);

      if (!mounted) return;

      if (result.isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Remediation applied successfully. Please re-scan.'),
          ),
        );
        context.pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to apply fix: ${result.stderr}'),
          ),
        );
        setState(() {
          _isFixing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Confirm Remediation',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(color: Colors.redAccent),
          ),
          const SizedBox(height: 16),
          const Text(
            'You are about to execute the following command with elevated privileges (if required):',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              widget.finding.fixCommand ?? 'No command available',
              style: const TextStyle(
                fontFamily: 'monospace',
                color: Colors.greenAccent,
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (widget.finding.fixNotes != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                border: Border.all(color: Colors.orange),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: Colors.orange),
                  const SizedBox(width: 8),
                  Expanded(child: Text(widget.finding.fixNotes!)),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          CheckboxListTile(
            title: const Text(
              'I understand the risks of modifying system configuration and have tested my alternative access.',
            ),
            value: _understandRisk,
            activeColor: Colors.redAccent,
            onChanged: (val) {
              setState(() {
                _understandRisk = val ?? false;
              });
            },
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => context.pop(false),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                ),
                onPressed: (_understandRisk && !_isFixing) ? _applyFix : null,
                child: _isFixing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Apply Fix'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
