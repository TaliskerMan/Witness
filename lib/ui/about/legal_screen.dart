import 'package:material_ui/material_ui.dart';

/// Full license display screen — GNU Affero GPL v3.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('License')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header ────────────────────────────────────────────────
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: cs.primary.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(Icons.gavel, color: cs.primary, size: 32),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'GNU Affero General Public License',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Version 3, 19 November 2007',
                        style: TextStyle(
                          color: cs.onSurface.withValues(alpha: 0.5),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: cs.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          'Witness v1.0.0 — Chuck Talk · Nordheim Online',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: cs.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),
                Divider(color: cs.onSurface.withValues(alpha: 0.1)),
                const SizedBox(height: 24),

                // ── Preamble note ─────────────────────────────────────────
                const _LegalSection(
                  title: 'Preamble',
                  body: 'The GNU Affero General Public License is a free, '
                      'copyleft license for software and other kinds of works, '
                      'specifically designed to ensure cooperation with the '
                      'community in the case of network server software.\n\n'
                      'The licenses for most software and other practical works '
                      'are designed to take away your freedom to share and change '
                      'the works. By contrast, the GNU General Public Licenses are '
                      'intended to guarantee your freedom to share and change all '
                      'versions of a program — to make sure it remains free '
                      'software for all its users.\n\n'
                      'When we speak of free software, we are referring to freedom, '
                      'not price. Our General Public Licenses are designed to make '
                      'sure that you have the freedom to distribute copies of free '
                      'software (and charge for them if you wish), that you receive '
                      'source code or can get it if you want it, that you can change '
                      'the software or use pieces of it in new free programs, and '
                      'that you know you can do these things.\n\n'
                      'The GNU Affero GPL is designed specifically to ensure that, '
                      'in such cases, the modified source code becomes available to '
                      'the community. It requires the operator of a network server '
                      'to provide the source code of the modified version running '
                      'there to the users of that server.',
                ),

                const SizedBox(height: 20),

                // ── Key permissions ───────────────────────────────────────
                const _LegalSection(
                  title: 'Key Permissions',
                  child: Column(
                    children: [
                      _PermissionRow(
                        icon: Icons.check_circle_outline,
                        color: Color(0xFF4CAF50),
                        label: 'Commercial use',
                      ),
                      _PermissionRow(
                        icon: Icons.check_circle_outline,
                        color: Color(0xFF4CAF50),
                        label: 'Distribution',
                      ),
                      _PermissionRow(
                        icon: Icons.check_circle_outline,
                        color: Color(0xFF4CAF50),
                        label: 'Modification',
                      ),
                      _PermissionRow(
                        icon: Icons.check_circle_outline,
                        color: Color(0xFF4CAF50),
                        label: 'Patent use',
                      ),
                      _PermissionRow(
                        icon: Icons.check_circle_outline,
                        color: Color(0xFF4CAF50),
                        label: 'Private use',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                const _LegalSection(
                  title: 'Conditions',
                  child: Column(
                    children: [
                      _PermissionRow(
                        icon: Icons.info_outline,
                        color: Color(0xFFFB8C00),
                        label:
                            'Disclose source — Source code must be made available when distributing.',
                      ),
                      _PermissionRow(
                        icon: Icons.info_outline,
                        color: Color(0xFFFB8C00),
                        label:
                            'License and copyright notice — Must include a copy of the license and copyright notice.',
                      ),
                      _PermissionRow(
                        icon: Icons.info_outline,
                        color: Color(0xFFFB8C00),
                        label:
                            'Network use is distribution — Users who interact with the software over a network must be able to receive the source.',
                      ),
                      _PermissionRow(
                        icon: Icons.info_outline,
                        color: Color(0xFFFB8C00),
                        label:
                            'Same license — Modifications must be released under the same AGPL-3.0 license.',
                      ),
                      _PermissionRow(
                        icon: Icons.info_outline,
                        color: Color(0xFFFB8C00),
                        label:
                            'State changes — Changes made to the code must be documented.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                const _LegalSection(
                  title: 'Limitations',
                  child: Column(
                    children: [
                      _PermissionRow(
                        icon: Icons.block_outlined,
                        color: Colors.red,
                        label:
                            'Liability — This software is provided without warranty; the author is not liable for damages.',
                      ),
                      _PermissionRow(
                        icon: Icons.block_outlined,
                        color: Colors.red,
                        label:
                            'Warranty — No warranties are provided with this software.',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Full preamble / terms reference ───────────────────────
                const _LegalSection(
                  title: 'Terms and Conditions',
                  body: '0. DEFINITIONS\n\n'
                      '"The Program" refers to any copyrightable work licensed under '
                      'this License. Each licensee is addressed as "you".\n\n'
                      '1. SOURCE CODE\n\n'
                      'The "source code" for a work means the preferred form of the '
                      'work for making modifications to it. "Object code" means any '
                      'non-source form of a work.\n\n'
                      '2. BASIC PERMISSIONS\n\n'
                      'All rights granted under this License are granted for the '
                      'term of copyright on the Program, and are irrevocable '
                      'provided the stated conditions are met. This License '
                      'explicitly affirms your unlimited permission to run the '
                      'unmodified Program. The output from running a covered work '
                      'is covered by this License only if the output, given its '
                      'content, constitutes a covered work.\n\n'
                      '4. CONVEYING VERBATIM COPIES\n\n'
                      "You may convey verbatim copies of the Program's source code "
                      'as you receive it, in any medium, provided that you '
                      'conspicuously and appropriately publish on each copy an '
                      'appropriate copyright notice and disclaimer of warranty.\n\n'
                      '5. CONVEYING MODIFIED SOURCE VERSIONS\n\n'
                      'You may convey a work based on the Program, or the '
                      'modifications to produce it from the Program, in the form '
                      'of source code under the terms of section 4, provided '
                      'that you also meet all of these conditions:\n\n'
                      '  a) The work must carry prominent notices stating that '
                      'you modified it, and giving a relevant date.\n\n'
                      '  b) The work must carry prominent notices stating that '
                      'it is released under this License.\n\n'
                      '  c) You must license the entire work, as a whole, under '
                      'this License to anyone who comes into possession of a copy.\n\n'
                      '13. REMOTE NETWORK INTERACTION (AGPL supplement)\n\n'
                      'Notwithstanding any other provision of this License, if '
                      'you modify the Program, your modified version must '
                      'prominently offer all users interacting with it remotely '
                      'through a computer network an opportunity to receive the '
                      'Corresponding Source of your version.\n\n'
                      'THERE IS NO WARRANTY FOR THE PROGRAM, TO THE EXTENT '
                      'PERMITTED BY APPLICABLE LAW. EXCEPT WHEN OTHERWISE STATED '
                      'IN WRITING THE COPYRIGHT HOLDERS AND/OR OTHER PARTIES '
                      'PROVIDE THE PROGRAM "AS IS" WITHOUT WARRANTY OF ANY KIND.\n\n'
                      'The full license text is available at:\n'
                      'https://www.gnu.org/licenses/agpl-3.0.html',
                  mono: true,
                ),

                const SizedBox(height: 32),
                Center(
                  child: Text(
                    '© ${DateTime.now().year} Chuck Talk · Nordheim Online\n'
                    'Witness is free software released under AGPL-3.0.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurface.withValues(alpha: 0.35),
                      height: 1.6,
                    ),
                  ),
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

/// Internal widget rendering a distinct section containing license text or bullet points.
class _LegalSection extends StatelessWidget {
  const _LegalSection({
    required this.title,
    this.body,
    this.child,
    this.mono = false,
  }) : assert(body != null || child != null);
  final String title;
  final String? body;
  final Widget? child;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                    letterSpacing: 0.5,
                  ),
            ),
            const SizedBox(height: 12),
            if (body != null)
              Text(
                body!,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.65,
                  fontFamily: mono ? 'monospace' : null,
                  color: cs.onSurface.withValues(alpha: mono ? 0.55 : 0.75),
                ),
              )
            else
              child!,
          ],
        ),
      ),
    );
  }
}

/// Internal widget representing a single license permission, condition, or limitation row.
class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.color,
    required this.label,
  });
  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.75),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
