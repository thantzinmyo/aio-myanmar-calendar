import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import '../themes/app_themes.dart';
import '../widgets/glass_card.dart';
import 'package:url_launcher/url_launcher.dart';
import 'whats_new_screen.dart';

/// About AIO HUB PSM — brand, contacts, credits.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String kChannel = 'https://t.me/aiohubpsmshop';
  static const String kAdmin = 'https://t.me/DoubleT2245';
  static const String kGroup = 'https://t.me/aiohubsupport';
  static const String kInfoWeb = 'https://calendar.aiohubpsm.app';
  static const String kWebApp = 'https://app.calendar.aiohubpsm.app';
  static const String kSharingZone = 'https://aiohubpsm.app';

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: GlassCard(
              padding: const EdgeInsets.all(12),
              child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/icon/icon-1024.png',
                width: 120,
                height: 120,
                errorBuilder: (_, __, ___) => const Icon(Icons.calendar_month, size: 96),
              ),
            ),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'AIO Myanmar Calendar',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
          const Center(child: Text('Version 1.1.3+5')),
          const SizedBox(height: 8),
          Center(
            child: Builder(
              builder: (context) {
                // Contrast fix: raw gold D4AF37 is 2.10 vs a light surface
                // (unreadable on all 6 light themes); accentText is the
                // dark-gold / pale-gold text form of the same accent.
                final theme = themeById(
                  context.watch<AppSettings>().themeId,
                );
                return Text(
                  'AIO HUB PSM\nPremium Service Myanmar',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: theme.accentText,
                  ),
                );
              },
            ),
          ),
          const Center(
            child: Text(
              'ALL-IN-ONE | CONNECTED | PREMIUM',
              style: TextStyle(letterSpacing: 2, fontSize: 11),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Developer By Thant Zin Myo',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 4),
          const Center(
            child: Text(
              'Products by AIO HUB PSM',
              style: TextStyle(fontSize: 15),
            ),
          ),
          const SizedBox(height: 20),
          const GlassCard(
            child: Text(
              'မြန်မာရက် နှင့် အင်္ဂလိပ်ရက် တစ်ပြိုင်တည်း၊ လအခြေအနေ၊ နက္ခတ်၊ ပိတ်ရက်၊ အဖြစ်အပျက်များ နှင့် ပုံနှိပ်ပြက္ခဒိန်များ — အားလုံး offline ဖြင့် အသုံးပြုနိုင်ပါသည်။',
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.send),
              title: const Text('Telegram Channel'),
              subtitle: const Text('@aiohubpsmshop'),
              onTap: () => _open(kChannel),
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Admin'),
              subtitle: const Text('@DoubleT2245'),
              onTap: () => _open(kAdmin),
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.group),
              title: const Text('Support Group'),
              subtitle: const Text('@aiohubsupport'),
              onTap: () => _open(kGroup),
            ),
          ),
          const Divider(),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.language),
              title: const Text('Info Website'),
              subtitle: const Text('calendar.aiohubpsm.app'),
              onTap: () => _open(kInfoWeb),
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.web),
              title: const Text('Web Version (PWA)'),
              subtitle: const Text('app.calendar.aiohubpsm.app'),
              onTap: () => _open(kWebApp),
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.apps),
              title: const Text('App Sharing Zone'),
              subtitle: const Text('aiohubpsm.app'),
              onTap: () => _open(kSharingZone),
            ),
          ),
          const Divider(),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.new_releases),
              title: const Text("What's New"),
              subtitle: const Text('What each version brought'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WhatsNewScreen(),
                ),
              ),
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.system_update),
              title: const Text('App Updates'),
              subtitle: const Text('Check the latest release on GitHub'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(
                'https://github.com/thantzinmyo/aio-myanmar-calendar/releases',
              ),
            ),
          ),
          GlassCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.article),
              title: const Text('Open Source Licenses'),
              subtitle: const Text(
                'The open source libraries used in this app',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'AIO Myanmar Calendar',
                applicationVersion: '1.1.3+5',
              ),
            ),
          ),
          const Divider(),
          const GlassCard(
            margin: EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.zero,
            child: ListTile(
              title: Text('License'),
            subtitle: Text(
              'MIT License. This app was built original — themes, layouts and Studio '
              'templates are original designs inspired by the general idea of open '
              'Myanmar calendar apps, not copies of their code or assets.',
            ),
            ),
          ),
          const Center(
            child: Text('Made by AIO HUB PSM', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
