import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../core/security/permission_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/age_calculator.dart';
import '../../../shared/widgets/animated_entrance.dart';
import '../../../shared/widgets/child_avatar.dart';
import '../../../shared/widgets/child_selector_bar.dart';
import '../../../shared/widgets/domain_badge.dart';
import '../../../shared/widgets/growth_illustration.dart';
import '../../../shared/widgets/milestone_card.dart';
import '../../../shared/widgets/progress_ring.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/milestone_catalog.dart';
import '../domain/models.dart';
import 'milestone_detail_sheet.dart';

/// Home overview displaying active child stage, ring progress, domain meters,
/// quick metrics, and next milestones to watch.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onNavigateTab,
    required this.onOpenAddChild,
  });

  final AppController controller;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenAddChild;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final child = controller.activeChild;
    final band = child.currentAgeBand();
    final progressMap = controller.progressForChild(child.id);
    final bandMilestones = MilestoneCatalog.forBand(band);
    final totalAll = MilestoneCatalog.all.length;

    final achievedBand = bandMilestones
        .where((m) => progressMap[m.id]?.status == MilestoneStatus.achieved)
        .length;
    final emergingBand = bandMilestones
        .where((m) => progressMap[m.id]?.status == MilestoneStatus.emerging)
        .length;
    final achievedAll = MilestoneCatalog.all
        .where((m) => progressMap[m.id]?.status == MilestoneStatus.achieved)
        .length;
    final emergingAll = MilestoneCatalog.all
        .where((m) => progressMap[m.id]?.status == MilestoneStatus.emerging)
        .length;
    final journalCount = controller.journalForChild(child.id).length;
    final untrackedBand = bandMilestones.length - achievedBand - emergingBand;
    final recentActivities = <_DashboardActivity>[];
    for (final entry in controller.journalForChild(child.id)) {
      recentActivities.add(
        _DashboardActivity(
          date: entry.date,
          title: entry.title,
          detail: 'Journal • ${entry.domain.label}',
          icon: Icons.auto_stories_rounded,
          color: theme.colorScheme.secondary,
        ),
      );
    }
    for (final milestone in MilestoneCatalog.all) {
      final progress = progressMap[milestone.id];
      final updatedAt = progress?.updatedAt;
      if (progress == null || updatedAt == null) continue;
      recentActivities.add(
        _DashboardActivity(
          date: updatedAt,
          title: milestone.title,
          detail: 'Milestone • ${progress.status.label}',
          icon: switch (progress.status) {
            MilestoneStatus.achieved => Icons.check_circle_rounded,
            MilestoneStatus.emerging => Icons.auto_awesome_rounded,
            MilestoneStatus.notStarted => Icons.checklist_rounded,
          },
          color: AppColors.statusColor(progress.status, theme.brightness),
        ),
      );
    }
    recentActivities.sort((a, b) => b.date.compareTo(a.date));

    final upNext = bandMilestones
        .where((m) => progressMap[m.id]?.status != MilestoneStatus.achieved)
        .take(4)
        .toList();

    final isWide =
        MediaQuery.sizeOf(context).width >= AppSpacing.tabletBreakpoint;
    final canEdit = controller.can(AppPermission.updateMilestone);
    final canManageChildren = controller.can(AppPermission.manageChildren);
    final bandRatio = bandMilestones.isEmpty
        ? 0.0
        : achievedBand / bandMilestones.length;

    return SafeArea(
      child: ListView(
        children: [
          ResponsiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header
                AnimatedEntrance(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final heading = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome back, ${controller.activeCaregiver.name}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${child.name}\'s PlayPath',
                            style: theme.textTheme.headlineMedium,
                          ),
                        ],
                      );
                      final roleChip = _RoleChip(
                        role: controller.activeRole,
                        onTap: () => onNavigateTab(4),
                      );

                      if (constraints.maxWidth < 360) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            heading,
                            Align(
                              alignment: Alignment.centerRight,
                              child: roleChip,
                            ),
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: heading),
                          roleChip,
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const _GentleReminder(),
                const SizedBox(height: AppSpacing.md),

                // Child Selector Bar
                AnimatedEntrance(
                  delay: const Duration(milliseconds: 70),
                  child: ChildSelectorBar(
                    children: controller.children,
                    activeChildId: child.id,
                    onSelect: controller.selectChild,
                    onAddChild: canManageChildren ? onOpenAddChild : null,
                  ),
                ),
                if (child.isSample) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final message = Expanded(
                          child: Text(
                            'Exploring with sample profile ${child.name}. Add your own child anytime in Family.',
                            style: theme.textTheme.bodySmall,
                          ),
                        );
                        final addChildButton = TextButton(
                          onPressed: onOpenAddChild,
                          child: const Text('Add Child'),
                        );

                        if (constraints.maxWidth < 360) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.auto_awesome_outlined,
                                    size: 18,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  message,
                                ],
                              ),
                              if (canManageChildren)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: addChildButton,
                                ),
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_outlined,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            message,
                            if (canManageChildren) addChildButton,
                          ],
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),

                // Hero Progress Card
                AnimatedEntrance(
                  delay: const Duration(milliseconds: 130),
                  child: Card(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusLg,
                        ),
                        gradient: LinearGradient(
                          colors: [
                            AppColors.lavender.withValues(alpha: 0.13),
                            AppColors.mint.withValues(alpha: 0.09),
                            AppColors.peach.withValues(alpha: 0.08),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final showIllustration = constraints.maxWidth >= 1020;
                          return isWide
                              ? Row(
                                  children: [
                                    ProgressRing(
                                      progress: bandRatio,
                                      centerLabel:
                                          '${(bandRatio * 100).round()}%',
                                      centerSubtitle: 'noted so far',
                                      color: theme.colorScheme.primary,
                                    ),
                                    const SizedBox(width: AppSpacing.xl),
                                    Expanded(
                                      child: _HeroSummaryText(
                                        child: child,
                                        bandLabel: band.shortLabel,
                                        stageTitle: band.stageTitle,
                                        bandMilestones: bandMilestones,
                                        progressMap: progressMap,
                                        achievedBand: achievedBand,
                                        emergingBand: emergingBand,
                                        totalBand: bandMilestones.length,
                                        onViewMilestones: () =>
                                            onNavigateTab(1),
                                        onViewActivities: () =>
                                            onNavigateTab(2),
                                      ),
                                    ),
                                    if (showIllustration) ...[
                                      const SizedBox(width: AppSpacing.md),
                                      const GrowthIllustration(),
                                    ],
                                  ],
                                )
                              : Column(
                                  children: [
                                    ProgressRing(
                                      progress: bandRatio,
                                      centerLabel:
                                          '${(bandRatio * 100).round()}%',
                                      centerSubtitle: 'noted so far',
                                      color: theme.colorScheme.primary,
                                      size: 118,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    _HeroSummaryText(
                                      child: child,
                                      bandLabel: band.shortLabel,
                                      stageTitle: band.stageTitle,
                                      bandMilestones: bandMilestones,
                                      progressMap: progressMap,
                                      achievedBand: achievedBand,
                                      emergingBand: emergingBand,
                                      totalBand: bandMilestones.length,
                                      onViewMilestones: () => onNavigateTab(1),
                                      onViewActivities: () => onNavigateTab(2),
                                      centered: true,
                                    ),
                                  ],
                                );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Stats Grid
                AnimatedEntrance(
                  delay: const Duration(milliseconds: 210),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 680 ? 4 : 2;
                      final spacing = AppSpacing.sm;
                      final cardWidth =
                          (constraints.maxWidth - spacing * (cols - 1)) / cols;
                      final stats = [
                        StatCard(
                          label: 'Celebrated (0–5)',
                          value: '$achievedAll/$totalAll',
                          icon: Icons.check_circle_rounded,
                          color: AppColors.statusColor(
                            MilestoneStatus.achieved,
                            theme.brightness,
                          ),
                        ),
                        StatCard(
                          label: 'Emerging skills',
                          value: '$emergingAll',
                          icon: Icons.timelapse_rounded,
                          color: AppColors.statusColor(
                            MilestoneStatus.emerging,
                            theme.brightness,
                          ),
                        ),
                        StatCard(
                          label: 'Journal moments',
                          value: '$journalCount',
                          icon: Icons.auto_stories_rounded,
                          color: theme.colorScheme.secondary,
                        ),
                        StatCard(
                          label: 'Not noted yet',
                          value: '$untrackedBand',
                          icon: Icons.explore_rounded,
                          color: AppColors.peach,
                        ),
                      ];
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          for (final s in stats)
                            SizedBox(width: cardWidth, child: s),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // Two-column split on desktop/tablet: Domain Breakdown + Up Next
                AnimatedEntrance(
                  delay: const Duration(milliseconds: 280),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: _DomainOverviewCard(
                                childId: child.id,
                                ageBand: band,
                                controller: controller,
                                onDomainTap: () => onNavigateTab(1),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(
                              flex: 7,
                              child: _UpNextSection(
                                milestones: upNext,
                                controller: controller,
                                canEdit: canEdit,
                                onViewAll: () => onNavigateTab(1),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            _DomainOverviewCard(
                              childId: child.id,
                              ageBand: band,
                              controller: controller,
                              onDomainTap: () => onNavigateTab(1),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            _UpNextSection(
                              milestones: upNext,
                              controller: controller,
                              canEdit: canEdit,
                              onViewAll: () => onNavigateTab(1),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AnimatedEntrance(
                  delay: const Duration(milliseconds: 350),
                  child: _RecentActivitySection(
                    activities: recentActivities.take(4).toList(),
                    onViewJournal: () => onNavigateTab(3),
                  ),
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

class _HeroSummaryText extends StatelessWidget {
  const _HeroSummaryText({
    required this.child,
    required this.bandLabel,
    required this.stageTitle,
    required this.bandMilestones,
    required this.progressMap,
    required this.achievedBand,
    required this.emergingBand,
    required this.totalBand,
    required this.onViewMilestones,
    required this.onViewActivities,
    this.centered = false,
  });

  final ChildProfile child;
  final String bandLabel;
  final String stageTitle;
  final List<MilestoneItem> bandMilestones;
  final Map<String, MilestoneProgress> progressMap;
  final int achievedBand;
  final int emergingBand;
  final int totalBand;
  final VoidCallback onViewMilestones;
  final VoidCallback onViewActivities;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: centered ? WrapAlignment.center : WrapAlignment.start,
          children: [
            ChildAvatar(child: child, radius: 18),
            Chip(
              label: Text('$bandLabel • $stageTitle'),
              visualDensity: VisualDensity.compact,
            ),
            Chip(
              label: Text(child.formattedAge()),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          '$achievedBand of $totalBand stage milestones achieved',
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          _developmentSummary(
            child: child,
            stageTitle: stageTitle,
            bandMilestones: bandMilestones,
            progressMap: progressMap,
            achievedBand: achievedBand,
            emergingBand: emergingBand,
          ),
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: centered ? WrapAlignment.center : WrapAlignment.start,
          children: [
            FilledButton.icon(
              onPressed: onViewMilestones,
              icon: const Icon(Icons.checklist_rounded, size: 18),
              label: const Text('Track Milestones'),
            ),
            OutlinedButton.icon(
              onPressed: onViewActivities,
              icon: const Icon(Icons.toys_outlined, size: 18),
              label: const Text('Play Ideas'),
            ),
          ],
        ),
      ],
    );
  }
}

String _developmentSummary({
  required ChildProfile child,
  required String stageTitle,
  required List<MilestoneItem> bandMilestones,
  required Map<String, MilestoneProgress> progressMap,
  required int achievedBand,
  required int emergingBand,
}) {
  if (achievedBand == 0) {
    if (emergingBand == 0) {
      return 'Your notes for ${child.name}\'s ${stageTitle.toLowerCase()} stage are just starting. Pick one milestone or play idea to explore together.';
    }
    return 'You\'ve noticed $emergingBand emerging skill${emergingBand == 1 ? '' : 's'} in this stage. Keep following ${child.name}\'s pace—every small moment matters.';
  }

  final celebratedDomains = DevelopmentalDomain.values
      .where((domain) {
        return bandMilestones.any(
          (milestone) =>
              milestone.domain == domain &&
              progressMap[milestone.id]?.status == MilestoneStatus.achieved,
        );
      })
      .map((domain) => domain.label.toLowerCase())
      .toList();
  final domainSummary = celebratedDomains.length == 1
      ? celebratedDomains.single
      : '${celebratedDomains.take(celebratedDomains.length - 1).join(', ')}, and ${celebratedDomains.last}';
  final domainNote = ' You\'ve recorded celebrations in $domainSummary.';

  return 'Your notes show $achievedBand celebrated milestone${achievedBand == 1 ? '' : 's'} and $emergingBand emerging skill${emergingBand == 1 ? '' : 's'} in this stage.$domainNote ${child.name} sets the pace—every small moment counts.';
}

class _GentleReminder extends StatelessWidget {
  const _GentleReminder();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surface,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          gradient: LinearGradient(
            colors: [
              AppColors.lavender.withValues(alpha: 0.07),
              AppColors.mint.withValues(alpha: 0.08),
            ],
          ),
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.mint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: const Icon(
                Icons.spa_outlined,
                color: AppColors.mint,
                size: 21,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'A gentle reminder',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Age ranges are general guides, not a diagnosis. '
                    'Children learn at their own pace—record what feels '
                    'meaningful to your family.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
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

class _DomainOverviewCard extends StatelessWidget {
  const _DomainOverviewCard({
    required this.childId,
    required this.ageBand,
    required this.controller,
    required this.onDomainTap,
  });

  final String childId;
  final AgeBand ageBand;
  final AppController controller;
  final VoidCallback onDomainTap;

  @override
  Widget build(BuildContext context) {
    final progressMap = controller.progressForChild(childId);
    final comparisons = <_DomainProgressData>[];
    for (final domain in DevelopmentalDomain.values) {
      final milestones = MilestoneCatalog.all
          .where(
            (milestone) =>
                milestone.domain == domain &&
                milestone.ageBand.index <= ageBand.index,
          )
          .toList();
      final achieved = milestones
          .where(
            (milestone) =>
                progressMap[milestone.id]?.status == MilestoneStatus.achieved,
          )
          .length;
      final emerging = milestones
          .where(
            (milestone) =>
                progressMap[milestone.id]?.status == MilestoneStatus.emerging,
          )
          .length;
      comparisons.add(
        _DomainProgressData(
          domain: domain,
          achieved: achieved,
          emerging: emerging,
          total: milestones.length,
        ),
      );
    }
    comparisons.sort((a, b) {
      final percentOrder = b.fraction.compareTo(a.fraction);
      return percentOrder != 0
          ? percentOrder
          : a.domain.index.compareTo(b.domain.index);
    });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Growth by area',
              subtitle:
                  'Progress through ${ageBand.shortLabel} across five areas',
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Areas are ranked by completed percentage. Emerging milestones are shown separately.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final data in comparisons)
              DomainProgressBar(
                key: ValueKey('domain-progress-${data.domain.name}'),
                domain: data.domain,
                achieved: data.achieved,
                emerging: data.emerging,
                total: data.total,
                onTap: onDomainTap,
              ),
          ],
        ),
      ),
    );
  }
}

final class _DomainProgressData {
  const _DomainProgressData({
    required this.domain,
    required this.achieved,
    required this.emerging,
    required this.total,
  });

  final DevelopmentalDomain domain;
  final int achieved;
  final int emerging;
  final int total;

  double get fraction => total == 0 ? 0 : achieved / total;
}

class _RecentActivitySection extends StatelessWidget {
  const _RecentActivitySection({
    required this.activities,
    required this.onViewJournal,
  });

  final List<_DashboardActivity> activities;
  final VoidCallback onViewJournal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Recent activity',
          subtitle: 'Milestone updates and family journal moments',
          trailing: TextButton(
            onPressed: onViewJournal,
            child: const Text('View journal'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: activities.isEmpty
                ? Row(
                    children: [
                      Icon(
                        Icons.auto_stories_rounded,
                        color: theme.colorScheme.secondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      const Expanded(
                        child: Text(
                          'Your family moments and milestone updates will appear here.',
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      for (var index = 0; index < activities.length; index++)
                        _RecentActivityTile(
                          activity: activities[index],
                          showDivider: index < activities.length - 1,
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _RecentActivityTile extends StatelessWidget {
  const _RecentActivityTile({
    required this.activity,
    required this.showDivider,
  });

  final _DashboardActivity activity;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: activity.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(activity.icon, color: activity.color, size: 20),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activity.detail,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                _activityDateLabel(context, activity.date),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1),
      ],
    );
  }
}

class _DashboardActivity {
  const _DashboardActivity({
    required this.date,
    required this.title,
    required this.detail,
    required this.icon,
    required this.color,
  });

  final DateTime date;
  final String title;
  final String detail;
  final IconData icon;
  final Color color;
}

String _activityDateLabel(BuildContext context, DateTime date) {
  final localDate = date.toLocal();
  final daysAgo = DateUtils.dateOnly(DateTime.now())
      .difference(DateUtils.dateOnly(localDate))
      .inDays;
  if (daysAgo == 0) return 'Today';
  if (daysAgo == 1) return 'Yesterday';
  if (daysAgo > 1 && daysAgo < 7) return '$daysAgo days ago';
  return MaterialLocalizations.of(context).formatShortDate(localDate);
}

class _UpNextSection extends StatelessWidget {
  const _UpNextSection({
    required this.milestones,
    required this.controller,
    required this.canEdit,
    required this.onViewAll,
  });

  final List<MilestoneItem> milestones;
  final AppController controller;
  final bool canEdit;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Next to Watch',
          subtitle: 'Current age-band highlights',
          trailing: TextButton(
            onPressed: onViewAll,
            child: const Text('View all'),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (milestones.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  Icon(
                    Icons.celebration_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'All milestones in this stage are marked achieved! Explore the next age band whenever you\'re ready.',
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (final item in milestones) ...[
            MilestoneCard(
              milestone: item,
              progress: controller.milestoneProgress(
                controller.activeChild.id,
                item.id,
              ),
              canEdit: canEdit,
              onTap: () => showMilestoneDetailSheet(
                context: context,
                controller: controller,
                milestone: item,
              ),
              onCycleStatus: () => controller.cycleMilestoneStatus(item.id),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.role, required this.onTap});
  final CaregiverRole role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ActionChip(
      avatar: Icon(
        Icons.shield_outlined,
        size: 16,
        color: theme.colorScheme.primary,
      ),
      label: Text(role.label),
      onPressed: onTap,
    );
  }
}
