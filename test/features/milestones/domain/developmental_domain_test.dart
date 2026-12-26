import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playpath/core/theme/app_colors.dart';
import 'package:playpath/core/utils/age_calculator.dart';
import 'package:playpath/features/milestones/data/milestone_catalog.dart';
import 'package:playpath/features/milestones/data/play_activities_catalog.dart';
import 'package:playpath/features/milestones/domain/models.dart';

void main() {
  group('DevelopmentalDomain', () {
    test('provides five milestone areas with catalog coverage', () {
      expect(DevelopmentalDomain.values, [
        DevelopmentalDomain.physical,
        DevelopmentalDomain.cognitive,
        DevelopmentalDomain.language,
        DevelopmentalDomain.social,
        DevelopmentalDomain.emotional,
      ]);
      for (final domain in DevelopmentalDomain.values) {
        expect(MilestoneCatalog.forDomain(domain), isNotEmpty);
      }
    });

    test('physical milestones cover every age band from birth to five', () {
      for (final band in AgeBand.values) {
        expect(
          MilestoneCatalog.forBand(band).where(
            (milestone) => milestone.domain == DevelopmentalDomain.physical,
          ),
          isNotEmpty,
          reason: band.shortLabel,
        );
      }
    });

    test('cognitive play ideas are available in every age band', () {
      for (final band in AgeBand.values) {
        expect(
          PlayActivitiesCatalog.all.where(
            (activity) =>
                activity.ageBand == band &&
                activity.domain == DevelopmentalDomain.cognitive,
          ),
          isNotEmpty,
          reason: band.shortLabel,
        );
      }
    });

    test(
      'language milestones are age-tagged across four communication skills',
      () {
        final milestones = MilestoneCatalog.forDomain(
          DevelopmentalDomain.language,
        );
        for (final band in AgeBand.values) {
          expect(
            milestones.where((milestone) => milestone.ageBand == band),
            isNotEmpty,
            reason: band.shortLabel,
          );
        }
        expect(
          milestones.every((milestone) => milestone.languageSkill != null),
          isTrue,
        );
        for (final skill in LanguageSkill.values) {
          expect(
            milestones.where((milestone) => milestone.languageSkill == skill),
            isNotEmpty,
            reason: skill.label,
          );
        }
      },
    );

    test('language play ideas cover every age band', () {
      for (final band in AgeBand.values) {
        expect(
          PlayActivitiesCatalog.all.where(
            (activity) =>
                activity.ageBand == band &&
                activity.domain == DevelopmentalDomain.language,
          ),
          isNotEmpty,
          reason: band.shortLabel,
        );
      }
    });

    test('social milestones cover each age band and social skill', () {
      final milestones = MilestoneCatalog.forDomain(DevelopmentalDomain.social);
      for (final band in AgeBand.values) {
        expect(
          milestones.where((milestone) => milestone.ageBand == band),
          isNotEmpty,
          reason: band.shortLabel,
        );
      }
      expect(
        milestones.every((milestone) => milestone.socialSkill != null),
        isTrue,
      );
      for (final skill in SocialSkill.values) {
        expect(
          milestones.where((milestone) => milestone.socialSkill == skill),
          isNotEmpty,
          reason: skill.label,
        );
      }
    });

    test('social play ideas cover every age band', () {
      for (final band in AgeBand.values) {
        expect(
          PlayActivitiesCatalog.all.where(
            (activity) =>
                activity.ageBand == band &&
                activity.domain == DevelopmentalDomain.social,
          ),
          isNotEmpty,
          reason: band.shortLabel,
        );
      }
    });

    test('emotional milestones cover every age and emotional skill', () {
      final milestones = MilestoneCatalog.forDomain(
        DevelopmentalDomain.emotional,
      );
      for (final band in AgeBand.values) {
        expect(
          milestones.where((milestone) => milestone.ageBand == band),
          isNotEmpty,
          reason: band.shortLabel,
        );
      }
      expect(
        milestones.every((milestone) => milestone.emotionalSkill != null),
        isTrue,
      );
      for (final skill in EmotionalSkill.values) {
        expect(
          milestones.where((milestone) => milestone.emotionalSkill == skill),
          isNotEmpty,
          reason: skill.label,
        );
      }
    });

    test('emotion activities cover every age band', () {
      for (final band in AgeBand.values) {
        expect(
          PlayActivitiesCatalog.all.where(
            (activity) =>
                activity.ageBand == band &&
                activity.domain == DevelopmentalDomain.emotional,
          ),
          isNotEmpty,
          reason: band.shortLabel,
        );
      }
    });

    test('learning activities cover each format and difficulty level', () {
      for (final kind in ActivityKind.values) {
        expect(
          PlayActivitiesCatalog.all.where((activity) => activity.kind == kind),
          isNotEmpty,
          reason: kind.label,
        );
      }
      for (final difficulty in ActivityDifficulty.values) {
        expect(
          PlayActivitiesCatalog.all.where(
            (activity) => activity.difficulty == difficulty,
          ),
          isNotEmpty,
          reason: difficulty.label,
        );
      }
    });

    test('uses a distinct icon and color for every area in both themes', () {
      expect(
        DevelopmentalDomain.values.map(AppColors.domainIcon).toSet(),
        hasLength(5),
      );
      for (final brightness in Brightness.values) {
        expect(
          DevelopmentalDomain.values
              .map(
                (domain) =>
                    AppColors.domainColor(domain, brightness).toARGB32(),
              )
              .toSet(),
          hasLength(5),
        );
      }
    });

    test('reads saved names from the previous combined domains', () {
      expect(
        DevelopmentalDomain.fromName('motor'),
        DevelopmentalDomain.physical,
      );
      expect(
        DevelopmentalDomain.fromName('socialEmotional'),
        DevelopmentalDomain.social,
      );
      expect(
        DevelopmentalDomain.fromName('emotional'),
        DevelopmentalDomain.emotional,
      );
    });
  });
}
