import 'package:flutter_test/flutter_test.dart';
import 'package:playpath/features/education/data/education_article_catalog.dart';
import 'package:playpath/features/education/data/professional_guidance_catalog.dart';
import 'package:playpath/features/milestones/domain/models.dart';

void main() {
  test('education catalog covers each requested development area', () {
    expect(
      EducationArticleCatalog.domains,
      containsAll([
        DevelopmentalDomain.physical,
        DevelopmentalDomain.cognitive,
        DevelopmentalDomain.language,
        DevelopmentalDomain.emotional,
      ]),
    );
    expect(EducationArticleCatalog.all, hasLength(8));
    expect(
      EducationArticleCatalog.all.every(
        (article) => article.sourceUrl.startsWith('https://'),
      ),
      isTrue,
    );
  });

  test('article bookmarks round-trip and old snapshots default to none', () {
    final oldSnapshot = AppSnapshot.fromJson(<String, Object?>{});
    expect(oldSnapshot.bookmarkedArticleIds, isEmpty);

    final articleId = EducationArticleCatalog.all.first.id;
    final restored = AppSnapshot.fromJson(
      oldSnapshot.copyWith(bookmarkedArticleIds: {articleId}).toJson(),
    );
    expect(restored.bookmarkedArticleIds, {articleId});
  });

  test('guidance resources use secure links and disclose their scope', () {
    expect(ProfessionalGuidanceCatalog.resources, hasLength(4));
    expect(
      ProfessionalGuidanceCatalog.resources.every(
        (resource) => resource.url.startsWith('https://'),
      ),
      isTrue,
    );
    expect(
      ProfessionalGuidanceCatalog.resources.map((resource) => resource.region),
      containsAll([
        'United States: state and territory directory',
        'United States directory',
        'General information',
      ]),
    );
  });
}
