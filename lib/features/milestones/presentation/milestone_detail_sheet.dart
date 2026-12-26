import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../core/security/input_validator.dart';
import '../../../core/security/permission_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/domain_badge.dart';
import '../../../shared/widgets/state_views.dart';
import '../domain/models.dart';

/// Opens a clean modal sheet to view play tips, pediatrician guidance, update
/// milestone status, date achieved, and private caregiver notes.
Future<void> showMilestoneDetailSheet({
  required BuildContext context,
  required AppController controller,
  required MilestoneItem milestone,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) =>
        _MilestoneDetailSheet(controller: controller, milestone: milestone),
  );
}

class _MilestoneDetailSheet extends StatefulWidget {
  const _MilestoneDetailSheet({
    required this.controller,
    required this.milestone,
  });

  final AppController controller;
  final MilestoneItem milestone;

  @override
  State<_MilestoneDetailSheet> createState() => _MilestoneDetailSheetState();
}

class _MilestoneDetailSheetState extends State<_MilestoneDetailSheet> {
  late MilestoneStatus _status;
  late DateTime? _achievedDate;
  late TextEditingController _noteController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final current = widget.controller.milestoneProgress(
      widget.controller.activeChild.id,
      widget.milestone.id,
    );
    _status = current.status;
    _achievedDate = current.achievedDate ?? DateTime.now();
    _noteController = TextEditingController(text: current.note);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final result = await widget.controller.updateMilestoneProgress(
      childId: widget.controller.activeChild.id,
      milestoneId: widget.milestone.id,
      status: _status,
      achievedDate: _status == MilestoneStatus.achieved ? _achievedDate : null,
      note: _noteController.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    result.when(
      success: (_) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saved "${widget.milestone.title}" as ${_status.label}.',
            ),
          ),
        );
      },
      failure: (err) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err.message)));
      },
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _achievedDate ?? now,
      firstDate: widget.controller.activeChild.birthDate,
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _achievedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canEdit = widget.controller.can(AppPermission.updateMilestone);
    final m = widget.milestone;
    final dateFmt = DateFormat.yMMMd();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.sm,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                DomainBadge(domain: m.domain),
                if (m.languageSkill != null)
                  Chip(label: Text(m.languageSkill!.label)),
                if (m.socialSkill != null)
                  Chip(label: Text(m.socialSkill!.label)),
                if (m.emotionalSkill != null)
                  Chip(label: Text(m.emotionalSkill!.label)),
                Chip(
                  label: Text(m.ageBand.shortLabel),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(m.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              m.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (!canEdit) ...[
              RoleGuardBanner(
                message: widget.controller.denialMessage(
                  AppPermission.updateMilestone,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Text('Progress Status', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<MilestoneStatus>(
              segments: [
                for (final s in MilestoneStatus.values)
                  ButtonSegment(
                    value: s,
                    label: Text(s.label),
                    icon: Icon(AppColors.statusIcon(s), size: 17),
                  ),
              ],
              selected: {_status},
              onSelectionChanged: canEdit
                  ? (set) => setState(() => _status = set.first)
                  : null,
            ),
            if (m.domain == DevelopmentalDomain.emotional) ...[
              const SizedBox(height: AppSpacing.md),
              _InfoTipCard(
                icon: Icons.edit_note_rounded,
                title: 'A gentle observation prompt',
                body: 'What feeling did you notice? What happened just before, and what helped your child feel supported?',
                color: AppColors.domainColor(
                  DevelopmentalDomain.emotional,
                  theme.brightness,
                ),
              ),
            ],
            if (_status == MilestoneStatus.achieved) ...[
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: canEdit ? _pickDate : null,
                icon: const Icon(Icons.event_rounded, size: 18),
                label: Text(
                  'Achieved on ${dateFmt.format(_achievedDate ?? DateTime.now())}',
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _noteController,
              enabled: canEdit,
              maxLines: 3,
              maxLength: InputValidator.maxNoteLength,
              decoration: InputDecoration(
                labelText: 'Caregiver observation note',
                hintText: m.domain == DevelopmentalDomain.emotional
                    ? 'e.g., Felt frustrated at cleanup; a song helped.'
                    : 'Add a quick memory or context for your pediatrician...',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _InfoTipCard(
              icon: Icons.toys_outlined,
              title: 'Play idea to support this skill',
              body: m.playTip,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: AppSpacing.sm),
            _InfoTipCard(
              icon: Icons.medical_information_outlined,
              title: 'When to chat with your pediatrician',
              body:
                  '${m.pediatricianNote} (Informational only — not a diagnosis.)',
              color: theme.colorScheme.secondary,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ),
                if (canEdit) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save Update'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTipCard extends StatelessWidget {
  const _InfoTipCard({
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
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(color: color),
                ),
                const SizedBox(height: 3),
                Text(body, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
