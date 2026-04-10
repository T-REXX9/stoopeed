import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_environment.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/stoopeed_ui.dart';
import '../../../theme/stoopeed_theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StoopeedScaffold(
      currentTab: AppTab.about,
      appBar: ObsidianAppBar(
        title: 'STOOPEED',
        subtitle: 'About / credits',
        actions: [
          IconButton(
            onPressed: () => context.go('/terms'),
            icon: const Icon(Icons.verified_user_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
          children: [
            Text(
              'STOOPEED',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: 56,
                color: StoopeedColors.text,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'A private, original-quality, temporary messaging architect.',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: StoopeedColors.muted),
            ),
            const SizedBox(height: 18),
            const ObsidianPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EyebrowLabel('Lead Architect', color: StoopeedColors.primary),
                  SizedBox(height: 10),
                  Text('Created by MelsonBacuen'),
                  SizedBox(height: 6),
                  Text(
                    'Designing digital sovereignty through obsidian aesthetics and encrypted logic systems.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const ObsidianPanel(
              child: Row(
                children: [
                  Expanded(
                    child: _AboutMetric(
                      title: 'System Status',
                      value: 'v1.0.4',
                      chip: 'Alpha release',
                    ),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: _AboutMetric(
                      title: 'Retention',
                      value: '120h',
                      chip: 'Hard expiry',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const ObsidianPanel(
              child: Column(
                children: [
                  _MissionRow(
                    icon: Icons.lock_outline_rounded,
                    title: 'Privacy First',
                    body:
                        'Zero-retention attachment architecture with message history preserved after expiry.',
                    color: StoopeedColors.primary,
                  ),
                  SizedBox(height: 16),
                  _MissionRow(
                    icon: Icons.high_quality_outlined,
                    title: 'Zero Compression',
                    body:
                        'Media assets are preserved in their original state, bypassing standard platform degradation.',
                    color: StoopeedColors.secondary,
                  ),
                  SizedBox(height: 16),
                  _MissionRow(
                    icon: Icons.auto_delete_outlined,
                    title: 'Ephemeral Flow',
                    body:
                        'Storage cleanup is delegated to Supabase scheduled jobs and edge logic for reliable deletion.',
                    color: StoopeedColors.tertiary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ObsidianPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manifest',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${AppEnvironment.appName} is a restricted-use messenger inspired by Telegram usability, shaped by the Obsidian Lens design system, and tuned for maintainable Flutter + Supabase delivery.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: StoopeedColors.muted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: StoopeedColors.primary,
                      foregroundColor: const Color(0xFF002022),
                    ),
                    onPressed: () => context.go('/terms'),
                    child: const Text('Review Terms of Use'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutMetric extends StatelessWidget {
  const _AboutMetric({
    required this.title,
    required this.value,
    required this.chip,
  });

  final String title;
  final String value;
  final String chip;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EyebrowLabel(title),
        const SizedBox(height: 8),
        Text(value, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        StatusChip(label: chip, filled: true),
      ],
    );
  }
}

class _MissionRow extends StatelessWidget {
  const _MissionRow({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(body, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
