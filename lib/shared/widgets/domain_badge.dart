import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../features/milestones/domain/models.dart';

/// Compact pill identifying a developmental domain with matching icon & tint.
class DomainBadge extends StatelessWidget {
  const DomainBadge({super.key, required this.domain, this.compact = false});

  final DevelopmentalDomain domain;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.domainColor(domain, Theme.of(context).brightness);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            AppColors.domainIcon(domain),
            size: compact ? 13 : 15,
            color: color,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              domain.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Visual progress meter for a single developmental domain.
class DomainProgressBar extends StatelessWidget {
  const DomainProgressBar({
    super.key,
    required this.domain,
    required this.achieved,
    required this.emerging,
    required this.total,
    this.onTap,
  });

  final DevelopmentalDomain domain;
  final int achieved;
  final int emerging;
  final int total;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = AppColors.domainColor(domain, theme.brightness);
    final fraction = total == 0 ? 0.0 : achieved / total;
    final percent = (fraction * 100).round();
    final upcoming = (total - achieved - emerging).clamp(0, total);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    AppColors.domainIcon(domain),
                    size: 17,
                    color: color,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    domain.label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '$percent%',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xxs,
              children: [
                Text(
                  '$achieved / $total achieved',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (emerging > 0)
                  Text(
                    '$emerging emerging',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.emerging,
                    ),
                  ),
                if (upcoming > 0)
                  Text(
                    '$upcoming upcoming',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: theme.colorScheme.surfaceContainer,
                  valueColor: AlwaysStoppedAnimation(color),
                  semanticsLabel: '${domain.label} milestones achieved',
                  semanticsValue: '$percent%',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
