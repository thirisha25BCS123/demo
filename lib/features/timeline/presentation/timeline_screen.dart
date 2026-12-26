import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../../app/app_controller.dart';
import '../../../core/security/input_validator.dart';
import '../../../core/security/permission_policy.dart';
import '../../../core/theme/app_spacing.dart';
import '../../reports/data/progress_report_pdf.dart';
import '../../reports/domain/progress_report.dart';
import '../../../shared/widgets/domain_badge.dart';
import '../../../shared/widgets/state_views.dart';
import '../../milestones/data/milestone_catalog.dart';
import '../../milestones/domain/models.dart';

/// Chronological caregiver journal showing observations, memories, and achieved milestones.
class TimelineScreen extends StatefulWidget {
  const TimelineScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

enum _TimelineEventKind { milestone, observation }

enum _TimelineTypeFilter {
  all('All events'),
  milestones('Milestones'),
  observations('Observations');

  const _TimelineTypeFilter(this.label);

  final String label;
}

final class _TimelineEvent {
  const _TimelineEvent({
    required this.kind,
    required this.date,
    required this.dateRecorded,
    required this.ageLabel,
    required this.title,
    required this.description,
    required this.domain,
    this.note = '',
    this.author,
    this.linkedMilestoneTitle,
    this.journalEntryId,
    this.journalEntry,
  });

  final _TimelineEventKind kind;
  final DateTime date;
  final bool dateRecorded;
  final String ageLabel;
  final String title;
  final String description;
  final DevelopmentalDomain domain;
  final String note;
  final String? author;
  final String? linkedMilestoneTitle;
  final String? journalEntryId;
  final JournalEntry? journalEntry;
}

class _TimelineScreenState extends State<TimelineScreen> {
  final TextEditingController _searchController = TextEditingController();
  _TimelineTypeFilter _typeFilter = _TimelineTypeFilter.all;
  DevelopmentalDomain? _domainFilter;
  String _searchQuery = '';
  bool _isExportingReport = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddMoment(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _JournalEntryDialog(controller: widget.controller),
    );
  }

  Future<void> _openEditMoment(JournalEntry entry) async {
    await showDialog<void>(
      context: context,
      builder: (_) =>
          _JournalEntryDialog(controller: widget.controller, existing: entry),
    );
  }

