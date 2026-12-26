import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_controller.dart';
import '../../../core/error/result.dart';
import '../../../core/security/permission_policy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/age_calculator.dart';
import '../../../shared/widgets/state_views.dart';
import '../domain/learning_game.dart';

class InteractiveGamesSection extends StatelessWidget {
  const InteractiveGamesSection({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final child = controller.activeChild;
    final ageBand = child.currentAgeBand();
    final canComplete = controller.can(AppPermission.updateMilestone);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Little learning games',
          subtitle: 'Short, cheerful games to play together',
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final game in LearningGame.values) ...[
                _LearningGameTile(
                  game: game,
                  isCompleted: controller.isActivityCompleted(
                    child.id,
                    game.id,
                  ),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (context) => _LearningGameDialog(
                      game: game,
                      ageBand: ageBand,
                      isAlreadyCompleted: controller.isActivityCompleted(
                        child.id,
                        game.id,
                      ),
                      canComplete: canComplete,
                      onComplete: () => controller.toggleActivityCompletion(
                        childId: child.id,
                        activityId: game.id,
                      ),
                    ),
                  ),
                ),
                if (game != LearningGame.values.last)
                  const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LearningGameTile extends StatelessWidget {
  const _LearningGameTile({
    required this.game,
    required this.isCompleted,
    required this.onTap,
  });

  final LearningGame game;
  final bool isCompleted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (game) {
      LearningGame.memoryPairs => AppColors.lavender,
      LearningGame.pictureMatch => AppColors.mint,
      LearningGame.shapeFinder => AppColors.peach,
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('launch-${game.id}'),
        onTap: onTap,
        child: SizedBox(
          width: 168,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    game.illustration,
                    style: const TextStyle(fontSize: 34),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  game.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  isCompleted ? 'Played • Play again' : 'Play together',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: isCompleted
                        ? AppColors.mint
                        : theme.colorScheme.onSurfaceVariant,
                    fontWeight: isCompleted ? FontWeight.w700 : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LearningGameDialog extends StatefulWidget {
  const _LearningGameDialog({
    required this.game,
    required this.ageBand,
    required this.isAlreadyCompleted,
    required this.canComplete,
    required this.onComplete,
  });

  final LearningGame game;
  final AgeBand ageBand;
  final bool isAlreadyCompleted;
  final bool canComplete;
  final Future<Result<void>> Function() onComplete;

  @override
  State<_LearningGameDialog> createState() => _LearningGameDialogState();
}

class _LearningGameDialogState extends State<_LearningGameDialog> {
  static const _matchingRounds = [
    ('🐱', ['🐻', '🐱', '🐸']),
    ('🚗', ['🚲', '🚗', '🚌']),
    ('🌼', ['🦋', '🌼', '🌈']),
  ];
  static const _shapeRounds = [
    ('Circle', Icons.circle_rounded),
    ('Square', Icons.square_rounded),
    ('Triangle', Icons.change_history_rounded),
  ];

  late final List<String> _memoryCards;
  final Set<int> _matchedCards = {};
  final Set<int> _revealedCards = {};
  int? _firstCard;
  int _round = 0;
  String? _incorrectChoice;
  bool _isResolvingPair = false;
  bool _isSaving = false;
  bool _isComplete = false;
  bool _isSaved = false;
  String? _saveError;

  int get _pairCount => widget.ageBand.index >= AgeBand.y3to4.index ? 3 : 2;
  int get _roundCount => 3;

  @override
  void initState() {
    super.initState();
    const pictures = ['🧸', '🍓', '🐸'];
    _memoryCards = [
      for (var index = 0; index < _pairCount * 2; index++)
        pictures[index % _pairCount],
    ];
  }

  Future<void> _finishGame() async {
    if (_isSaving || _isComplete) return;
    setState(() => _isSaving = true);

    var saved = widget.isAlreadyCompleted || _isSaved;
    String? saveError;
    if (!saved && widget.canComplete) {
      final result = await widget.onComplete();
      result.when(
        success: (_) => saved = true,
        failure: (failure) => saveError = failure.message,
      );
    }

    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _isComplete = true;
      _isSaved = saved;
      _saveError = saveError;
    });
  }

  void _flipMemoryCard(int index) {
    if (_isSaving ||
        _isComplete ||
        _isResolvingPair ||
        _matchedCards.contains(index) ||
        _revealedCards.contains(index)) {
      return;
    }

    setState(() => _revealedCards.add(index));
    final firstCard = _firstCard;
    if (firstCard == null) {
      _firstCard = index;
      return;
    }

    _firstCard = null;
    if (_memoryCards[firstCard] == _memoryCards[index]) {
      setState(() {
        _matchedCards
          ..add(firstCard)
          ..add(index);
      });
      if (_matchedCards.length == _memoryCards.length) {
        unawaited(_finishGame());
      }
      return;
    }

    _isResolvingPair = true;
    Future<void>.delayed(const Duration(milliseconds: 750), () {
      if (!mounted) return;
      setState(() {
        _revealedCards
          ..remove(firstCard)
          ..remove(index);
        _isResolvingPair = false;
      });
    });
  }

  void _choosePicture(String choice) {
    if (_isSaving || _isComplete || _incorrectChoice != null) return;
    final target = _matchingRounds[_round].$1;
    if (choice == target) {
      if (_round + 1 == _roundCount) {
        unawaited(_finishGame());
      } else {
        setState(() => _round++);
      }
      return;
    }

    setState(() => _incorrectChoice = choice);
    Future<void>.delayed(const Duration(milliseconds: 550), () {
      if (mounted) setState(() => _incorrectChoice = null);
    });
  }

  void _chooseShape(String shape) {
    if (_isSaving || _isComplete || _incorrectChoice != null) return;
    if (shape == _shapeRounds[_round].$1) {
      if (_round + 1 == _roundCount) {
        unawaited(_finishGame());
      } else {
        setState(() => _round++);
      }
      return;
    }

    setState(() => _incorrectChoice = shape);
    Future<void>.delayed(const Duration(milliseconds: 550), () {
      if (mounted) setState(() => _incorrectChoice = null);
    });
  }

  void _playAgain() {
    setState(() {
      _matchedCards.clear();
      _revealedCards.clear();
      _firstCard = null;
      _round = 0;
      _incorrectChoice = null;
      _isResolvingPair = false;
      _isSaving = false;
      _isComplete = false;
      _saveError = null;
    });
  }

  double get _progress => switch (widget.game) {
    LearningGame.memoryPairs => _matchedCards.length / _memoryCards.length,
    LearningGame.pictureMatch ||
    LearningGame.shapeFinder => _round / _roundCount,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 480,
          maxHeight: screenHeight * 0.88,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    widget.game.illustration,
                    style: const TextStyle(fontSize: 32),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.game.title,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close game',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Text(
                widget.game.description,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'A grown-up can point, model a turn, and cheer every try.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              if (!_isComplete) ...[
                LinearProgressIndicator(value: _progress),
                const SizedBox(height: AppSpacing.md),
              ],
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 420),
                switchInCurve: Curves.elasticOut,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(scale: animation, child: child),
                ),
                child: _isComplete
                    ? _GameReward(
                        key: const ValueKey('game-reward'),
                        isSaved: _isSaved,
                        saveError: _saveError,
                        canComplete: widget.canComplete,
                      )
                    : _isSaving
                    ? const Padding(
                        key: ValueKey('saving-game'),
                        padding: EdgeInsets.all(AppSpacing.xl),
                        child: CircularProgressIndicator(),
                      )
                    : _buildGameBoard(),
              ),
              if (_isComplete) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.sm,
                  children: [
                    TextButton(
                      onPressed: _playAgain,
                      child: const Text('Play again'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameBoard() {
    final theme = Theme.of(context);
    return switch (widget.game) {
      LearningGame.memoryPairs => _buildMemoryBoard(theme),
      LearningGame.pictureMatch => _buildPictureBoard(theme),
      LearningGame.shapeFinder => _buildShapeBoard(theme),
    };
  }

  Widget _buildMemoryBoard(ThemeData theme) {
    return Column(
      key: const ValueKey('memory-board'),
      children: [
        Text(
          'Turn over two cards and find the same pictures.',
          style: theme.textTheme.titleSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _pairCount,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.2,
          ),
          itemCount: _memoryCards.length,
          itemBuilder: (context, index) {
            final isVisible =
                _revealedCards.contains(index) || _matchedCards.contains(index);
            final color = _matchedCards.contains(index)
                ? AppColors.mint
                : AppColors.lavender;

            return Material(
              key: ValueKey('game-memory-card-$index'),
              color: color.withValues(alpha: isVisible ? 0.18 : 0.1),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                onTap: () => _flipMemoryCard(index),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: isVisible
                        ? Text(
                            _memoryCards[index],
                            key: ValueKey('face-$index'),
                            style: const TextStyle(fontSize: 38),
                          )
                        : Icon(
                            Icons.star_rounded,
                            key: ValueKey('back-$index'),
                            color: color,
                            size: 36,
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPictureBoard(ThemeData theme) {
    final (target, options) = _matchingRounds[_round];
    return Column(
      key: const ValueKey('picture-match-board'),
      children: [
        Text('Find the same picture!', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(target, style: const TextStyle(fontSize: 58)),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (var index = 0; index < options.length; index++)
              _PictureChoice(
                key: ValueKey('game-picture-choice-$index'),
                label: options[index],
                isIncorrect: _incorrectChoice == options[index],
                onTap: () => _choosePicture(options[index]),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Picture ${_round + 1} of $_roundCount',
          style: theme.textTheme.labelMedium,
        ),
      ],
    );
  }

  Widget _buildShapeBoard(ThemeData theme) {
    final (target, _) = _shapeRounds[_round];
    return Column(
      key: const ValueKey('shape-finder-board'),
      children: [
        Text('Can you find the $target?', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final (label, icon) in _shapeRounds)
              _ShapeChoice(
                key: ValueKey('game-shape-${label.toLowerCase()}'),
                label: label,
                icon: icon,
                isIncorrect: _incorrectChoice == label,
                onTap: () => _chooseShape(label),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Shape ${_round + 1} of $_roundCount',
          style: theme.textTheme.labelMedium,
        ),
      ],
    );
  }
}

class _PictureChoice extends StatelessWidget {
  const _PictureChoice({
    super.key,
    required this.label,
    required this.isIncorrect,
    required this.onTap,
  });

  final String label;
  final bool isIncorrect;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 82,
      height: 82,
      decoration: BoxDecoration(
        color: isIncorrect
            ? theme.colorScheme.errorContainer
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: isIncorrect
              ? theme.colorScheme.error
              : theme.colorScheme.outlineVariant,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Center(child: Text(label, style: const TextStyle(fontSize: 38))),
      ),
    );
  }
}

class _ShapeChoice extends StatelessWidget {
  const _ShapeChoice({
    super.key,
    required this.label,
    required this.icon,
    required this.isIncorrect,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isIncorrect;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = switch (label) {
      'Circle' => AppColors.sky,
      'Square' => AppColors.mint,
      _ => AppColors.peach,
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 88,
      height: 94,
      decoration: BoxDecoration(
        color: isIncorrect
            ? theme.colorScheme.errorContainer
            : color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(
          color: isIncorrect ? theme.colorScheme.error : color,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 38, color: color),
            Text(label, style: theme.textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}

class _GameReward extends StatelessWidget {
  const _GameReward({
    super.key,
    required this.isSaved,
    required this.saveError,
    required this.canComplete,
  });

  final bool isSaved;
  final String? saveError;
  final bool canComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        key: key,
        children: [
          const Icon(
            Icons.celebration_rounded,
            color: AppColors.peach,
            size: 64,
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var index = 0; index < 3; index++)
                TweenAnimationBuilder<double>(
                  key: ValueKey('reward-star-$index'),
                  tween: Tween(begin: 0.4, end: 1),
                  duration: Duration(milliseconds: 350 + index * 120),
                  curve: Curves.elasticOut,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: const Icon(
                    Icons.star_rounded,
                    color: AppColors.peach,
                    size: 34,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'You did it!',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: AppColors.mint,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            isSaved ? 'Game complete! Your progress is saved.' : 'Lovely playing! A grown-up can save this game in your activity progress.',
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (saveError != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'We could not save this game: $saveError',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
          ] else if (!canComplete && !isSaved) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Ask a parent or caregiver to mark it complete.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
