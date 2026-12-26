import '../../milestones/data/milestone_catalog.dart';
import '../../milestones/domain/models.dart';

final class ProgressReport {
  ProgressReport._({
    required this.child,
    required this.generatedAt,
    required this.milestones,
    required this.observations,
  });

  final ChildProfile child;
  final DateTime generatedAt;
  final List<ProgressReportMilestone> milestones;
  final List<JournalEntry> observations;

  factory ProgressReport.create({
    required ChildProfile child,
    required Map<String, MilestoneProgress> progress,
    required Iterable<JournalEntry> journalEntries,
    DateTime? generatedAt,
  }) {
    final now = generatedAt ?? DateTime.now();
    final currentBand = child.currentAgeBand(now: now);
    final milestones = MilestoneCatalog.all
        .where((milestone) => milestone.ageBand.index <= currentBand.index)
        .map(
          (milestone) => ProgressReportMilestone(
            milestone: milestone,
            progress:
                progress[milestone.id] ??
                const MilestoneProgress(status: MilestoneStatus.notStarted),
          ),
        )
        .toList(growable: false);
    final observations =
        journalEntries.where((entry) => entry.childId == child.id).toList()
          ..sort((a, b) => a.date.compareTo(b.date));

    return ProgressReport._(
      child: child,
      generatedAt: now,
      milestones: milestones,
      observations: List.unmodifiable(observations),
    );
  }

  List<ProgressReportMilestone> milestonesFor(
    DevelopmentalDomain domain,
    MilestoneStatus status,
  ) {
    return milestones
        .where(
          (item) =>
              item.milestone.domain == domain && item.progress.status == status,
        )
        .toList(growable: false);
  }
}

final class ProgressReportMilestone {
  const ProgressReportMilestone({
    required this.milestone,
    required this.progress,
  });

  final MilestoneItem milestone;
  final MilestoneProgress progress;
}
