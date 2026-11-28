import 'package:flutter/material.dart';

/// Static profile screen. Shows the common widgets from the outline:
/// SafeArea, Container, Text, RichText, Column, Row, buttons, an image
/// from the asset bundle, and an orientation check.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // MediaQuery.orientationOf rebuilds this widget only when the
    // orientation changes (cheaper than MediaQuery.of(context)).
    final orientation = MediaQuery.orientationOf(context);
    final isLandscape = orientation == Orientation.landscape;

    final header = Column(
      children: [
        // Image.asset reads from the app's AssetBundle; the file is
        // declared under `flutter: assets:` in pubspec.yaml.
        const CircleAvatar(
          radius: 48,
          backgroundImage: AssetImage('assets/images/logo.png'),
        ),
        const SizedBox(height: 12),
        Text('Sara Bekele', style: theme.textTheme.headlineSmall),
        RichText(
          textAlign: TextAlign.center,
          text: TextSpan(
            style: theme.textTheme.bodyMedium,
            children: const [
              TextSpan(text: 'B.Sc. '),
              TextSpan(
                text: 'Computer Science',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              TextSpan(text: ' · 3rd year'),
            ],
          ),
        ),
      ],
    );

    const stats = Row(
      children: [
        // Expanded shares the row's width equally between the three tiles.
        Expanded(child: _StatTile(label: 'Events', value: '12')),
        Expanded(child: _StatTile(label: 'Notes', value: '34')),
        Expanded(child: _StatTile(label: 'Posts', value: '3')),
      ],
    );

    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        FilledButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.edit),
          label: const Text('Edit profile'),
        ),
        OutlinedButton(onPressed: () {}, child: const Text('Share')),
        TextButton(onPressed: () {}, child: const Text('Sign out')),
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.settings),
          tooltip: 'Settings',
        ),
      ],
    );

    final orientationBanner = Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Orientation: ${isLandscape ? 'landscape' : 'portrait'}',
        textAlign: TextAlign.center,
      ),
    );

    // SafeArea keeps content out of the notch, status bar and home
    // indicator. Scaffold's AppBar handles the top on its own, but this
    // screen may be shown without one later, so we keep it here.
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: isLandscape
            // Landscape: header on the left, everything else on the right.
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: header),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      children: [stats, const SizedBox(height: 16), actions, orientationBanner],
                    ),
                  ),
                ],
              )
            // Portrait: one column.
            : Column(
                children: [
                  header,
                  const SizedBox(height: 24),
                  stats,
                  const SizedBox(height: 16),
                  actions,
                  orientationBanner,
                ],
              ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(value, style: theme.textTheme.titleLarge),
        Text(label, style: theme.textTheme.labelMedium),
      ],
    );
  }
}
