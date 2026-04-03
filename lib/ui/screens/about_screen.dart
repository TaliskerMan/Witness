import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

// Rule 017: Created About Screen to satisfy Rule_016 displaying version, copyright, email, and license.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('About Holf'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Application Name & Logo
              GestureDetector(
                onTap: () async {
                  final url = Uri.parse('https://nordheim.online');
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url);
                  }
                },
                child: MouseRegion(cursor: SystemMouseCursors.click, child: Image.asset('data/Holf.png', width: 100, height: 100)),
              ),
              const SizedBox(height: 16),
              const Text(
                'Holf',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const Text(
                'Nordheim Secure Vault',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              // Rule 013: Displaying auto-incremented version number
              const Text('Version: 1.0.1+4', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              // Rule 016: Provide copyright and email
              const Text('Copyright ± Chuck Talk'),
              const Text('Email: chuck@nordheim.online'),
              const SizedBox(height: 32),
              // Rule 016: Outline license
              const Card(
                color: Color(0xFF1E2124),
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Text('License: GNU Affero General Public License v3.0 (AGPL-3.0)', 
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text(
                        'This application is open-source and respects user privacy, data-control, and the freedom of self-hosting tools.',
                        textAlign: TextAlign.center,
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
