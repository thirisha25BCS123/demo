import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../features/milestones/domain/models.dart';
import 'child_avatar.dart';

/// Horizontal active-child switcher allowing parents with multiple children to
/// jump effortlessly between ages 0–5 timelines.
class ChildSelectorBar extends StatelessWidget {
  const ChildSelectorBar({
    super.key,
    required this.children,
    required this.activeChildId,
    required this.onSelect,
    this.onAddChild,
  });

  final List<ChildProfile> children;
  final String activeChildId;
  final ValueChanged<String> onSelect;
  final VoidCallback? onAddChild;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final child in children) ...[
            _ChildPill(
              child: child,
              selected: child.id == activeChildId,
              onTap: () => onSelect(child.id),
            ),
            const SizedBox(width: 8),
          ],
          if (onAddChild != null)
            ActionChip(
              avatar: Icon(
                Icons.add_rounded,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              label: const Text('Add child'),
              onPressed: onAddChild,
            ),
        ],
      ),
    );
  }
}

class _ChildPill extends StatelessWidget {
  const _ChildPill({
    required this.child,
    required this.selected,
    required this.onTap,
  });

  final ChildProfile child;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final avatarColor = AppColors.avatarColor(child.avatarColorIndex);
    final border = selected ? avatarColor : theme.colorScheme.outlineVariant;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(6, 5, 14, 5),
          decoration: BoxDecoration(
            color: selected
                ? avatarColor.withValues(alpha: 0.14)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border, width: selected ? 1.5 : 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ChildAvatar(child: child, radius: 14),
              const SizedBox(width: AppSpacing.xs),
              Text(
                child.name,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                child.formattedAge(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
