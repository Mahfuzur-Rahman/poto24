import 'package:flutter/material.dart';

import '../../core/config.dart';
import '../../data/app_state.dart';
import '../article/article_screen.dart';
import '../article/links.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Settings.instance;
    final t = Theme.of(context).textTheme;
    // Tablets / wide windows: keep the settings column ~720px wide.
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 720 ? (width - 720) / 2 : 0.0;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(
          padding: EdgeInsets.fromLTRB(side, 0, side, 32),
          children: [
            const _Label('Appearance'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.brightness_auto_rounded),
                    label: Text('System'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_rounded),
                    label: Text('Light'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_rounded),
                    label: Text('Dark'),
                  ),
                ],
                selected: {s.themeMode},
                onSelectionChanged: (v) => s.setThemeMode(v.first),
              ),
            ),
            const _Label('Reading'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: TextSizeControl(),
            ),
            const _Label('Follow Potomac24'),
            for (final e in AppConfig.socialLinks.entries)
              ListTile(
                leading: const Icon(Icons.link_rounded),
                title: Text(e.key),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => openExternal(context, e.value),
              ),
            const _Label('About'),
            ListTile(
              leading: const Icon(Icons.public_rounded),
              title: const Text('Visit potomac24.com'),
              onTap: () => openExternal(context, AppConfig.siteUrl),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('About Potomac24'),
              onTap: () =>
                  openExternal(context, '${AppConfig.siteUrl}/about-us/'),
            ),
            ListTile(
              leading: const Icon(Icons.contact_support_outlined),
              title: const Text('Contact us'),
              onTap: () =>
                  openExternal(context, '${AppConfig.siteUrl}/contact/'),
            ),
            ListTile(
              leading: const Icon(Icons.mail_outline_rounded),
              title: const Text('Email'),
              subtitle: const Text(AppConfig.contactEmail),
              onTap: () =>
                  openExternal(context, 'mailto:${AppConfig.contactEmail}'),
            ),
            ListTile(
              leading: const Icon(Icons.phone_outlined),
              title: const Text('Phone'),
              subtitle: const Text(AppConfig.contactPhone),
              onTap: () => openExternal(context, AppConfig.contactPhoneUri),
            ),
            ListTile(
              leading: const Icon(Icons.campaign_outlined),
              title: const Text('Advertise with us'),
              onTap: () =>
                  openExternal(context, '${AppConfig.siteUrl}/advertise/'),
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy policy'),
              onTap: () =>
                  openExternal(context, '${AppConfig.siteUrl}/privacy-policy/'),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Terms of use'),
              onTap: () =>
                  openExternal(context, '${AppConfig.siteUrl}/terms-of-use/'),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Potomac24 · Community. Impact. Entrepreneurship.',
                style: t.bodySmall,
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                '© ${DateTime.now().year} ${AppConfig.legalName}\n'
                '${AppConfig.officeAddress}',
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}
