import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// Change comment (CP-ChangeComments): Updated AboutScreen to load witnessprod.png logo
// and hyperlinked Nordheim Online logo (noln.png) to https://nordheim.online per CP-NordheimLogo.

/// About screen for Witness — Chuck Talk / Nordheim Online branding,
/// AGPL v3 badge, and a link to the full Legal screen.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('About Witness')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                // ── Dual logo row ───────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const _LogoImage(
                      asset: 'assets/witnessprod.png',
                      size: 96,
                      label: 'Witness',
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          Container(
                            width: 1,
                            height: 40,
                            color: cs.onSurface.withValues(alpha: 0.15),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '×',
                            style: TextStyle(
                              fontSize: 18,
                              color: cs.onSurface.withValues(alpha: 0.3),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: 1,
                            height: 40,
                            color: cs.onSurface.withValues(alpha: 0.15),
                          ),
                        ],
                      ),
                    ),
                    _LogoImage(
                      asset: 'assets/noln.png',
                      size: 96,
                      label: 'Nordheim Online',
                      onTap: () async {
                        final uri = Uri.parse('https://nordheim.online');
                        if (!await launchUrl(uri)) {
                          debugPrint('Could not launch $uri');
                        }
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // ── App title ───────────────────────────────────────────
                Text(
                  'Witness',
                  style: Theme.of(context)
                      .textTheme
                      .headlineLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Linux Security Review Application',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.55),
                      ),
                ),
                const SizedBox(height: 4),
                FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snapshot) {
                    final versionText = snapshot.hasData
                        ? 'Version ${snapshot.data!.version}-${snapshot.data!.buildNumber}'
                        : 'Version ...';
                    return Text(
                      versionText,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurface.withValues(alpha: 0.4),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 32),

                // ── Divider ─────────────────────────────────────────────
                Divider(color: cs.onSurface.withValues(alpha: 0.1)),
                const SizedBox(height: 28),

                // ── Copyright card ──────────────────────────────────────
                _InfoCard(
                  icon: Icons.copyright,
                  title: 'Copyright',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CopyrightRow(
                        label: 'Witness',
                        value: '© ${DateTime.now().year} Chuck Talk\n'
                            'A Nordheim Online Product',
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Witness is a security review application that helps '
                        'Linux users understand and improve their system security '
                        'posture without automated risk. It operates read-only '
                        'and never applies changes without explicit user review.',
                        style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurface.withValues(alpha: 0.65),
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ── License summary card ────────────────────────────────
                _InfoCard(
                  icon: Icons.gavel_outlined,
                  title: 'License',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _LicenseBadge(isDark: isDark),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'GNU Affero General Public License v3.0',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: cs.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'This software is free and open source. You are free to '
                        'use, study, modify, and redistribute it under the terms '
                        'of the AGPL-3.0.',
                        style: TextStyle(
                          fontSize: 13,
                          color: cs.onSurface.withValues(alpha: 0.65),
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.description_outlined, size: 16),
                        label: const Text('View Full License'),
                        onPressed: () => context.push('/legal'),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ── Philosophy card ─────────────────────────────────────
                _InfoCard(
                  icon: Icons.favorite_outline,
                  title: 'Design Philosophy',
                  child: Text(
                    '"First, Do No Harm."\n\n'
                    'Witness is designed to inform and advise — never to act '
                    'automatically. Every remediation requires explicit user '
                    'review and confirmation. Security tooling that applies '
                    'changes silently is more dangerous than the vulnerabilities '
                    'it claims to fix.',
                    style: TextStyle(
                      fontSize: 13,
                      color: cs.onSurface.withValues(alpha: 0.65),
                      height: 1.6,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),

                const SizedBox(height: 32),
                Text(
                  '© ${DateTime.now().year} Chuck Talk · Nordheim Online · '
                  'Released under AGPL-3.0',
                  style: TextStyle(
                    fontSize: 11,
                    color: cs.onSurface.withValues(alpha: 0.35),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

/// Internal widget rendering a styled, rounded image container for branding logos.
class _LogoImage extends StatelessWidget {
  const _LogoImage({
    required this.asset,
    required this.size,
    required this.label,
    this.onTap,
  });
  final String asset;
  final double size;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final logoWidget = Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            asset,
            width: size,
            height: size,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.image_not_supported_outlined,
                size: size * 0.4,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.3),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
          ),
        ),
      ],
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: logoWidget,
      );
    }
    return logoWidget;
  }
}

/// A generic information card displaying an icon, title, and detailed child content.
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.child,
  });
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

/// A row containing key-value pairs formatted for metadata displays.
class _CopyrightRow extends StatelessWidget {
  const _CopyrightRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: cs.onSurface.withValues(alpha: 0.45),
            ),
          ),
        ),
        Expanded(
          child:
              Text(value, style: const TextStyle(fontSize: 13, height: 1.45)),
        ),
      ],
    );
  }
}

/// A styled badge rendering the AGPL-3.0 license identifier text.
class _LicenseBadge extends StatelessWidget {
  const _LicenseBadge({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF7C4DFF).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: const Color(0xFF7C4DFF).withValues(alpha: 0.4),
        ),
      ),
      child: const Text(
        'AGPL-3.0',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Color(0xFF7C4DFF),
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
