import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/growth_illustration.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    required this.onGetStarted,
    required this.onLogin,
  });

  final VoidCallback onGetStarted;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.lavender.withValues(alpha: 0.08),
              theme.scaffoldBackgroundColor,
              AppColors.mint.withValues(alpha: 0.07),
            ],
          ),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              top: -100,
              right: -80,
              child: _BackdropOrb(
                size: 260,
                color: AppColors.peach.withValues(alpha: 0.12),
              ),
            ),
            Positioned(
              bottom: -120,
              left: -90,
              child: _BackdropOrb(
                size: 300,
                color: AppColors.sky.withValues(alpha: 0.1),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 760;
                  final content = isWide
                      ? Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 44),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const _PlayPathLogo(),
                                    const SizedBox(height: 52),
                                    const _WelcomeCopy(
                                      centered: false,
                                      large: true,
                                    ),
                                    const SizedBox(height: 30),
                                    _WelcomeActions(
                                      onGetStarted: onGetStarted,
                                      onLogin: onLogin,
                                    ),
                                    const SizedBox(height: 18),
                                    const _PrivacyNote(centered: false),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),
                            const Expanded(
                              flex: 5,
                              child: _IllustrationPanel(
                                child: GrowthIllustration(
                                  width: 270,
                                  height: 258,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const _PlayPathLogo(),
                            const SizedBox(height: 14),
                            const GrowthIllustration(width: 210, height: 200),
                            const SizedBox(height: 10),
                            const _WelcomeCopy(centered: true, large: false),
                            const SizedBox(height: 22),
                            _WelcomeActions(
                              onGetStarted: onGetStarted,
                              onLogin: onLogin,
                            ),
                            const SizedBox(height: 14),
                            const _PrivacyNote(centered: true),
                          ],
                        );

                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Align(
                        alignment: Alignment.center,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1120),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isWide ? 40 : AppSpacing.lg,
                              vertical: isWide ? 44 : AppSpacing.md,
                            ),
                            child: content,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayPathLogo extends StatelessWidget {
  const _PlayPathLogo();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'PlayPath',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.lavender, AppColors.mint],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(17),
              boxShadow: [
                BoxShadow(
                  color: AppColors.lavender.withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(
              Icons.child_care_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 11),
          Text(
            'PlayPath',
            style: theme.textTheme.titleLarge?.copyWith(
              color: AppColors.lavender,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeCopy extends StatelessWidget {
  const _WelcomeCopy({required this.centered, required this.large});

  final bool centered;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alignment = centered
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final textAlign = centered ? TextAlign.center : TextAlign.start;

    return Column(
      crossAxisAlignment: alignment,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.mint.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.favorite_rounded,
                size: 15,
                color: AppColors.mint,
              ),
              const SizedBox(width: 7),
              Text(
                'GROWING TOGETHER · AGES 0–5',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppColors.mint,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Little steps.\nBig milestones.',
          textAlign: textAlign,
          style:
              (large
                      ? theme.textTheme.displaySmall
                      : theme.textTheme.headlineMedium)
                  ?.copyWith(
                    color: AppColors.lavender,
                    fontWeight: FontWeight.w800,
                    height: 1.06,
                    letterSpacing: -1.2,
                  ),
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 470),
          child: Text(
            'A gentle place to notice new skills, save sweet memories, and share your little one’s journey with the people who care.',
            textAlign: textAlign,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}

class _WelcomeActions extends StatelessWidget {
  const _WelcomeActions({required this.onGetStarted, required this.onLogin});

  final VoidCallback onGetStarted;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final getStarted = FilledButton.icon(
          onPressed: onGetStarted,
          icon: const Icon(Icons.arrow_forward_rounded, size: 19),
          label: const Text('Get Started'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            backgroundColor: AppColors.lavender,
            foregroundColor: Colors.white,
          ),
        );
        final login = OutlinedButton.icon(
          onPressed: onLogin,
          icon: const Icon(Icons.login_rounded, size: 18),
          label: const Text('Login'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            foregroundColor: AppColors.lavender,
            side: BorderSide(color: AppColors.lavender.withValues(alpha: 0.35)),
          ),
        );

        if (constraints.maxWidth >= 480) {
          return Row(
            children: [
              Expanded(child: getStarted),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: login),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            getStarted,
            const SizedBox(height: AppSpacing.sm),
            login,
          ],
        );
      },
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote({required this.centered});

  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: centered
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 15,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Your family’s milestones stay safely on this device.',
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _IllustrationPanel extends StatelessWidget {
  const _IllustrationPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 470),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.lavender.withValues(alpha: 0.12),
            AppColors.sky.withValues(alpha: 0.1),
            AppColors.mint.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: AppColors.lavender.withValues(alpha: 0.12)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(
            top: 24,
            right: 24,
            child: _LabelPill(
              icon: Icons.toys_rounded,
              label: 'PLAY · LEARN · GROW',
              color: AppColors.peach,
            ),
          ),
          child,
          const Positioned(
            bottom: 24,
            left: 20,
            child: _LabelPill(
              icon: Icons.spa_rounded,
              label: 'Every child blooms in their own time',
              color: AppColors.mint,
            ),
          ),
        ],
      ),
    );
  }
}

class _LabelPill extends StatelessWidget {
  const _LabelPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120E0B1C),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BackdropOrb extends StatelessWidget {
  const _BackdropOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
