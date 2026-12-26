import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/core/security/permission_policy.dart';
import 'package:playpath/features/milestones/data/milestone_catalog.dart';
import 'package:playpath/features/milestones/domain/models.dart';
import 'package:playpath/features/reports/data/progress_report_pdf.dart';
import 'package:playpath/features/reports/domain/progress_report.dart';

void main() {
  test(
    'report groups relevant milestones and includes only this child journal',
    () {
      final now = DateTime.now();
      final child = ChildProfile(
        id: 'report-child',
        name: 'Luna',
        birthDate: DateTime(
          now.year,
          now.month,
          now.day,
        ).subtract(const Duration(days: 60)),
        avatarColorIndex: 0,
      );
      final currentBand = child.currentAgeBand(now: now);
      final currentMilestones = MilestoneCatalog.all
          .where((milestone) => milestone.ageBand == currentBand)
          .toList();
      expect(currentMilestones.length, greaterThanOrEqualTo(3));
      final progress = {
        currentMilestones[0].id: const MilestoneProgress(
          status: MilestoneStatus.achieved,
        ),
        currentMilestones[1].id: const MilestoneProgress(
          status: MilestoneStatus.emerging,
        ),
      };
      final futureMilestone = MilestoneCatalog.all.firstWhere(
        (milestone) => milestone.ageBand.index > currentBand.index,
      );
      progress[futureMilestone.id] = const MilestoneProgress(
        status: MilestoneStatus.achieved,
      );
      final observations = [
        JournalEntry(
          id: 'other-note',
          childId: 'another-child',
          title: 'Not Luna',
          note: '',
          domain: DevelopmentalDomain.social,
          date: now,
          authorName: 'Alex',
          authorRole: CaregiverRole.owner,
        ),
        JournalEntry(
          id: 'luna-note',
          childId: child.id,
          title: 'A new little word',
          note: 'Said hello.',
          domain: DevelopmentalDomain.language,
          date: now,
          authorName: 'Alex',
          authorRole: CaregiverRole.owner,
        ),
      ];

      final report = ProgressReport.create(
        child: child,
        progress: progress,
        journalEntries: observations,
        generatedAt: now,
      );

      expect(report.milestones, hasLength(currentMilestones.length));
      expect(
        report
            .milestonesFor(
              currentMilestones[0].domain,
              MilestoneStatus.achieved,
            )
            .map((item) => item.milestone.id),
        contains(currentMilestones[0].id),
      );
      expect(
        report
            .milestonesFor(
              currentMilestones[1].domain,
              MilestoneStatus.emerging,
            )
            .map((item) => item.milestone.id),
        contains(currentMilestones[1].id),
      );
      expect(
        report
            .milestonesFor(
              currentMilestones[2].domain,
              MilestoneStatus.notStarted,
            )
            .map((item) => item.milestone.id),
        contains(currentMilestones[2].id),
      );
      expect(
        report.milestones.map((item) => item.milestone.id),
        isNot(contains(futureMilestone.id)),
      );
      expect(report.observations.map((entry) => entry.id), ['luna-note']);
    },
  );

  test('PDF generator returns a downloadable PDF document', () async {
    final now = DateTime.now();
    final child = ChildProfile(
      id: 'pdf-child',
      name: 'Milo',
      birthDate: now.subtract(const Duration(days: 100)),
      avatarColorIndex: 0,
    );
    final report = ProgressReport.create(
      child: child,
      progress: const {},
      journalEntries: const [],
      generatedAt: now,
    );

    final bytes = await const ProgressReportPdf().generate(report);

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(500));
  });
}
