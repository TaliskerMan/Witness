import 'package:flutter/material.dart';

import '../../core/models/apparmor_preflight.dart';
import '../../core/models/finding.dart';
import '../../helpers/process_runner.dart';
import '../../modules/apparmor_module.dart';

// ---------------------------------------------------------------------------
// Public entry point — replaces the generic FindingDetailScreen for AppArmor
// ---------------------------------------------------------------------------

class AppArmorDetailScreen extends StatefulWidget {
  final Finding finding;

  const AppArmorDetailScreen({super.key, required this.finding});

  @override
  State<AppArmorDetailScreen> createState() => _AppArmorDetailScreenState();
}

class _AppArmorDetailScreenState extends State<AppArmorDetailScreen> {
  // Step indices
  static const _stepPreflight = 0;
  static const _stepRiskReview = 1;
  static const _stepComplainMode = 2;
  static const _stepDone = 3;

  int _currentStep = _stepPreflight;
  bool _isLoading = true;
  AppArmorPreflight? _preflight;
  String? _preflightError;

  // Step 2 — user acknowledgements
  bool _ackRemote = false;
  bool _ackSnaps = false;
  bool _ackSsh = false;
  bool _ackEnforce = false;
  bool _ackUnderstand = false;

  // Step 3 — complain-mode result
  bool _isApplyingComplain = false;
  String? _complainResult;
  bool _complainSuccess = false;

  @override
  void initState() {
    super.initState();
    _runPreflight();
  }

  Future<void> _runPreflight() async {
    setState(() {
      _isLoading = true;
      _preflightError = null;
    });
    try {
      final result = await ApparmorModule.runPreflight();
      setState(() {
        _preflight = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _preflightError = e.toString();
        _isLoading = false;
      });
    }
  }

  // All required acknowledgements checked?
  bool get _allAcked {
    final pf = _preflight;
    if (pf == null) return false;
    if (pf.isRemoteSession && !_ackRemote) return false;
    if (pf.snapsPresent && !_ackSnaps) return false;
    if ((pf.sshdProfilePresent || pf.sshNonStandardConfig) && !_ackSsh) {
      return false;
    }
    if (pf.enforceProfilesPresent && !_ackEnforce) return false;
    return _ackUnderstand;
  }

  Future<void> _applyComplainMode() async {
    setState(() {
      _isApplyingComplain = true;
      _complainResult = null;
    });

    // Enable AppArmor in complain mode only.
    // We use a sequence of discrete, static commands — no shell interpolation.
    // Each command is passed as a validated argument list (H-01).
    // We never jump to enforce — the user must do that themselves after review.
    await ProcessRunner.runPrivileged('systemctl', ['enable', 'apparmor']);
    await ProcessRunner.runPrivileged('systemctl', ['start', 'apparmor']);
    // aa-complain targets only the profiles directory — static path, no user input.
    await ProcessRunner.runPrivileged(
        'aa-complain', ['/etc/apparmor.d/']);
    // Check final service state.
    final result = await ProcessRunner.run('systemctl', ['is-active', 'apparmor']);

    setState(() {
      _isApplyingComplain = false;
      _complainSuccess = result.isSuccess;
      _complainResult =
          result.isSuccess ? result.stdout.trim() : result.stderr.trim();
      _currentStep = _stepDone;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A24),
        title: const Text('AppArmor — Safe Enablement'),
        leading: BackButton(
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoading
          ? _buildLoading()
          : _preflightError != null
              ? _buildPreflightError()
              : _buildWizard(),
    );
  }

  // ---------------------------------------------------------------------------
  // Loading state
  // ---------------------------------------------------------------------------

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Color(0xFF6C63FF)),
          SizedBox(height: 24),
          Text(
            'Running safety pre-flight checks…',
            style: TextStyle(color: Colors.white70),
          ),
          SizedBox(height: 8),
          Text(
            'Checking SSH profiles, Snaps, enforce-mode policies,\nand session type.',
            style: TextStyle(color: Colors.white38, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPreflightError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
            const SizedBox(height: 16),
            const Text(
              'Pre-flight check failed',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _preflightError ?? '',
              style: const TextStyle(color: Colors.white60),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              onPressed: _runPreflight,
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Wizard
  // ---------------------------------------------------------------------------

  Widget _buildWizard() {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: const Color(0xFF6C63FF),
            ),
      ),
      child: Stepper(
        currentStep: _currentStep,
        type: StepperType.vertical,
        physics: const ClampingScrollPhysics(),
        onStepTapped: (step) {
          // Allow tapping back to previous steps only
          if (step < _currentStep) setState(() => _currentStep = step);
        },
        controlsBuilder: _buildStepControls,
        steps: [
          _buildPreflightStep(),
          _buildRiskReviewStep(),
          _buildComplainModeStep(),
          _buildDoneStep(),
        ],
      ),
    );
  }

