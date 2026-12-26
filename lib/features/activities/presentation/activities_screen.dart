import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../core/error/result.dart';
import '../../../core/security/permission_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/age_calculator.dart';
import '../../../shared/widgets/domain_badge.dart';
import '../../../shared/widgets/state_views.dart';
import '../domain/learning_game.dart';
import '../../milestones/data/play_activities_catalog.dart';
import '../../milestones/domain/models.dart';
import '../domain/daily_activity_planner.dart';
import 'interactive_games_section.dart';

/// Screen-free, household-material play ideas matched to the child's age band.
class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  AgeBand? _bandFilter;
  DevelopmentalDomain? _domainFilter;
  ActivityKind? _kindFilter;
  ActivityDifficulty? _difficultyFilter;
  String? _lastChildId;
  AgeBand? _lastCurrentBand;
  bool _favoritesOnly = false;
  bool _completedOnly = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final child = widget.controller.activeChild;
    final currentBand = child.currentAgeBand();
    final now = DateTime.now();
    final dailyActivities = DailyActivityPlanner.suggest(
      childId: child.id,
      ageBand: currentBand,
      date: now,
    );
    final completedCount =
        PlayActivitiesCatalog.all
            .where(
              (activity) =>
                  widget.controller.isActivityCompleted(child.id, activity.id),
            )
            .length +
        LearningGame.values
            .where(
              (game) =>
                  widget.controller.isActivityCompleted(child.id, game.id),
            )
            .length;
    if (_lastChildId != child.id || _lastCurrentBand != currentBand) {
      if (_lastCurrentBand != null && _bandFilter == _lastCurrentBand) {
        _bandFilter = currentBand;
      }
      _lastChildId = child.id;
      _lastCurrentBand = currentBand;
    }

    final items = PlayActivitiesCatalog.all.where((act) {
      if (_favoritesOnly && !widget.controller.isActivityFavorite(act.id)) {
        return false;
      }
      if (_bandFilter != null && act.ageBand != _bandFilter) return false;
      if (_domainFilter != null && act.domain != _domainFilter) return false;
      if (_kindFilter != null && act.kind != _kindFilter) return false;
      if (_difficultyFilter != null && act.difficulty != _difficultyFilter) {
        return false;
      }
      if (_completedOnly &&
          !widget.controller.isActivityCompleted(child.id, act.id)) {
        return false;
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
                  title: 'Activity Library',
                  subtitle:
                      'Games, stories, drawing & movement for ${child.name} • Best for ${currentBand.shortLabel}',
                  icon: Icons.toys_rounded,
                ),
                const SizedBox(height: AppSpacing.xs),
                InteractiveGamesSection(controller: widget.controller),
                const SizedBox(height: AppSpacing.md),
                _DailyActivityPlanCard(
                  childName: child.name,
                  ageBand: currentBand,
                  date: now,
                  activities: dailyActivities,
                ),
                const SizedBox(height: AppSpacing.md),
                _ActivityProgressSummary(
                  completedCount: completedCount,
                  totalCount:
                      PlayActivitiesCatalog.all.length +
                      LearningGame.values.length,
                ),
                const SizedBox(height: AppSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        avatar: Icon(
                          _favoritesOnly
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: 16,
                        ),
                        label: const Text('Saved'),
                        selected: _favoritesOnly,
                        onSelected: (v) => setState(() => _favoritesOnly = v),
                      ),
                      const SizedBox(width: 6),
                      FilterChip(
                        avatar: const Icon(
                          Icons.check_circle_outline,
                          size: 16,
                        ),
                        label: const Text('Completed'),
                        selected: _completedOnly,
                        onSelected: (v) => setState(() => _completedOnly = v),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: const Text('All ages'),
                        selected: _bandFilter == null,
                        onSelected: (_) => setState(() => _bandFilter = null),
                      ),
                      const SizedBox(width: 6),
                      ChoiceChip(
                        label: Text('Best for ${currentBand.shortLabel}'),
                        selected: _bandFilter == currentBand,
                        onSelected: (_) =>
                            setState(() => _bandFilter = currentBand),
                      ),
                      const SizedBox(width: 6),
                      for (final band in AgeBand.values)
                        if (band != currentBand) ...[
                          ChoiceChip(
                            label: Text(band.shortLabel),
                            selected: _bandFilter == band,
                            onSelected: (_) =>
                                setState(() => _bandFilter = band),
                          ),
                          const SizedBox(width: 6),
                        ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All activity types'),
                        selected: _kindFilter == null,
                        onSelected: (_) => setState(() => _kindFilter = null),
                      ),
                      const SizedBox(width: 6),
                      for (final kind in ActivityKind.values) ...[
                        FilterChip(
                          label: Text(kind.label),
                          selected: _kindFilter == kind,
                          onSelected: (selected) => setState(
                            () => _kindFilter = selected ? kind : null,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Choose a level that feels right and follow your child\'s pace.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All difficulty levels'),
                        selected: _difficultyFilter == null,
                        onSelected: (_) =>
                            setState(() => _difficultyFilter = null),
                      ),
                      const SizedBox(width: 6),
                      for (final difficulty in ActivityDifficulty.values) ...[
                        FilterChip(
                          label: Text(difficulty.label),
                          selected: _difficultyFilter == difficulty,
                          onSelected: (selected) => setState(
                            () => _difficultyFilter = selected
                                ? difficulty
                                : null,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All play areas'),
                        selected: _domainFilter == null,
                        onSelected: (_) => setState(() => _domainFilter = null),
                      ),
                      const SizedBox(width: 6),
                      for (final domain in DevelopmentalDomain.values) ...[
                        FilterChip(
                          label: Text(domain.label),
                          selected: _domainFilter == domain,
                          onSelected: (selected) => setState(
                            () => _domainFilter = selected ? domain : null,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                if (_domainFilter == DevelopmentalDomain.language) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Listening • understanding • speaking • communication',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (_domainFilter == DevelopmentalDomain.social) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Interaction • sharing • cooperation • relationships',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (_domainFilter == DevelopmentalDomain.emotional) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Emotion recognition • expression • confidence • self-regulation',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                if (items.isEmpty)
                  EmptyStateView(
                    icon: Icons.toys_outlined,
                    title: _favoritesOnly
                        ? 'No saved activities yet'
                        : 'No activities match',
                    message: _favoritesOnly
                        ? 'Tap the bookmark icon on any activity to keep it handy.'
                        : 'Try changing the age, category, difficulty, or completion filters.',
                    action: OutlinedButton(
                      onPressed: () => setState(() {
                        _favoritesOnly = false;
                        _completedOnly = false;
                        _bandFilter = null;
                        _domainFilter = null;
                        _kindFilter = null;
                        _difficultyFilter = null;
                      }),
                      child: const Text('Show All Activities'),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 900 ? 2 : 1;
                      final cardWidth = cols == 1
                          ? constraints.maxWidth
                          : (constraints.maxWidth - AppSpacing.md) / 2;
                      return Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.md,
                        children: [
                          for (final act in items)
                            SizedBox(
                              width: cardWidth,
                              child: _ActivityCard(
                                key: ValueKey('${child.id}_${act.id}'),
                                activity: act,
                                isFavorite: widget.controller
                                    .isActivityFavorite(act.id),
                                isCompleted: widget.controller
                                    .isActivityCompleted(child.id, act.id),
                                canComplete: widget.controller.can(
                                  AppPermission.updateMilestone,
                                ),
                                onToggleFavorite: () => widget.controller
                                    .toggleFavoriteActivity(act.id),
                                onToggleCompletion: () =>
                                    widget.controller.toggleActivityCompletion(
                                      childId: child.id,
                                      activityId: act.id,
                                    ),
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

class _DailyActivityPlanCard extends StatelessWidget {
  const _DailyActivityPlanCard({
    required this.childName,
    required this.ageBand,
    required this.date,
    required this.activities,
  });

  final String childName;
  final AgeBand ageBand;
  final DateTime date;
  final List<PlayActivity> activities;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalMinutes = activities.fold<int>(
      0,
      (total, activity) => total + activity.durationMinutes,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: Icon(
                    Icons.today_rounded,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Today's learning plan",
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        MaterialLocalizations.of(context)
                            .formatMediumDate(date),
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
              'Personalized for $childName • ${ageBand.shortLabel}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${activities.length} ideas • about $totalMinutes minutes of play',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (activities.isEmpty)
              const Text('New activity ideas are coming soon.')
            else
              for (var index = 0; index < activities.length; index++) ...[
                if (index > 0) const SizedBox(height: AppSpacing.sm),
                _DailyPlanActivity(activity: activities[index]),
              ],
          ],
        ),
      ),
    );
  }
}

class _DailyPlanActivity extends StatelessWidget {
  const _DailyPlanActivity({required this.activity});

  final PlayActivity activity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      key: ValueKey('daily-plan-${activity.id}'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  activity.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${activity.durationMinutes} min',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          DomainBadge(domain: activity.domain, compact: true),
          const SizedBox(height: AppSpacing.xs),
          Text(
            activity.summary,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            "What you'll need",
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(activity.materials.join(' • ')),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Try it together',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (var index = 0; index < activity.steps.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${index + 1}. ',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      activity.steps[index],
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ActivityProgressSummary extends StatelessWidget {
  const _ActivityProgressSummary({
    required this.completedCount,
    required this.totalCount,
  });

  final int completedCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = totalCount == 0 ? 0.0 : completedCount / totalCount;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Play progress',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '$completedCount of $totalCount activities complete',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: theme.colorScheme.surfaceContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends StatefulWidget {
  const _ActivityCard({
    super.key,
    required this.activity,
    required this.isFavorite,
    required this.isCompleted,
    required this.canComplete,
    required this.onToggleFavorite,
    required this.onToggleCompletion,
  });

  final PlayActivity activity;
  final bool isFavorite;
  final bool isCompleted;
  final bool canComplete;
  final VoidCallback onToggleFavorite;
  final Future<Result<void>> Function() onToggleCompletion;

  @override
  State<_ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<_ActivityCard> {
  final Set<int> _completedSteps = {};

  Future<void> _toggleCompletion() async {
    final wasCompleted = widget.isCompleted;
    final result = await widget.onToggleCompletion();
    if (!mounted) return;
    result.when(
      success: (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasCompleted
                ? 'Activity moved back to your list.'
                : 'Activity complete! Great work together.',
          ),
        ),
      ),
      failure: (failure) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failure.message))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activity = widget.activity;
    final isCognitive = activity.domain == DevelopmentalDomain.cognitive;
    final stepProgress = activity.steps.isEmpty
        ? 0.0
        : _completedSteps.length / activity.steps.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      DomainBadge(domain: activity.domain, compact: true),
                      Chip(
                        avatar: Icon(_kindIcon(activity.kind), size: 14),
                        label: Text(activity.kind.label),
                        visualDensity: VisualDensity.compact,
                      ),
                      Chip(
                        label: Text(activity.ageBand.shortLabel),
                        visualDensity: VisualDensity.compact,
                      ),
                      Chip(
                        avatar: const Icon(Icons.trending_up_rounded, size: 14),
                        label: Text('${activity.difficulty.label} level'),
                        visualDensity: VisualDensity.compact,
                      ),
                      Chip(
                        avatar: const Icon(Icons.schedule_rounded, size: 14),
                        label: Text('${activity.durationMinutes} min'),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: widget.isFavorite
                      ? 'Remove bookmark'
                      : 'Save play idea',
                  onPressed: widget.onToggleFavorite,
                  icon: Icon(
                    widget.isFavorite
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: widget.isFavorite ? theme.colorScheme.primary : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(activity.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              activity.summary,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'What you need: ${activity.materials.join(' • ')}',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (isCognitive) ...[
              Text('Try it together', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                '${_completedSteps.length} of ${activity.steps.length} steps explored',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: stepProgress,
                  minHeight: 6,
                  backgroundColor: theme.colorScheme.surfaceContainer,
                  valueColor: AlwaysStoppedAnimation(
                    AppColors.domainColor(
                      DevelopmentalDomain.cognitive,
                      theme.brightness,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              for (var i = 0; i < activity.steps.length; i++)
                CheckboxListTile(
                  key: ValueKey('activity-step-${activity.id}-$i'),
                  value: _completedSteps.contains(i),
                  onChanged: (completed) {
                    setState(() {
                      if (completed ?? false) {
                        _completedSteps.add(i);
                      } else {
                        _completedSteps.remove(i);
                      }
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  title: Text(
                    activity.steps[i],
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              if (activity.steps.isNotEmpty &&
                  _completedSteps.length == activity.steps.length)
                Text(
                  'All steps explored! Great thinking together.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.domainColor(
                      DevelopmentalDomain.cognitive,
                      theme.brightness,
                    ),
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ] else
              for (var i = 0; i < activity.steps.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${i + 1}. ',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          activity.steps[i],
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: Tooltip(
                message: widget.canComplete
                    ? widget.isCompleted
                          ? 'Move this activity back to your list'
                          : 'Mark this activity complete'
                    : 'You do not have permission to update activity progress',
                child: OutlinedButton.icon(
                  key: ValueKey('complete-activity-${activity.id}'),
                  onPressed: widget.canComplete ? _toggleCompletion : null,
                  icon: Icon(
                    widget.isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                  ),
                  label: Text(
                    widget.isCompleted
                        ? 'Completed · Tap to undo'
                        : 'Mark complete',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _kindIcon(ActivityKind kind) => switch (kind) {
    ActivityKind.games => Icons.sports_esports_outlined,
    ActivityKind.storytelling => Icons.auto_stories_outlined,
    ActivityKind.drawing => Icons.draw_outlined,
    ActivityKind.simpleExercises => Icons.directions_run_rounded,
  };
}
