import 'package:flutter/material.dart';

class LegalDialog extends StatelessWidget {
  final int initialTabIndex;

  const LegalDialog({super.key, this.initialTabIndex = 0});

  static void show(BuildContext context, {int initialTabIndex = 0}) {
    showDialog(
      context: context,
      builder: (_) => LegalDialog(initialTabIndex: initialTabIndex),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialTabIndex,
      child: AlertDialog(
        backgroundColor: const Color(0xFF1E1E28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.shield_outlined, color: Colors.tealAccent),
                const SizedBox(width: 8),
                const Text(
                  'Legal & Privacy',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, size: 20, color: Colors.grey),
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const TabBar(
              indicatorColor: Colors.tealAccent,
              labelColor: Colors.tealAccent,
              unselectedLabelColor: Colors.grey,
              tabs: [
                Tab(text: 'Terms of Service'),
                Tab(text: 'Privacy Policy'),
              ],
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 420,
          child: TabBarView(
            children: [
              _buildTermsContent(),
              _buildPrivacyContent(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close', style: TextStyle(color: Colors.tealAccent)),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Terms and Conditions',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
          ),
          SizedBox(height: 4),
          Text(
            'Last updated: September 14, 2026',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          SizedBox(height: 12),
          Text(
            '1. Zero-Knowledge Architecture\n'
            'D\'s API Saver operates entirely on your local device. All credentials and vault items are encrypted using Argon2id key derivation and AES-256-GCM symmetric encryption.\n\n'
            '2. Sole Responsibility for Master Password\n'
            'Because encryption keys are derived from your master password, we have NO ACCESS to your vault. If you lose your master password, your vault CANNOT be recovered or reset by anyone. Please ensure you write down your master password in a secure offline physical location (e.g. on paper or notebook).\n\n'
            '3. Dead-Man Switch\n'
            'If enabled, the Dead-Man switch will permanently and irreversibly wipe your vault after the configured period of inactivity. You assume full responsibility for this wipe.\n\n'
            '4. Third-Party AI APIs & Billing\n'
            'Testing API keys initiates direct outbound requests from your device to the chosen service (OpenAI, Anthropic, Google Gemini, Groq, etc.). You are solely responsible for any costs or provider rate limits.\n\n'
            '5. Disclaimer of Warranties\n'
            'This application is provided "AS IS" without warranties of any kind. The developers are not liable for lost keys, forgotten master passwords, or provider service interruptions.',
            style: TextStyle(fontSize: 13, height: 1.5, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Privacy Policy',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
          ),
          SizedBox(height: 4),
          Text(
            'Last updated: September 14, 2026',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          SizedBox(height: 12),
          Text(
            '1. Zero Data Collection\n'
            'We collect zero personal information, usage metrics, analytics, or crash logs. We run no telemetry servers.\n\n'
            '2. Local Storage Only\n'
            'Your vaults, API keys, and configurations are stored solely on your device in secure, encrypted storage.\n\n'
            '3. Biometrics Privacy\n'
            'Biometric authentication is handled strictly by the Android OS. The app never accesses, reads, or transmits biometric templates.\n\n'
            '4. Direct Provider Testing\n'
            'Key test requests travel directly from your device to provider endpoints without going through any proxy.\n\n'
            '5. Data Deletion\n'
            'Uninstalling the app immediately wipes all local vaults and encrypted data from your device.',
            style: TextStyle(fontSize: 13, height: 1.5, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