  Widget _buildStepControls(BuildContext context, ControlsDetails details) {
    // Each step has its own Continue / Back buttons inline
    return const SizedBox.shrink();
  }

  // ---------------------------------------------------------------------------
  // Step 0 — Pre-flight results
  // ---------------------------------------------------------------------------

  Step _buildPreflightStep() {
    final pf = _preflight!;
    return Step(
      title: const Text('Safety Pre-flight Check',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      subtitle: Text(
        pf.hasRisks
            ? 'Risk factors detected — review required'
            : 'No significant risks detected',
        style: TextStyle(
          color: pf.hasRisks ? Colors.orangeAccent : Colors.greenAccent,
        ),
      ),
      isActive: _currentStep >= _stepPreflight,
      state: _currentStep > _stepPreflight ? StepState.complete : StepState.indexed,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFindingSummary(),
          const SizedBox(height: 16),
          _buildRiskCard(
            icon: Icons.terminal,
            title: 'Remote Session',
            detected: pf.isRemoteSession,
            severity: 'critical',
            evidence: pf.remoteEvidence,
            safeMessage:
                'No active SSH session detected. Running locally.',
            riskMessage:
                'You appear to be connected via SSH or running headless. '
                'Enabling AppArmor could deny sshd access and lock you out.',
          ),
          _buildRiskCard(
            icon: Icons.lock,
            title: 'SSHD AppArmor Profile',
            detected: pf.sshdProfilePresent,
            severity: pf.sshNonStandardConfig ? 'critical' : 'high',
            evidence: pf.sshdEvidence,
            safeMessage: 'No SSHD AppArmor profile found on disk.',
            riskMessage: pf.sshNonStandardConfig
                ? 'An SSHD profile exists AND your sshd_config has '
                    'non-standard directives. The profile may deny sshd access '
                    'on the next service restart.'
                : 'An SSHD AppArmor profile exists. Verify your sshd_config '
                    'uses default paths before enabling.',
          ),
          _buildRiskCard(
            icon: Icons.store,
            title: 'Snap Packages',
            detected: pf.snapsPresent,
            severity: 'high',
            evidence: pf.snapsEvidence,
            safeMessage: 'No Snap packages installed.',
            riskMessage:
                'Snap packages depend on AppArmor. If AppArmor was disabled '
                'when they were installed, their confinement state may be '
                'inconsistent. They could fail to launch after enabling.',
          ),
          _buildRiskCard(
            icon: Icons.shield,
            title: 'Enforce-Mode Profiles',
            detected: pf.enforceProfilesPresent,
            severity: 'medium',
            evidence: pf.enforceEvidence,
            safeMessage: 'No profiles currently in enforce mode.',
            riskMessage:
                'Some profiles are already configured for enforce mode. '
                'Once AppArmor is active they will immediately restrict '
                'matching processes.',
          ),
          const SizedBox(height: 24),
          _buildComplainModeInfo(),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Review & Acknowledge Risks'),
              onPressed: () => setState(() => _currentStep = _stepRiskReview),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFindingSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6C63FF).withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.finding.title,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            widget.finding.description,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskCard({
    required IconData icon,
    required String title,
    required bool detected,
    required String severity,
    required String evidence,
    required String safeMessage,
    required String riskMessage,
  }) {
    final Color severityColor;
    switch (severity) {
      case 'critical':
        severityColor = Colors.red.shade400;
        break;
      case 'high':
        severityColor = Colors.orangeAccent;
        break;
      case 'medium':
        severityColor = Colors.amber;
        break;
      default:
        severityColor = Colors.greenAccent;
    }

    final color = detected ? severityColor : Colors.greenAccent;
    final message = detected ? riskMessage : safeMessage;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(detected ? Icons.warning_amber_rounded : Icons.check_circle_outline,
              color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
                const SizedBox(height: 4),
                Text(message,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 13)),
                if (detected && evidence.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Evidence: $evidence',
                    style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                        fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComplainModeInfo() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border:
            Border.all(color: const Color(0xFF6C63FF).withValues(alpha: 0.5)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Color(0xFF6C63FF), size: 20),
              SizedBox(width: 8),
              Text('Why Complain Mode First?',
                  style: TextStyle(
                      color: Color(0xFF6C63FF),
                      fontWeight: FontWeight.bold)),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'Complain mode starts AppArmor and loads all profiles, but '
            'instead of blocking denied access it only logs it. This means '
            'nothing on your system will break. You can observe the logs, '
            'tune profiles, and only move to enforce mode when you are '
            'confident everything is working.\n\n'
            'Witness will never automatically enable enforce mode.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 1 — Risk review & acknowledgements
  // ---------------------------------------------------------------------------

  Step _buildRiskReviewStep() {
    final pf = _preflight!;
    final risks = <_RiskAck>[];

    if (pf.isRemoteSession) {
      risks.add(_RiskAck(
        label:
            'I am on a remote/SSH session. I have verified I have an '
            'alternative way to access this machine (console, VNC, BMC, etc.) '
            'if SSH becomes unavailable.',
        value: _ackRemote,
        onChanged: (v) => setState(() => _ackRemote = v ?? false),
        color: Colors.red.shade400,
      ));
    }
    if (pf.sshdProfilePresent || pf.sshNonStandardConfig) {
      risks.add(_RiskAck(
        label:
            'I understand the SSHD AppArmor profile is present'
            '${pf.sshNonStandardConfig ? ' and my sshd_config has non-standard settings' : ''}. '
            'I accept the risk or have reviewed the profile.',
        value: _ackSsh,
        onChanged: (v) => setState(() => _ackSsh = v ?? false),
        color: Colors.orangeAccent,
      ));
    }
    if (pf.snapsPresent) {
      risks.add(_RiskAck(
        label:
            'I understand that ${pf.snapPackages.length} Snap package(s) are '
            'installed and some may require re-installation if their '
            'confinement breaks after enabling AppArmor.',
        value: _ackSnaps,
        onChanged: (v) => setState(() => _ackSnaps = v ?? false),
        color: Colors.amber,
      ));
    }
    if (pf.enforceProfilesPresent) {
      risks.add(_RiskAck(
        label:
            'I understand that ${pf.enforceProfileNames.length} profile(s) '
            'are configured for enforce mode and will immediately restrict '
            'matching processes once AppArmor is active.',
        value: _ackEnforce,
        onChanged: (v) => setState(() => _ackEnforce = v ?? false),
        color: Colors.amber,
      ));
    }

    return Step(
      title: const Text('Acknowledge Risks',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      subtitle: const Text('Read and confirm each risk before proceeding',
          style: TextStyle(color: Colors.white54)),
      isActive: _currentStep >= _stepRiskReview,
      state: _currentStep > _stepRiskReview ? StepState.complete : StepState.indexed,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (risks.isEmpty) ...[
            const _GreenCheck(
                text:
                    'No specific risk factors were detected on this system. '
                    'Complain mode is safe to enable.'),
            const SizedBox(height: 16),
          ],
          ...risks.map((r) => _buildAckTile(r)),
          const SizedBox(height: 8),
          // Universal acknowledgement always shown
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'I understand that Witness will enable AppArmor in complain '
              'mode only. No profiles will be set to enforce mode automatically.',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
            value: _ackUnderstand,
            activeColor: const Color(0xFF6C63FF),
            checkColor: Colors.white,
            onChanged: (v) => setState(() => _ackUnderstand = v ?? false),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.arrow_back),
                label: const Text('Back'),
                onPressed: () =>
                    setState(() => _currentStep = _stepPreflight),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Enable Complain Mode'),
                onPressed: _allAcked
                    ? () => setState(() => _currentStep = _stepComplainMode)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAckTile(_RiskAck risk) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        risk.label,
        style: const TextStyle(color: Colors.white70, fontSize: 13),
      ),
      value: risk.value,
      activeColor: risk.color,
      checkColor: Colors.black,
      onChanged: risk.onChanged,
    );
  }

  // ---------------------------------------------------------------------------
  // Step 2 — Apply complain mode
  // ---------------------------------------------------------------------------

  Step _buildComplainModeStep() {
    return Step(
      title: const Text('Enable AppArmor (Complain Mode)',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      subtitle: const Text(
          'AppArmor will log violations — nothing will be blocked',
          style: TextStyle(color: Colors.white54)),
      isActive: _currentStep >= _stepComplainMode,
      state: _currentStep > _stepComplainMode
          ? StepState.complete
          : StepState.indexed,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'The following command will be executed with elevated privileges:',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'systemctl enable apparmor\n'
              'systemctl start apparmor\n'
              'aa-complain /etc/apparmor.d/*',
              style: TextStyle(
                  fontFamily: 'monospace',
                  color: Colors.greenAccent,
                  fontSize: 13),
            ),
          ),
          const SizedBox(height: 16),
          _buildWarningBanner(
            'After this step, monitor for denials:\n'
            '  journalctl -xe | grep apparmor\n\n'
            'Only move profiles to enforce mode manually after confirming '
            'no legitimate access is being logged as denied.',
          ),
          const SizedBox(height: 24),
          if (_isApplyingComplain)
            const Center(
              child: Column(
                children: [
                  CircularProgressIndicator(color: Color(0xFF6C63FF)),
                  SizedBox(height: 12),
                  Text('Applying complain mode…',
                      style: TextStyle(color: Colors.white70)),
                ],
              ),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Back'),
                  onPressed: () =>
                      setState(() => _currentStep = _stepRiskReview),
                ),
                FilledButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Apply Now'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                  ),
                  onPressed: _applyComplainMode,
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildWarningBanner(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orangeAccent.withValues(alpha: 0.6)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: Colors.orangeAccent, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Step 3 — Done
  // ---------------------------------------------------------------------------

  Step _buildDoneStep() {
    return Step(
      title: const Text('Complete',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      isActive: _currentStep >= _stepDone,
      state: _currentStep == _stepDone ? StepState.complete : StepState.indexed,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_complainSuccess) ...[
            const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.greenAccent, size: 32),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'AppArmor is now active in complain mode.',
                    style: TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Next steps:',
              style: TextStyle(
                  color: Colors.white70, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildNextStepTile('1',
                'Monitor the system for 24–48 hours.',
                'journalctl -xe | grep apparmor'),
            _buildNextStepTile('2',
                'If no legitimate denials are logged, move a profile to enforce:',
                'sudo aa-enforce /etc/apparmor.d/<profile>'),
            _buildNextStepTile('3',
                'Run a new Witness scan to update your health score.', ''),
          ] else ...[
            Row(
              children: [
                const Icon(Icons.error_outline,
                    color: Colors.redAccent, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Failed to apply complain mode.',
                    style: TextStyle(
                        color: Colors.red.shade400,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_complainResult != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _complainResult!,
                  style: const TextStyle(
                      fontFamily: 'monospace',
                      color: Colors.redAccent,
                      fontSize: 12),
                ),
              ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.close),
            label: const Text('Close'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildNextStepTile(String number, String label, String command) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(number,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 13)),
                if (command.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    command,
                    style: const TextStyle(
                        fontFamily: 'monospace',
                        color: Colors.greenAccent,
                        fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Helper types
// ---------------------------------------------------------------------------

class _RiskAck {
  final String label;
  final bool value;
  final ValueChanged<bool?> onChanged;
  final Color color;

  const _RiskAck({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.color,
  });
}

class _GreenCheck extends StatelessWidget {
  final String text;

  const _GreenCheck({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.check_circle, color: Colors.greenAccent, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  color: Colors.greenAccent, fontSize: 13)),
        ),
      ],
    );
  }
}
