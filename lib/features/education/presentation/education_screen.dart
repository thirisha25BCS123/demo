import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../features/education/data/education_article_catalog.dart';
import '../../../features/education/domain/education_article.dart';
import 'professional_guidance_screen.dart';
import '../../../features/milestones/domain/models.dart';
import '../../../shared/widgets/domain_badge.dart';
import '../../../shared/widgets/state_views.dart';

enum _EducationMode { articles, guidance }

class EducationScreen extends StatefulWidget {
  const EducationScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<EducationScreen> createState() => _EducationScreenState();
}

class _EducationScreenState extends State<EducationScreen> {
  DevelopmentalDomain? _selectedDomain;
  bool _bookmarksOnly = false;
  _EducationMode _mode = _EducationMode.articles;

  Future<void> _toggleBookmark(EducationArticle article) async {
    final result = await widget.controller.toggleEducationArticleBookmark(
      article.id,
    );
    if (!mounted) return;
    result.when(
      success: (_) {},
      failure: (failure) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failure.message))),
    );
  }

  void _openArticle(EducationArticle article) {
    showDialog<void>(
      context: context,
      builder: (_) => _EducationArticleDialog(
        controller: widget.controller,
        article: article,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bookmarkedIds = widget.controller.snapshot.bookmarkedArticleIds;
    final articles = EducationArticleCatalog.all.where((article) {
      if (_selectedDomain != null && article.domain != _selectedDomain) {
        return false;
      }
      if (_bookmarksOnly && !bookmarkedIds.contains(article.id)) return false;
      return true;
    }).toList();

    return SafeArea(
      child: ListView(
        children: [
          ResponsiveContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PageIntro(
                  title: 'Parenting & Development',
                  subtitle: 'Friendly, evidence-informed guides for the little steps from birth to five.',
                  icon: Icons.menu_book_rounded,
                ),
                const SizedBox(height: AppSpacing.xs),
                Card(
                  color: theme.colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.health_and_safety_outlined,
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Every child develops in their own way. These articles offer general education, not a screening or diagnosis. Talk with your child’s health professional if you have concerns.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SegmentedButton<_EducationMode>(
                  key: const ValueKey('education-guidance-mode'),
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: _EducationMode.articles,
                      icon: Icon(Icons.menu_book_outlined),
                      label: Text('Articles'),
                    ),
                    ButtonSegment(
                      value: _EducationMode.guidance,
                      icon: Icon(Icons.support_agent_rounded),
                      label: Text('Professional guidance'),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (selection) =>
                      setState(() => _mode = selection.first),
                ),
                const SizedBox(height: AppSpacing.md),
                if (_mode == _EducationMode.articles) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        key: const ValueKey('education-category-all'),
                        label: const Text('All topics'),
                        selected: _selectedDomain == null && !_bookmarksOnly,
                        onSelected: (_) => setState(() {
                          _selectedDomain = null;
                          _bookmarksOnly = false;
                        }),
                      ),
                      for (final domain in EducationArticleCatalog.domains)
                        ChoiceChip(
                          key: ValueKey('education-category-${domain.name}'),
                          label: Text(domain.label),
                          selected:
                              _selectedDomain == domain && !_bookmarksOnly,
                          onSelected: (_) => setState(() {
                            _selectedDomain = domain;
                            _bookmarksOnly = false;
                          }),
                        ),
                      FilterChip(
                        key: const ValueKey('education-bookmarks-filter'),
                        avatar: const Icon(Icons.bookmarks_outlined, size: 18),
                        label: const Text('Saved'),
                        selected: _bookmarksOnly,
                        onSelected: (selected) => setState(() {
                          _bookmarksOnly = selected;
                          if (selected) _selectedDomain = null;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (articles.isEmpty)
                    _EmptyEducationArticles(bookmarksOnly: _bookmarksOnly)
                  else
                    for (final article in articles) ...[
                      _EducationArticleCard(
                        article: article,
                        isBookmarked: bookmarkedIds.contains(article.id),
                        onTap: () => _openArticle(article),
                        onBookmark: () => _toggleBookmark(article),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Sources are linked with each guide. Content is for general awareness and does not replace advice from your pediatrician.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ] else
                  ProfessionalGuidanceScreen(controller: widget.controller),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EducationArticleCard extends StatelessWidget {
  const _EducationArticleCard({
    required this.article,
    required this.isBookmarked,
    required this.onTap,
    required this.onBookmark,
  });

  final EducationArticle article;
  final bool isBookmarked;
  final VoidCallback onTap;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = AppColors.domainColor(article.domain, theme.brightness);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('education-article-${article.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Icon(AppColors.domainIcon(article.domain), color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DomainBadge(domain: article.domain, compact: true),
                        const Spacer(),
                        IconButton(
                          key: ValueKey('bookmark-${article.id}'),
                          tooltip: isBookmarked
                              ? 'Remove bookmark'
                              : 'Save article',
                          visualDensity: VisualDensity.compact,
                          onPressed: onBookmark,
                          icon: Icon(
                            isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: isBookmarked ? color : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      article.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      article.summary,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${article.readingMinutes} min read  •  ${article.sourceName}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyEducationArticles extends StatelessWidget {
  const _EmptyEducationArticles({required this.bookmarksOnly});

  final bool bookmarksOnly;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Icon(
              bookmarksOnly
                  ? Icons.bookmarks_outlined
                  : Icons.menu_book_rounded,
              size: 32,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              bookmarksOnly
                  ? 'No saved articles yet'
                  : 'No articles in this topic yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              bookmarksOnly
                  ? 'Tap the bookmark on a guide to keep it here.'
                  : 'Choose another topic to keep exploring.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _EducationArticleDialog extends StatelessWidget {
  const _EducationArticleDialog({
    required this.controller,
    required this.article,
  });

  final AppController controller;
  final EducationArticle article;

  Future<void> _toggleBookmark(BuildContext context) async {
    final result = await controller.toggleEducationArticleBookmark(article.id);
    if (!context.mounted) return;
    result.when(
      success: (_) {},
      failure: (failure) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failure.message))),
    );
  }

  Future<void> _openSource(BuildContext context) async {
    try {
      final opened = await launchUrl(
        Uri.parse(article.sourceUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this source right now.'),
          ),
        );
      }
    } on Exception {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this source right now.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: size.height * 0.9,
        ),
        child: SizedBox(
          width: 720,
          height: size.height * 0.84,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DomainBadge(domain: article.domain, compact: true),
                          const SizedBox(height: 8),
                          Text(
                            article.title,
                            style: theme.textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close article',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(article.summary, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: AppSpacing.md),
                      for (final section in article.sections) ...[
                        Text(
                          section.heading,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        for (final paragraph in section.paragraphs) ...[
                          Text(paragraph, style: theme.textTheme.bodyMedium),
                          const SizedBox(height: 8),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      Text('Try together', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 6),
                      for (final idea in article.parentIdeas)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  idea,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Card(
                        color: theme.colorScheme.surfaceContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Trusted source',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                article.sourceName,
                                style: theme.textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () => _openSource(context),
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 18,
                                ),
                                label: const Text('Read the source'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'This guide is general education, not a diagnosis or substitute for care. If you have concerns, talk with your child’s health professional.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) {
                        final isBookmarked = controller
                            .snapshot
                            .bookmarkedArticleIds
                            .contains(article.id);
                        return TextButton.icon(
                          key: const ValueKey('article-detail-bookmark'),
                          onPressed: () => _toggleBookmark(context),
                          icon: Icon(
                            isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                          ),
                          label: Text(isBookmarked ? 'Saved' : 'Save article'),
                        );
                      },
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
