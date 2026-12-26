import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../core/security/permission_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/age_calculator.dart';
import '../../../shared/widgets/milestone_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/milestone_catalog.dart';
import '../domain/models.dart';
import 'milestone_detail_sheet.dart';

/// Full 0–5 year milestone browser with search, age-band, domain, and status filters.
class MilestonesScreen extends StatefulWidget {
  const MilestonesScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<MilestonesScreen> createState() => _MilestonesScreenState();
}

class _MilestonesScreenState extends State<MilestonesScreen> {
  final TextEditingController _searchController = TextEditingController();
  AgeBand? _selectedBand;
  DevelopmentalDomain? _selectedDomain;
  LanguageSkill? _selectedLanguageSkill;
  SocialSkill? _selectedSocialSkill;
  EmotionalSkill? _selectedEmotionalSkill;
  MilestoneStatus? _selectedStatus;
  String? _lastChildId;
  AgeBand? _lastAgeBand;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final child = widget.controller.activeChild;
    final currentBand = child.currentAgeBand();
    if (_lastChildId != child.id || _lastAgeBand != currentBand) {
      _lastChildId = child.id;
      _lastAgeBand = currentBand;
      _selectedBand = currentBand;
    }

    final query = _searchController.text.trim().toLowerCase();
    final canEdit = widget.controller.can(AppPermission.updateMilestone);

