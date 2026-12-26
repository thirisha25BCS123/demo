import '../../milestones/domain/models.dart';

final class EducationArticleSection {
  const EducationArticleSection({
    required this.heading,
    required this.paragraphs,
  });

  final String heading;
  final List<String> paragraphs;
}

final class EducationArticle {
  const EducationArticle({
    required this.id,
    required this.domain,
    required this.title,
    required this.summary,
    required this.readingMinutes,
    required this.sections,
    required this.parentIdeas,
    required this.sourceName,
    required this.sourceUrl,
  });

  final String id;
  final DevelopmentalDomain domain;
  final String title;
  final String summary;
  final int readingMinutes;
  final List<EducationArticleSection> sections;
  final List<String> parentIdeas;
  final String sourceName;
  final String sourceUrl;
}
