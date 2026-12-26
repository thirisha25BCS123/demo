import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../milestones/data/milestone_catalog.dart';
import '../../milestones/domain/models.dart';
import '../data/professional_guidance_catalog.dart';

class ProfessionalGuidanceScreen extends StatelessWidget {
  const ProfessionalGuidanceScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final band = controller.activeChild.currentAgeBand();
    final prompts = MilestoneCatalog.forBand(band);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'When you have questions',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'You know your child best. If something concerns you, it is okay to reach out even if a milestone is not listed here.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Card(
          color: theme.colorScheme.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.favorite_outline_rounded,
                  color: theme.colorScheme.onErrorContainer,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'If your child loses a skill they previously had, contact their health professional promptly. These prompts are not a screening or diagnosis.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('A helpful next step', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        const _NextStepCard(
          icon: Icons.medical_services_outlined,
          title: 'Start with your child’s doctor',
          description: 'Call the clinic using the number on your visit paperwork or use its patient portal. Share what you notice and ask whether a validated developmental screening, hearing check, or referral is appropriate.',
        ),
        const SizedBox(height: AppSpacing.sm),
        const _NextStepCard(
          icon: Icons.edit_note_rounded,
          title: 'Bring a few concrete examples',
          description: 'Note what happened, when you noticed it, and how often. Mention your child’s strengths too. You can ask what to watch for and when to follow up.',
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Conversation starters for ${band.shortLabel}',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'These age-band prompts come from PlayPath’s milestone notes. They are possibilities to discuss if relevant—not automatic concern flags or pass/fail expectations.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final domain in DevelopmentalDomain.values) ...[
          _PromptGroup(
            domain: domain,
            prompts: prompts
                .where(
                  (item) =>
                      item.domain == domain &&
                      item.pediatricianNote.trim().isNotEmpty,
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Local services and trusted directories',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('In the United States', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'For children younger than 3, CDC directs families to local early intervention. For children 3 or older, CDC suggests contacting a local public elementary school to ask about a preschool special education evaluation. Program names, eligibility, and services vary by state or territory.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Outside the United States, ask your local primary-care or child-health service which early-childhood assessment and support services are available in your area.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final resource in ProfessionalGuidanceCatalog.resources) ...[
          _ResourceCard(resource: resource),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(
          'Directories are starting points, not endorsements. Contact services directly to confirm qualifications, availability, fees, and eligibility. If you feel your child needs urgent medical attention, use your local urgent or emergency care service.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _NextStepCard extends StatelessWidget {
  const _NextStepCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(description, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromptGroup extends StatelessWidget {
  const _PromptGroup({required this.domain, required this.prompts});

  final DevelopmentalDomain domain;
  final List<MilestoneItem> prompts;

  @override
  Widget build(BuildContext context) {
    if (prompts.isEmpty) return const SizedBox.shrink();
    final color = AppColors.domainColor(domain, Theme.of(context).brightness);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: ValueKey('guidance-prompts-${domain.name}'),
        leading: Icon(AppColors.domainIcon(domain), color: color),
        title: Text(domain.label),
        subtitle: Text('${prompts.length} conversation starters'),
        children: [
          for (final item in prompts)
            ListTile(
              key: ValueKey('guidance-prompt-${item.id}'),
              contentPadding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              title: Text(item.title),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(item.pediatricianNote),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({required this.resource});

  final ProfessionalGuidanceResource resource;

  Future<void> _openResource(BuildContext context) async {
    try {
      final opened = await launchUrl(
        Uri.parse(resource.url),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this resource right now.'),
          ),
        );
      }
    } on Exception {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this resource right now.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Chip(
              avatar: const Icon(Icons.public_rounded, size: 16),
              visualDensity: VisualDensity.compact,
              label: Text(resource.region),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(resource.title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              resource.organization,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(resource.description, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: ValueKey('guidance-resource-${resource.title}'),
                onPressed: () => _openResource(context),
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(resource.actionLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
