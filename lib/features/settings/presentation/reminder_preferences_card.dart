import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../core/security/permission_policy.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../features/milestones/domain/models.dart';
import '../../../features/reminders/domain/reminder_scheduler.dart';
import '../../../shared/widgets/state_views.dart';

class ReminderPreferencesCard extends StatefulWidget {
  const ReminderPreferencesCard({
    super.key,
    required this.controller,
    required this.scheduler,
  });

  final AppController controller;
  final ReminderScheduler? scheduler;

  @override
  State<ReminderPreferencesCard> createState() =>
      _ReminderPreferencesCardState();
}

class _ReminderPreferencesCardState extends State<ReminderPreferencesCard> {
  bool _isWorking = false;
  String? _errorMessage;

  bool get _canManage =>
      widget.controller.can(AppPermission.manageSecurity) &&
      widget.scheduler?.isSupported == true;

  Future<void> _setEnabled(bool enabled) async {
    final scheduler = widget.scheduler;
    if (enabled && scheduler != null) {
      setState(() {
        _isWorking = true;
        _errorMessage = null;
      });
      try {
        final granted = await scheduler.requestPermission();
        if (!granted) {
          if (mounted) {
            setState(() {
              _isWorking = false;
              _errorMessage = 'Notifications are blocked. Allow them in your device or browser settings, then try again.';
            });
          }
          return;
        }
      } on Exception catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'PlayPath reminders',
            context: ErrorDescription(
              'while requesting notification permission',
            ),
          ),
        );
        if (mounted) {
          setState(() {
            _isWorking = false;
            _errorMessage = 'Could not enable reminders. Check notification settings and try again.';
          });
        }
        return;
      }
    }

    await _save(
      widget.controller.preferences.reminders.copyWith(enabled: enabled),
    );
  }

  Future<void> _setPreferences(ReminderPreferences preferences) async {
    await _save(preferences);
  }

  Future<void> _save(ReminderPreferences preferences) async {
    if (mounted) {
      setState(() {
        _isWorking = true;
        _errorMessage = null;
      });
    }
    try {
      final result = await widget.controller.updateReminderPreferences(
        preferences,
      );
      if (!mounted) return;
      result.when(
        success: (_) => setState(() => _isWorking = false),
        failure: (failure) => setState(() {
          _isWorking = false;
          _errorMessage = failure.message;
        }),
      );
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _isWorking = false;
          _errorMessage = 'Could not save reminder preferences: $error';
        });
      }
    }
  }

  Future<void> _chooseTime(ReminderPreferences preferences) async {
    final selectedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: preferences.hour,
        minute: preferences.minute,
      ),
    );
    if (!mounted || selectedTime == null) return;
    await _setPreferences(
      preferences.copyWith(
        hour: selectedTime.hour,
        minute: selectedTime.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preferences = widget.controller.preferences.reminders;
    final theme = Theme.of(context);
    final scheduler = widget.scheduler;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Daily PlayPath Reminders',
              subtitle:
                  'A gentle nudge to notice progress and make time to play.',
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              key: const ValueKey('daily-reminders-toggle'),
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.notifications_active_outlined),
              title: const Text('Enable daily reminders'),
              subtitle: Text(
                scheduler?.deliveryNote ?? 'Reminders are unavailable because notifications are not configured.',
              ),
              value: preferences.enabled,
              onChanged: _canManage && !_isWorking ? _setEnabled : null,
            ),
            const Divider(height: 12),
            SwitchListTile(
              key: const ValueKey('milestone-reminders-toggle'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Milestone observations'),
              value: preferences.milestonesEnabled,
              onChanged: _canManage && !_isWorking
                  ? (value) => _setPreferences(
                      preferences.copyWith(milestonesEnabled: value),
                    )
                  : null,
            ),
            SwitchListTile(
              key: const ValueKey('activity-reminders-toggle'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Play activity ideas'),
              value: preferences.activitiesEnabled,
              onChanged: _canManage && !_isWorking
                  ? (value) => _setPreferences(
                      preferences.copyWith(activitiesEnabled: value),
                    )
                  : null,
            ),
            if (!preferences.milestonesEnabled &&
                !preferences.activitiesEnabled)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  'Choose at least one reminder type to receive a daily reminder.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_rounded),
              title: const Text('Daily reminder time'),
              subtitle: Text(
                TimeOfDay(
                  hour: preferences.hour,
                  minute: preferences.minute,
                ).format(context),
              ),
              trailing: OutlinedButton(
                key: const ValueKey('choose-reminder-time'),
                onPressed: _canManage && !_isWorking
                    ? () => _chooseTime(preferences)
                    : null,
                child: const Text('Change'),
              ),
            ),
            if (_isWorking) const LinearProgressIndicator(),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorMessage!,
                key: const ValueKey('reminder-error'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