  Future<void> _exportReport() async {
    if (_isExportingReport) return;
    setState(() => _isExportingReport = true);
    try {
      final child = widget.controller.activeChild;
      final report = ProgressReport.create(
        child: child,
        progress: widget.controller.progressForChild(child.id),
        journalEntries: widget.controller.snapshot.journalEntries,
      );
      final bytes = await const ProgressReportPdf().generate(report);
      final safeName = child.name
          .trim()
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '-')
          .replaceAll(RegExp(r'^-+|-+$'), '');
      await Printing.sharePdf(
        bytes: bytes,
        filename:
            'playpath-${safeName.isEmpty ? 'child' : safeName}-report.pdf',
        subject: 'PlayPath progress report for ${child.name}',
        body: 'A family development tracking report. Not a diagnosis.',
      );
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not prepare or share the PDF. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExportingReport = false);
    }
  }

  List<_TimelineEvent> _eventsFor(ChildProfile child) {
    final controller = widget.controller;
    final events = <_TimelineEvent>[
      for (final entry in controller.journalForChild(child.id))
        _TimelineEvent(
          kind: _TimelineEventKind.observation,
          date: entry.date,
          dateRecorded: true,
          ageLabel: 'Age ${child.formattedAge(now: entry.date)}',
          title: entry.title,
          description: entry.note,
          domain: entry.domain,
          author: '${entry.authorName} • ${entry.authorRole.label}',
          linkedMilestoneTitle: entry.linkedMilestoneId == null
              ? null
              : MilestoneCatalog.byId(entry.linkedMilestoneId!)?.title,
          journalEntryId: entry.id,
          journalEntry: entry,
        ),
    ];

    for (final milestone in MilestoneCatalog.all) {
      final progress = controller.milestoneProgress(child.id, milestone.id);
      if (progress.status == MilestoneStatus.achieved) {
        events.add(_milestoneEvent(milestone, progress, child));
      }
    }

    events.sort((a, b) {
      final dateOrder = a.date.compareTo(b.date);
      return dateOrder != 0 ? dateOrder : a.title.compareTo(b.title);
    });
    return events;
  }

  _TimelineEvent _milestoneEvent(
    MilestoneItem milestone,
    MilestoneProgress progress,
    ChildProfile child,
  ) {
    final eventDate =
        progress.achievedDate ?? progress.updatedAt ?? child.birthDate;
    final dateRecorded =
        progress.achievedDate != null || progress.updatedAt != null;

    return _TimelineEvent(
      kind: _TimelineEventKind.milestone,
      date: eventDate,
      dateRecorded: dateRecorded,
      ageLabel: dateRecorded
          ? 'Age ${child.formattedAge(now: eventDate)}'
          : 'Age not recorded',
      title: milestone.title,
      description: milestone.description,
      domain: milestone.domain,
      note: progress.note,
      author: progress.updatedByRole.label,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = widget.controller;
    final child = controller.activeChild;
    final allEvents = _eventsFor(child);
    final dateFmt = DateFormat.yMMMd();
    final searchQuery = _searchQuery.trim().toLowerCase();
    final events = allEvents.where((event) {
      if (_typeFilter == _TimelineTypeFilter.milestones &&
          event.kind != _TimelineEventKind.milestone) {
        return false;
      }
      if (_typeFilter == _TimelineTypeFilter.observations &&
          event.kind != _TimelineEventKind.observation) {
        return false;
      }
      if (_domainFilter != null && event.domain != _domainFilter) return false;
      if (searchQuery.isEmpty) return true;
      return [
        event.title,
        event.description,
        event.note,
        event.author ?? '',
        event.linkedMilestoneTitle ?? '',
        event.domain.label,
        event.ageLabel,
        dateFmt.format(event.date),
      ].any((value) => value.toLowerCase().contains(searchQuery));
    }).toList();
    final canAdd = controller.can(AppPermission.addJournalEntry);
    final canEdit = controller.can(AppPermission.editJournalEntry);
    final canDelete = controller.can(AppPermission.deleteJournalEntry);

    return SafeArea(
      child: ListView(
        children: [
          ResponsiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageIntro(
                  title: 'Journal & Timeline',
                  subtitle:
                      'Milestones and observations for ${child.name} • Birth to age 5',
                  icon: Icons.auto_stories_rounded,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('export-progress-report'),
                      onPressed: _isExportingReport ? null : _exportReport,
                      icon: _isExportingReport
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: const Text('Export PDF'),
                    ),
                    if (canAdd)
                      FilledButton.icon(
                        onPressed: () => _openAddMoment(context),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add Moment'),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Filter history', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  key: const ValueKey('journal-history-search'),
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    labelText: 'Search history',
                    hintText: 'Search titles, notes, areas, or people',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final filter in _TimelineTypeFilter.values)
                      ChoiceChip(
                        label: Text(filter.label),
                        selected: _typeFilter == filter,
                        onSelected: (_) => setState(() => _typeFilter = filter),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All areas'),
                        selected: _domainFilter == null,
                        onSelected: (_) => setState(() => _domainFilter = null),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      for (final domain in DevelopmentalDomain.values) ...[
                        ChoiceChip(
                          label: Text(domain.label),
                          selected: _domainFilter == domain,
                          onSelected: (_) => setState(
                            () => _domainFilter = _domainFilter == domain
                                ? null
                                : domain,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (!canAdd) ...[
                  RoleGuardBanner(
                    message: controller.denialMessage(
                      AppPermission.addJournalEntry,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (events.isEmpty)
                  EmptyStateView(
                    icon: Icons.timeline_rounded,
                    title: allEvents.isEmpty
                        ? 'No history recorded yet'
                        : 'No history matches these filters',
                    message: allEvents.isEmpty
                        ? 'Completed milestones and family observations will appear here in date order.'
                        : 'Try a different event type or development area.',
                    action: allEvents.isEmpty && canAdd
                        ? FilledButton.icon(
                            onPressed: () => _openAddMoment(context),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Record an Observation'),
                          )
                        : null,
                  )
                else
                  for (var index = 0; index < events.length; index++) ...[
                    _TimelineEventCard(
                      event: events[index],
                      dateFmt: dateFmt,
                      canEdit: canEdit,
                      canDelete: canDelete,
                      onEdit: events[index].journalEntry == null
                          ? null
                          : () => _openEditMoment(events[index].journalEntry!),
                      onDelete: events[index].journalEntryId == null
                          ? null
                          : () => controller.deleteJournalEntry(
                              events[index].journalEntryId!,
                            ),
                    ),
                    if (index < events.length - 1)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 14),
                          child: Container(
                            width: 3,
                            height: 22,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                  ],
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineEventCard extends StatelessWidget {
  const _TimelineEventCard({
    required this.event,
    required this.dateFmt,
    required this.canEdit,
    required this.canDelete,
    this.onEdit,
    this.onDelete,
  });

  final _TimelineEvent event;
  final DateFormat dateFmt;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMilestone = event.kind == _TimelineEventKind.milestone;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isMilestone ? Icons.flag_rounded : Icons.auto_stories_rounded,
            size: 16,
            color: theme.colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DomainBadge(domain: event.domain, compact: true),
                      Text(
                        event.dateRecorded
                            ? dateFmt.format(event.date)
                            : 'Date not recorded',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        event.ageLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          event.title,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      if (canEdit && onEdit != null)
                        IconButton(
                          tooltip: 'Edit observation',
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (canDelete && onDelete != null)
                        IconButton(
                          tooltip: 'Delete observation',
                          onPressed: onDelete,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  Text(
                    event.description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (event.note.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Caregiver note: ${event.note}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Chip(
                        avatar: Icon(
                          isMilestone
                              ? Icons.check_circle_outline_rounded
                              : Icons.edit_note_rounded,
                          size: 14,
                        ),
                        label: Text(
                          isMilestone ? 'Milestone achieved' : 'Observation',
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      if (event.author != null)
                        Chip(
                          avatar: const Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                          ),
                          label: Text(event.author!),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (event.linkedMilestoneTitle != null)
                        Chip(
                          avatar: const Icon(Icons.link_rounded, size: 14),
                          label: Text(event.linkedMilestoneTitle!),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _JournalEntryDialog extends StatefulWidget {
  const _JournalEntryDialog({required this.controller, this.existing});

  final AppController controller;
  final JournalEntry? existing;

  @override
  State<_JournalEntryDialog> createState() => _JournalEntryDialogState();
}

class _JournalEntryDialogState extends State<_JournalEntryDialog> {
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();
  late DateTime _date;
  late DevelopmentalDomain _domain;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController.text = existing?.title ?? '';
    _noteController.text = existing?.note ?? '';
    _date = existing?.date ?? DateTime.now();
    _domain = existing?.domain ?? DevelopmentalDomain.language;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final child = widget.controller.activeChild;
    final earliest = DateTime(
      child.birthDate.year,
      child.birthDate.month,
      child.birthDate.day,
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = DateTime(_date.year, _date.month, _date.day);
    final initial = current.isBefore(earliest)
        ? earliest
        : current.isAfter(today)
        ? today
        : current;
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: earliest,
      lastDate: today,
    );
    if (selected == null || !mounted) return;
    setState(
      () => _date = DateTime(
        selected.year,
        selected.month,
        selected.day,
        _date.hour,
        _date.minute,
      ),
    );
  }

  Future<void> _submit() async {
    final existing = widget.existing;
    final result = existing == null
        ? await widget.controller.addJournalEntry(
            title: _titleController.text,
            note: _noteController.text,
            domain: _domain,
            date: _date,
          )
        : await widget.controller.updateJournalEntry(
            entryId: existing.id,
            title: _titleController.text,
            note: _noteController.text,
            domain: _domain,
            date: _date,
          );
    if (!mounted) return;
    result.when(
      success: (_) => Navigator.of(context).pop(),
      failure: (err) => setState(() => _error = err.message),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Add Journal Moment' : 'Edit Observation',
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const ValueKey('journal-title-field'),
                controller: _titleController,
                maxLength: InputValidator.maxTitleLength,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g., Said "banana" at breakfast!',
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<DevelopmentalDomain>(
                key: const ValueKey('journal-domain-field'),
                initialValue: _domain,
                decoration: const InputDecoration(
                  labelText: 'Development area',
                ),
                items: [
                  for (final d in DevelopmentalDomain.values)
                    DropdownMenuItem(value: d, child: Text(d.label)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _domain = v);
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Observation date',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              OutlinedButton.icon(
                key: const ValueKey('journal-date-picker'),
                onPressed: _chooseDate,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(DateFormat.yMMMd().format(_date)),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('journal-note-field'),
                controller: _noteController,
                maxLines: 3,
                maxLength: InputValidator.maxNoteLength,
                decoration: const InputDecoration(
                  labelText: 'What happened?',
                  hintText: 'Write a quick observation or memory...',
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
          onPressed: _submit,
          child: Text(widget.existing == null ? 'Save Moment' : 'Save Changes'),
        ),
      ],
    );
  }
}
