import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../core/security/input_validator.dart';
import '../../../core/security/permission_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/age_calculator.dart';
import '../../../shared/widgets/child_avatar.dart';
import '../../../shared/widgets/state_views.dart';
import '../../milestones/domain/models.dart';
import '../../reminders/domain/reminder_scheduler.dart';
import 'pin_setup_dialog.dart';
import 'reminder_preferences_card.dart';

/// Shared dialog used by both Dashboard and Settings to add or edit a child.
Future<void> showChildProfileDialog({
  required BuildContext context,
  required AppController controller,
  ChildProfile? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) =>
        _ChildProfileDialog(controller: controller, existing: existing),
  );
}

/// Family profiles, caregiver RBAC roles, security controls, integrity checks,
/// audit log, export, theme settings, and architecture status panel.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    this.reminderScheduler,
  });
  final AppController controller;
  final ReminderScheduler? reminderScheduler;

  Future<void> _showExportDialog(BuildContext context) async {
    final result = await controller.buildSanitizedExportJson();
    if (!context.mounted) return;
    result.when(
      success: (jsonText) {
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Privacy-Safe Data Export'),
            content: SizedBox(
              width: 520,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Exports include child profile photos and family details; share them carefully. Credentials, PIN hashes, salts, and encryption keys are excluded.',
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 220,
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        jsonText,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
              FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: jsonText));
                  if (ctx.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Export JSON copied to clipboard.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Copy JSON'),
              ),
            ],
          ),
        );
      },
      failure: (err) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err.message)));
      },
    );
  }

  Future<void> _showAuditLogDialog(BuildContext context) async {
    final fmt = DateFormat('MMM d, HH:mm');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Security & Activity Audit Log'),
        content: SizedBox(
          width: 480,
          height: 340,
          child: controller.auditLog.isEmpty
              ? const Center(child: Text('No events recorded yet.'))
              : ListView.separated(
                  itemCount: controller.auditLog.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final e = controller.auditLog[index];
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history_rounded, size: 18),
                      title: Text(e.type.label),
                      subtitle: Text(e.summary),
                      trailing: Text(
                        '${e.actorRole}\n${fmt.format(e.timestamp.toLocal())}',
                        textAlign: TextAlign.right,
                        style: Theme.of(ctx).textTheme.labelSmall,
                      ),
                    );
                  },
                ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _logoutParent(BuildContext context) async {
    final result = await controller.logoutParent();
    if (!context.mounted) return;
    result.when(
      success: (_) {},
      failure: (error) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(error.message))),
    );
  }

  Future<void> _confirmDeleteChild(
    BuildContext context,
    ChildProfile child,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove ${child.name}’s profile?'),
        content: const Text(
          'This permanently removes the child’s milestones, observations, and activity history from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove profile'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await controller.deleteChild(child.id);
    if (!context.mounted) return;
    result.when(
      success: (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${child.name}’s profile was removed.')),
      ),
      failure: (error) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(error.message))),
    );
  }

  Future<void> _confirmRemoveCaregiver(
    BuildContext context,
    CaregiverMember member,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove ${member.name}?'),
        content: const Text(
          'They will no longer be available in this family circle on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove caregiver'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await controller.removeCaregiver(member.id);
    if (!context.mounted) return;
    result.when(
      success: (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${member.name} was removed from the circle.')),
      ),
      failure: (error) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(error.message))),
    );
  }

  Future<void> _confirmResetData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset this workspace?'),
        content: const Text(
          'This replaces local family records with sample data and clears the app lock. Export anything you want to keep first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset workspace'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await controller.resetToDemoData();
    if (!context.mounted) return;
    result.when(
      success: (_) => ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sample workspace restored.')),
      ),
      failure: (error) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(error.message))),
    );
  }

  Future<void> _showAddCaregiverDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _AddCaregiverDialog(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canManageChildren = controller.can(AppPermission.manageChildren);
    final canDeleteChild = controller.can(AppPermission.deleteChild);
    final canManageCaregivers = controller.can(AppPermission.manageCaregivers);
    final canManageSecurity = controller.can(AppPermission.manageSecurity);
    final canExport = controller.can(AppPermission.exportData);
    final canReset = controller.can(AppPermission.resetData);
    final appLockEnabled =
        controller.hasPin && controller.preferences.appLockEnabled;
    final report = controller.lastIntegrityReport;

    return SafeArea(
      child: ListView(
        children: [
          ResponsiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PageIntro(
                  title: 'Family & Security',
                  subtitle: 'Manage child profiles, caregiver roles, local encryption, and privacy controls.',
                  icon: Icons.family_restroom_rounded,
                ),
                const SizedBox(height: AppSpacing.lg),

                // ── Children Profiles ────────────────────────────────────────
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(
                          title: 'Children (Ages 0–5)',
                          subtitle: 'Tap a child to switch active timeline',
                          trailing: canManageChildren
                              ? FilledButton.tonalIcon(
                                  onPressed: () => showChildProfileDialog(
                                    context: context,
                                    controller: controller,
                                  ),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Add Child'),
                                )
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        for (final child in controller.children) ...[
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: ChildAvatar(child: child, radius: 20),
                            title: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 0,
                              children: [
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 130,
                                  ),
                                  child: Text(
                                    child.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (child.id == controller.activeChild.id) ...[
                                  const Chip(
                                    label: Text('Active'),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                                if (child.isSample) ...[
                                  const Chip(
                                    label: Text('Sample'),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              '${child.formattedAge()} • ${child.currentAgeBand().stageTitle}',
                            ),
                            onTap: () => controller.selectChild(child.id),
                            trailing: Wrap(
                              spacing: 2,
                              children: [
                                if (canManageChildren)
                                  IconButton(
                                    tooltip: 'Edit profile',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 20,
                                    ),
                                    onPressed: () => showChildProfileDialog(
                                      context: context,
                                      controller: controller,
                                      existing: child,
                                    ),
                                  ),
                                if (canDeleteChild &&
                                    controller.children.length > 1)
                                  IconButton(
                                    tooltip: 'Remove profile',
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        _confirmDeleteChild(context, child),
                                  ),
                              ],
                            ),
                          ),
                          const Divider(),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // ── Caregivers & Role-Based Access ───────────────────────────
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(
                          title: 'Caregiver Circle & RBAC',
                          subtitle: 'Switch active caregiver to preview role permissions',
                          trailing: canManageCaregivers
                              ? FilledButton.tonalIcon(
                                  onPressed: () =>
                                      _showAddCaregiverDialog(context),
                                  icon: const Icon(
                                    Icons.person_add_outlined,
                                    size: 18,
                                  ),
                                  label: const Text('Add'),
                                )
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        RadioGroup<String>(
                          groupValue: controller.activeCaregiver.id,
                          onChanged: (id) {
                            if (id != null) {
                              controller.switchActiveCaregiver(id);
                            }
                          },
                          child: Column(
                            children: [
                              for (final member in controller.caregivers)
                                RadioListTile<String>(
                                  contentPadding: EdgeInsets.zero,
                                  value: member.id,
                                  title: Text(
                                    '${member.name} (${member.relationship})',
                                  ),
                                  subtitle: Text(
                                    '${member.role.label} • ${member.role.description}',
                                  ),
                                  secondary:
                                      canManageCaregivers &&
                                          member.role != CaregiverRole.owner
                                      ? IconButton(
                                          tooltip: 'Remove caregiver',
                                          onPressed: () =>
                                              _confirmRemoveCaregiver(
                                                context,
                                                member,
                                              ),
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                          ),
                                        )
                                      : Chip(
                                          label: Text(member.role.label),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                ),
                            ],
                          ),
                        ),
                        const Divider(height: 20),
                        Text(
                          'Active Role Permissions (${controller.activeRole.label})',
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final perm in AppPermission.values)
                              Chip(
                                avatar: Icon(
                                  controller.can(perm)
                                      ? Icons.check_circle_rounded
                                      : Icons.block_rounded,
                                  size: 14,
                                  color: controller.can(perm)
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                                label: Text(_permissionLabel(perm)),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // ── Security & Privacy Foundation ────────────────────────────
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(
                          title: 'Security & Privacy Foundation',
                          subtitle:
                              'Env: ${controller.config.environmentLabel} • Schema v${controller.schemaVersion}',
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(Icons.pin_outlined),
                          title: const Text('4-Digit App Lock PIN'),
                          subtitle: Text(
                            appLockEnabled
                                ? 'Active — PBKDF2-SHA256 hash in secure storage'
                                : controller.hasPin
                                ? 'Off — a saved PIN remains in secure storage'
                                : 'Off — add an optional caregiver lock screen',
                          ),
                          value: appLockEnabled,
                          onChanged: !canManageSecurity
                              ? null
                              : (enable) {
                                  if (enable) {
                                    showEnablePinDialog(context, controller);
                                  } else {
                                    showDisablePinDialog(context, controller);
                                  }
                                },
                        ),
                        if (controller.hasPin &&
                            controller.preferences.appLockEnabled)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton.icon(
                              onPressed: controller.lockNow,
                              icon: const Icon(
                                Icons.lock_outline_rounded,
                                size: 16,
                              ),
                              label: const Text('Lock App Now'),
                            ),
                          ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.logout_rounded),
                          title: const Text('Log out'),
                          subtitle: const Text(
                            'Sign out and require your account password next time.',
                          ),
                          trailing: OutlinedButton(
                            onPressed: () => _logoutParent(context),
                            child: const Text('Log out'),
                          ),
                        ),
                        const Divider(height: 20),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            report?.isValid ?? true
                                ? Icons.verified_user_rounded
                                : Icons.gpp_maybe_rounded,
                            color: report?.isValid ?? true
                                ? theme.colorScheme.primary
                                : theme.colorScheme.error,
                          ),
                          title: const Text('Storage Encryption (AES-256-GCM)'),
                          subtitle: Text(
                            report?.message ??
                                'Tap verify to check stored payload.',
                          ),
                          trailing: OutlinedButton(
                            onPressed: () async {
                              final res = await controller.runIntegrityCheck();
                              if (!context.mounted) return;
                              res.when(
                                success: (r) => ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                      SnackBar(content: Text(r.message)),
                                    ),
                                failure: (e) => ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                      SnackBar(content: Text(e.message)),
                                    ),
                              );
                            },
                            child: const Text('Verify'),
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.security_rounded),
                          title: const Text('Secure Key Backend'),
                          subtitle: Text(controller.secureBackendLabel),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.history_rounded),
                          title: const Text('Audit Log'),
                          subtitle: Text(
                            '${controller.auditLog.length} privacy-safe events recorded',
                          ),
                          trailing: TextButton(
                            onPressed: () => _showAuditLogDialog(context),
                            child: const Text('View'),
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.download_outlined),
                          title: const Text('Export Family Records (JSON)'),
                          subtitle: const Text(
                            'Excludes PINs, salts, and encryption keys',
                          ),
                          trailing: TextButton(
                            onPressed: canExport
                                ? () => _showExportDialog(context)
                                : null,
                            child: const Text('Export'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                ReminderPreferencesCard(
                  controller: controller,
                  scheduler: reminderScheduler,
                ),
                const SizedBox(height: AppSpacing.md),

                // ── Appearance & Maintenance ─────────────────────────────────
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(title: 'Appearance & Data'),
                        const SizedBox(height: AppSpacing.sm),
                        SegmentedButton<AppThemePreference>(
                          segments: [
                            for (final pref in AppThemePreference.values)
                              ButtonSegment(
                                value: pref,
                                label: Text(pref.label),
                              ),
                          ],
                          selected: {controller.preferences.themePreference},
                          onSelectionChanged: (set) =>
                              controller.setThemePreference(set.first),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Reset workspace to clean sample profiles and clear PIN lock.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton(
                              onPressed: !canReset
                                  ? null
                                  : () => _confirmResetData(context),
                              child: const Text('Reset Data'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    'PlayPath provides general developmental tracking and play ideas only. '
                    'It is not a medical or diagnostic tool. Always consult your pediatrician with questions.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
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

  String _permissionLabel(AppPermission p) => switch (p) {
    AppPermission.updateMilestone => 'Edit milestones',
    AppPermission.addJournalEntry => 'Add notes',
    AppPermission.editJournalEntry => 'Edit notes',
    AppPermission.deleteJournalEntry => 'Delete notes',
    AppPermission.manageChildren => 'Edit children',
    AppPermission.deleteChild => 'Delete child',
    AppPermission.manageCaregivers => 'Manage team',
    AppPermission.manageSecurity => 'Security settings',
    AppPermission.exportData => 'Export JSON',
    AppPermission.resetData => 'Reset data',
  };
}

class _ChildProfileDialog extends StatefulWidget {
  const _ChildProfileDialog({required this.controller, this.existing});
  final AppController controller;
  final ChildProfile? existing;

  @override
  State<_ChildProfileDialog> createState() => _ChildProfileDialogState();
}

class _ChildProfileDialogState extends State<_ChildProfileDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _notesController;
  late DateTime _birthDate;
  late int _colorIndex;
  late int _prematureWeeks;
  String? _profilePhotoBase64;
  bool _isPickingPhoto = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _notesController = TextEditingController(text: e?.careNotes ?? '');
    _birthDate =
        e?.birthDate ?? DateTime.now().subtract(const Duration(days: 365));
    _colorIndex = e?.avatarColorIndex ?? widget.controller.children.length;
    _prematureWeeks = e?.prematureWeeks ?? 0;
    _profilePhotoBase64 = e?.profilePhotoBase64;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate,
      firstDate: DateTime(now.year - 5, now.month, now.day),
      lastDate: now,
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _pickProfilePhoto() async {
    setState(() {
      _isPickingPhoto = true;
      _error = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 512,
        maxHeight: 512,
      );
      if (file == null) return;
      final photo = InputValidator.validateProfilePhotoBase64(
        base64Encode(await file.readAsBytes()),
      );
      if (!mounted) return;
      photo.when(
        success: (value) => setState(() => _profilePhotoBase64 = value),
        failure: (error) => setState(() => _error = error.message),
      );
    } on PlatformException {
      if (mounted) {
        setState(
          () => _error = 'Could not open your photos. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (widget.existing == null) {
      final res = await widget.controller.addChild(
        name: _nameController.text,
        birthDate: _birthDate,
        avatarColorIndex: _colorIndex,
        profilePhotoBase64: _profilePhotoBase64,
        prematureWeeks: _prematureWeeks,
        careNotes: _notesController.text,
      );
      if (!mounted) return;
      res.when(
        success: (_) => Navigator.of(context).pop(),
        failure: (err) => setState(() => _error = err.message),
      );
    } else {
      final res = await widget.controller.updateChild(
        widget.existing!.copyWith(
          name: _nameController.text,
          birthDate: _birthDate,
          avatarColorIndex: _colorIndex,
          profilePhotoBase64: _profilePhotoBase64,
          clearProfilePhoto: _profilePhotoBase64 == null,
          prematureWeeks: _prematureWeeks,
          careNotes: _notesController.text,
        ),
      );
      if (!mounted) return;
      res.when(
        success: (_) => Navigator.of(context).pop(),
        failure: (err) => setState(() => _error = err.message),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat.yMMMd();
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Add Child Profile' : 'Edit Profile',
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const ValueKey('child-name-field'),
                controller: _nameController,
                maxLength: InputValidator.maxNameLength,
                decoration: const InputDecoration(
                  labelText: 'First name or nickname',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickBirthDate,
                icon: const Icon(Icons.cake_outlined, size: 18),
                label: Text('Birthdate: ${dateFmt.format(_birthDate)}'),
              ),
              const SizedBox(height: 8),
              Text(
                'Current age: ${AgeCalculator.formatAge(_birthDate)}',
                key: const ValueKey('child-age-preview'),
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.avatarColor(_colorIndex),
                    backgroundImage: _profilePhotoBase64 == null
                        ? null
                        : MemoryImage(base64Decode(_profilePhotoBase64!)),
                    child: _profilePhotoBase64 == null
                        ? const Icon(
                            Icons.child_care_rounded,
                            color: Colors.white,
                            size: 32,
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profile photo',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        Text(
                          'Optional • stored privately on this device',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        OutlinedButton.icon(
                          onPressed: _isPickingPhoto ? null : _pickProfilePhoto,
                          icon: _isPickingPhoto
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.photo_library_outlined),
                          label: Text(
                            _isPickingPhoto
                                ? 'Opening photos…'
                                : _profilePhotoBase64 == null
                                ? 'Choose photo'
                                : 'Change photo',
                          ),
                        ),
                        if (_profilePhotoBase64 != null)
                          TextButton(
                            onPressed: _isPickingPhoto
                                ? null
                                : () => setState(
                                    () => _profilePhotoBase64 = null,
                                  ),
                            child: const Text('Remove photo'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Avatar color',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (var i = 0; i < AppColors.avatarPalette.length; i++)
                    Semantics(
                      button: true,
                      selected: _colorIndex == i,
                      label: 'Avatar color ${i + 1}',
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() => _colorIndex = i),
                          child: Center(
                            child: CircleAvatar(
                              radius: 17,
                              backgroundColor: AppColors.avatarPalette[i],
                              child: _colorIndex == i
                                  ? const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 18,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Premature adjustment: $_prematureWeeks weeks (used under 24 mo)',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              Slider(
                value: _prematureWeeks.toDouble(),
                min: 0,
                max: 16,
                divisions: 16,
                label: '$_prematureWeeks wks',
                onChanged: (v) => setState(() => _prematureWeeks = v.round()),
              ),
              TextField(
                controller: _notesController,
                maxLines: 2,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Caregiver notes (optional)',
                  hintText: 'Favorites, allergies, soothing routines...',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isPickingPhoto ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _AddCaregiverDialog extends StatefulWidget {
  const _AddCaregiverDialog({required this.controller});
  final AppController controller;

  @override
  State<_AddCaregiverDialog> createState() => _AddCaregiverDialogState();
}

class _AddCaregiverDialogState extends State<_AddCaregiverDialog> {
  final _nameController = TextEditingController();
  final _relController = TextEditingController(text: 'Nanny');
  final _emailController = TextEditingController();
  CaregiverRole _role = CaregiverRole.caregiver;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _relController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final res = await widget.controller.addCaregiver(
      name: _nameController.text,
      relationship: _relController.text,
      role: _role,
      email: _emailController.text,
    );
    if (!mounted) return;
    res.when(
      success: (_) => Navigator.of(context).pop(),
      failure: (err) => setState(() => _error = err.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Caregiver'),
      content: SizedBox(
        width: 390,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _relController,
                decoration: const InputDecoration(
                  labelText: 'Relationship (e.g., Grandma, Teacher)',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<CaregiverRole>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Access Role'),
                items: const [
                  DropdownMenuItem(
                    value: CaregiverRole.guardian,
                    child: Text('Guardian (edit children & milestones)'),
                  ),
                  DropdownMenuItem(
                    value: CaregiverRole.caregiver,
                    child: Text('Caregiver (log milestones & notes)'),
                  ),
                  DropdownMenuItem(
                    value: CaregiverRole.viewer,
                    child: Text('Viewer (read-only)'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _role = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email (optional, for future sync)',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Add Member')),
      ],
    );
  }
}