    final filtered = MilestoneCatalog.all.where((m) {
      if (_selectedBand != null && m.ageBand != _selectedBand) return false;
      if (_selectedDomain != null && m.domain != _selectedDomain) return false;
      if (_selectedLanguageSkill != null &&
          m.languageSkill != _selectedLanguageSkill) {
        return false;
      }
      if (_selectedSocialSkill != null &&
          m.socialSkill != _selectedSocialSkill) {
        return false;
      }
      if (_selectedEmotionalSkill != null &&
          m.emotionalSkill != _selectedEmotionalSkill) {
        return false;
      }
      final status = widget.controller.milestoneProgress(child.id, m.id).status;
      if (_selectedStatus != null && status != _selectedStatus) return false;
      if (query.isNotEmpty) {
        final haystack = '${m.title} ${m.description} ${m.playTip}'
            .toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    return SafeArea(
      child: ListView(
        children: [
          ResponsiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageIntro(
                  title: 'Milestones (0–5 yrs)',
                  subtitle:
                      'Following ${child.name} • ${child.formattedAge()} • ${filtered.length} shown',
                  icon: Icons.auto_awesome_rounded,
                ),
                const SizedBox(height: AppSpacing.xs),
                if (!canEdit) ...[
                  RoleGuardBanner(
                    message: widget.controller.denialMessage(
                      AppPermission.updateMilestone,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    hintText:
                        'Search milestones (e.g., walking, words, colors)...',
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Age Band Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All ages'),
                        selected: _selectedBand == null,
                        onSelected: (_) => setState(() => _selectedBand = null),
                      ),
                      const SizedBox(width: 6),
                      for (final band in AgeBand.values) ...[
                        ChoiceChip(
                          label: Text(
                            band == currentBand
                                ? '${band.shortLabel} ★'
                                : band.shortLabel,
                          ),
                          selected: _selectedBand == band,
                          onSelected: (_) =>
                              setState(() => _selectedBand = band),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                _AgeBandReview(
                  key: const ValueKey('age-band-review'),
                  child: child,
                  band: _selectedBand ?? currentBand,
                  isCurrentBand: (_selectedBand ?? currentBand) == currentBand,
                  controller: widget.controller,
                ),
                const SizedBox(height: AppSpacing.md),

                // Domain & Status Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All areas'),
                        selected: _selectedDomain == null,
                        onSelected: (_) => setState(() {
                          _selectedDomain = null;
                          _selectedLanguageSkill = null;
                          _selectedSocialSkill = null;
                          _selectedEmotionalSkill = null;
                        }),
                      ),
                      const SizedBox(width: 6),
                      for (final d in DevelopmentalDomain.values) ...[
                        FilterChip(
                          label: Text(d.label),
                          selected: _selectedDomain == d,
                          onSelected: (sel) => setState(() {
                            _selectedDomain = sel ? d : null;
                            if (d != DevelopmentalDomain.language || !sel) {
                              _selectedLanguageSkill = null;
                            }
                            if (d != DevelopmentalDomain.social || !sel) {
                              _selectedSocialSkill = null;
                            }
                            if (d != DevelopmentalDomain.emotional || !sel) {
                              _selectedEmotionalSkill = null;
                            }
                          }),
                        ),
                        const SizedBox(width: 6),
                      ],
                      const SizedBox(width: 6),
                      for (final s in MilestoneStatus.values) ...[
                        FilterChip(
                          label: Text(s.label),
                          selected: _selectedStatus == s,
                          onSelected: (sel) =>
                              setState(() => _selectedStatus = sel ? s : null),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                if (_selectedDomain == DevelopmentalDomain.language) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Language skills',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      FilterChip(
                        label: const Text('All language skills'),
                        selected: _selectedLanguageSkill == null,
                        onSelected: (_) =>
                            setState(() => _selectedLanguageSkill = null),
                      ),
                      for (final skill in LanguageSkill.values)
                        FilterChip(
                          label: Text(skill.label),
                          selected: _selectedLanguageSkill == skill,
                          onSelected: (selected) => setState(
                            () => _selectedLanguageSkill = selected
                                ? skill
                                : null,
                          ),
                        ),
                    ],
                  ),
                ],
                if (_selectedDomain == DevelopmentalDomain.social) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Social skills',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      FilterChip(
                        label: const Text('All social skills'),
                        selected: _selectedSocialSkill == null,
                        onSelected: (_) =>
                            setState(() => _selectedSocialSkill = null),
                      ),
                      for (final skill in SocialSkill.values)
                        FilterChip(
                          label: Text(skill.label),
                          selected: _selectedSocialSkill == skill,
                          onSelected: (selected) => setState(
                            () =>
                                _selectedSocialSkill = selected ? skill : null,
                          ),
                        ),
                    ],
                  ),
                ],
                if (_selectedDomain == DevelopmentalDomain.emotional) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Emotional skills',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      FilterChip(
                        label: const Text('All emotional skills'),
                        selected: _selectedEmotionalSkill == null,
                        onSelected: (_) =>
                            setState(() => _selectedEmotionalSkill = null),
                      ),
                      for (final skill in EmotionalSkill.values)
                        FilterChip(
                          label: Text(skill.label),
                          selected: _selectedEmotionalSkill == skill,
                          onSelected: (selected) => setState(
                            () => _selectedEmotionalSkill = selected
                                ? skill
                                : null,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Notice what your child expresses, what happened before, and what helps them feel supported. Every child develops at their own pace.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),

                if (_selectedDomain == DevelopmentalDomain.physical) ...[
                  _PhysicalDevelopmentProgress(
                    childId: child.id,
                    currentBand: currentBand,
                    controller: widget.controller,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                if (filtered.isEmpty)
                  EmptyStateView(
                    icon: Icons.filter_alt_off_rounded,
                    title: 'No milestones match',
                    message: 'Try clearing a filter or switching to All ages.',
                    action: OutlinedButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _selectedBand = null;
                          _selectedDomain = null;
                          _selectedLanguageSkill = null;
                          _selectedSocialSkill = null;
                          _selectedEmotionalSkill = null;
                          _selectedStatus = null;
                        });
                      },
                      child: const Text('Reset Filters'),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCol = constraints.maxWidth >= 820;
                      if (!twoCol) {
                        return Column(
                          children: [
                            for (final m in filtered) ...[
                              MilestoneCard(
                                milestone: m,
                                progress: widget.controller.milestoneProgress(
                                  child.id,
                                  m.id,
                                ),
                                canEdit: canEdit,
                                showAgeBand: _selectedBand == null,
                                onTap: () => showMilestoneDetailSheet(
                                  context: context,
                                  controller: widget.controller,
                                  milestone: m,
                                ),
                                onCycleStatus: () => widget.controller
                                    .cycleMilestoneStatus(m.id),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                          ],
                        );
                      }

                      final width = (constraints.maxWidth - AppSpacing.sm) / 2;
                      return Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final m in filtered)
                            SizedBox(
                              width: width,
                              child: MilestoneCard(
                                milestone: m,
                                progress: widget.controller.milestoneProgress(
                                  child.id,
                                  m.id,
                                ),
                                canEdit: canEdit,
                                showAgeBand: _selectedBand == null,
                                onTap: () => showMilestoneDetailSheet(
                                  context: context,
                                  controller: widget.controller,
                                  milestone: m,
                                ),
                                onCycleStatus: () => widget.controller
                                    .cycleMilestoneStatus(m.id),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AgeBandReview extends StatelessWidget {
  const _AgeBandReview({
    super.key,
    required this.child,
    required this.band,
    required this.isCurrentBand,
    required this.controller,
  });

  final ChildProfile child;
  final AgeBand band;
  final bool isCurrentBand;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final milestones = MilestoneCatalog.forBand(band);
    final observations = controller
        .journalForChild(child.id)
        .where((entry) => child.currentAgeBand(now: entry.date) == band)
        .toList();
    final summaries = [
      for (final domain in DevelopmentalDomain.values)
        _AgeBandDomainSummary(
          domain: domain,
          achieved: milestones
              .where(
                (milestone) =>
                    milestone.domain == domain &&
                    controller
                            .milestoneProgress(child.id, milestone.id)
                            .status ==
                        MilestoneStatus.achieved,
              )
              .length,
          emerging: milestones
              .where(
                (milestone) =>
                    milestone.domain == domain &&
                    controller
                            .milestoneProgress(child.id, milestone.id)
                            .status ==
                        MilestoneStatus.emerging,
              )
              .length,
          notRecorded: milestones
              .where(
                (milestone) =>
                    milestone.domain == domain &&
                    controller
                            .milestoneProgress(child.id, milestone.id)
                            .status ==
                        MilestoneStatus.notStarted,
              )
              .length,
          observationCount: observations
              .where((entry) => entry.domain == domain)
              .length,
        ),
    ];
    final emergingAreas = summaries
        .where((summary) => summary.emerging > 0)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.fact_check_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Age-wise review',
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        '${isCurrentBand ? 'Current' : 'Selected'} age group • ${band.shortLabel}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Compare family observations with milestones often seen around this age.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer.withValues(
                  alpha: 0.55,
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Age ranges are general guides, not diagnostic tests. Children develop at different paces; a missing entry only means it has not been recorded here. Talk with your pediatrician if you have concerns.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 700 ? 2 : 1;
                final cardWidth =
                    (constraints.maxWidth - (columns - 1) * AppSpacing.xs) /
                    columns;
                return Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final summary in summaries)
                      SizedBox(
                        width: cardWidth,
                        child: _AgeBandDomainCard(summary: summary),
                      ),
                  ],
                );
              },
            ),
            if (emergingAreas.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                key: const ValueKey('age-review-observation-highlights'),
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.emerging.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  border: Border.all(
                    color: AppColors.emerging.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.visibility_outlined,
                          size: 18,
                          color: AppColors.emerging,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'Keep observing',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppColors.emerging,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'You marked emerging milestones in ${emergingAreas.map((area) => area.domain.label).join(', ')}. Notice how these skills show up in everyday moments; update a record whenever you learn more.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AgeBandDomainSummary {
  const _AgeBandDomainSummary({
    required this.domain,
    required this.achieved,
    required this.emerging,
    required this.notRecorded,
    required this.observationCount,
  });

  final DevelopmentalDomain domain;
  final int achieved;
  final int emerging;
  final int notRecorded;
  final int observationCount;
}

class _AgeBandDomainCard extends StatelessWidget {
  const _AgeBandDomainCard({required this.summary});

  final _AgeBandDomainSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = AppColors.domainColor(summary.domain, theme.brightness);

    return Container(
      key: ValueKey('age-review-domain-${summary.domain.name}'),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                AppColors.domainIcon(summary.domain),
                color: color,
                size: 18,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  summary.domain.label,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${summary.achieved} achieved • ${summary.emerging} emerging • ${summary.notRecorded} not recorded',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 2),
          Text(
            '${summary.observationCount} journal ${summary.observationCount == 1 ? 'observation' : 'observations'}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhysicalDevelopmentProgress extends StatelessWidget {
  const _PhysicalDevelopmentProgress({
    required this.childId,
    required this.currentBand,
    required this.controller,
  });

  final String childId;
  final AgeBand currentBand;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = AppColors.domainColor(
      DevelopmentalDomain.physical,
      theme.brightness,
    );
    final physicalMilestones = MilestoneCatalog.forDomain(
      DevelopmentalDomain.physical,
    );
    final progress = controller.progressForChild(childId);
    final achieved = physicalMilestones
        .where(
          (milestone) =>
              progress[milestone.id]?.status == MilestoneStatus.achieved,
        )
        .length;
    final emerging = physicalMilestones
        .where(
          (milestone) =>
              progress[milestone.id]?.status == MilestoneStatus.emerging,
        )
        .length;
    final toExplore = physicalMilestones.length - achieved - emerging;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.directions_run_rounded, color: color),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Physical development progress',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        'Birth to 5 years • $achieved of ${physicalMilestones.length} completed',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: physicalMilestones.isEmpty
                    ? 0
                    : achieved / physicalMilestones.length,
                minHeight: 8,
                backgroundColor: theme.colorScheme.surfaceContainer,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$emerging emerging • $toExplore to explore',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final band in AgeBand.values) ...[
                    _PhysicalAgeBandProgress(
                      band: band,
                      currentBand: currentBand,
                      controller: controller,
                      childId: childId,
                      color: color,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhysicalAgeBandProgress extends StatelessWidget {
  const _PhysicalAgeBandProgress({
    required this.band,
    required this.currentBand,
    required this.controller,
    required this.childId,
    required this.color,
  });

  final AgeBand band;
  final AgeBand currentBand;
  final AppController controller;
  final String childId;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final milestones = MilestoneCatalog.forBand(band)
        .where((milestone) => milestone.domain == DevelopmentalDomain.physical)
        .toList();
    final achieved = milestones
        .where(
          (milestone) =>
              controller.milestoneProgress(childId, milestone.id).status ==
              MilestoneStatus.achieved,
        )
        .length;
    final total = milestones.length;
    final isCurrent = band == currentBand;

    return Semantics(
      label:
          '${band.stageTitle}: $achieved of $total physical milestones achieved',
      child: Container(
        width: 92,
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(
          color: isCurrent
              ? color.withValues(alpha: 0.1)
              : theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          border: Border.all(
            color: isCurrent
                ? color.withValues(alpha: 0.55)
                : theme.colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(band.shortLabel, style: theme.textTheme.labelSmall),
            const SizedBox(height: 2),
            Text(
              '$achieved/$total done',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : achieved / total,
                minHeight: 5,
                backgroundColor: theme.colorScheme.surfaceContainer,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
