import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import '../features/education/presentation/learning_hub_screen.dart';
import '../features/milestones/domain/models.dart';
import '../features/milestones/presentation/dashboard_screen.dart';
import '../features/milestones/presentation/milestones_screen.dart';
import '../features/onboarding/presentation/parent_login_screen.dart';
import '../features/onboarding/presentation/parent_registration_screen.dart';
import '../features/onboarding/presentation/welcome_screen.dart';
import '../features/reminders/domain/reminder_scheduler.dart';
import '../features/settings/presentation/pin_lock_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/timeline/presentation/timeline_screen.dart';
import '../shared/widgets/adaptive_shell.dart';
import 'app_controller.dart';

/// Root Material 3 application shell connecting theme, PIN lock gate,
/// global error banner, and adaptive navigation across Android and Web.
class PlayPathApp extends StatefulWidget {
  const PlayPathApp({
    super.key,
    required this.controller,
    this.reminderScheduler,
  });
  final AppController controller;
  final ReminderScheduler? reminderScheduler;

  @override
  State<PlayPathApp> createState() => _PlayPathAppState();
}

class _PlayPathAppState extends State<PlayPathApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  int _selectedIndex = 0;
  bool _showLogin = false;
  bool _showRegistration = false;
  Timer? _ageRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_syncReminders);
    _scheduleAgeRefresh();
    _syncReminders();
  }

  @override
  void didUpdateWidget(covariant PlayPathApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncReminders);
      widget.controller.addListener(_syncReminders);
    }
    if (oldWidget.controller != widget.controller ||
        oldWidget.reminderScheduler != widget.reminderScheduler) {
      _syncReminders();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_syncReminders);
    _ageRefreshTimer?.cancel();
    widget.reminderScheduler?.dispose();
    super.dispose();
  }

  void _syncReminders() {
    final scheduler = widget.reminderScheduler;
    if (scheduler == null || widget.controller.isLoading) return;
    unawaited(_syncRemindersSafely(scheduler, widget.controller.snapshot));
  }

  Future<void> _syncRemindersSafely(
    ReminderScheduler scheduler,
    AppSnapshot snapshot,
  ) async {
    try {
      await scheduler.sync(snapshot);
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'PlayPath reminders',
          context: ErrorDescription('while synchronizing daily reminders'),
        ),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-arm the PIN gate whenever the app leaves the foreground so a
    // backgrounded session cannot be resumed without re-authentication.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      widget.controller.lockNow();
    } else if (state == AppLifecycleState.resumed) {
      widget.controller.refreshAgeDerivedData();
      _scheduleAgeRefresh();
    }
  }

  void _scheduleAgeRefresh() {
    _ageRefreshTimer?.cancel();
    final now = DateTime.now();
    final nextDay = DateTime(now.year, now.month, now.day + 1);
    _ageRefreshTimer = Timer(nextDay.difference(now), () {
      if (!mounted) return;
      widget.controller.refreshAgeDerivedData();
      _scheduleAgeRefresh();
    });
  }

  static const _destinations = [
    NavDestinationItem(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    NavDestinationItem(
      label: 'Milestones',
      icon: Icons.checklist_outlined,
      selectedIcon: Icons.checklist_rounded,
    ),
    NavDestinationItem(
      label: 'Play',
      icon: Icons.toys_outlined,
      selectedIcon: Icons.toys_rounded,
    ),
    NavDestinationItem(
      label: 'Journal',
      icon: Icons.auto_stories_outlined,
      selectedIcon: Icons.auto_stories_rounded,
    ),
    NavDestinationItem(
      label: 'Family',
      icon: Icons.shield_outlined,
      selectedIcon: Icons.shield_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final themeMode = switch (c.preferences.themePreference) {
          AppThemePreference.system => ThemeMode.system,
          AppThemePreference.light => ThemeMode.light,
          AppThemePreference.dark => ThemeMode.dark,
        };

        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'PlayPath — Toddler Milestones (0–5)',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          home: c.isLoading
              ? const _LoadingView()
              : c.hasParentAccount
              ? c.isAuthenticated
                    ? c.isLocked
                          ? PinLockScreen(controller: c)
                          : _HomeShell(
                              controller: c,
                              reminderScheduler: widget.reminderScheduler,
                              destinations: _destinations,
                              selectedIndex: _selectedIndex,
                              onSelect: (index) =>
                                  setState(() => _selectedIndex = index),
                            )
                    : ParentLoginScreen(controller: c)
              : _showLogin
              ? ParentLoginScreen(
                  controller: c,
                  onCreateAccount: () => setState(() {
                    _showLogin = false;
                    _showRegistration = true;
                  }),
                )
              : _showRegistration
              ? ParentRegistrationScreen(
                  controller: c,
                  onBack: () => setState(() => _showRegistration = false),
                  onLogin: () => setState(() {
                    _showRegistration = false;
                    _showLogin = true;
                  }),
                  onAccountCreated: () => _registrationCompleted(c),
                )
              : WelcomeScreen(
                  onGetStarted: () => setState(() => _showRegistration = true),
                  onLogin: () => setState(() => _showLogin = true),
                ),
        );
      },
    );
  }

  void _registrationCompleted(AppController controller) {
    setState(() => _showRegistration = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final dialogContext = _navigatorKey.currentContext;
      if (mounted && dialogContext != null) {
        showChildProfileDialog(context: dialogContext, controller: controller);
      }
    });
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell({
    required this.controller,
    required this.reminderScheduler,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
  });

  final AppController controller;
  final ReminderScheduler? reminderScheduler;
  final List<NavDestinationItem> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  final Set<int> _visitedDestinations = {0};

  @override
  void didUpdateWidget(covariant _HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _visitedDestinations.add(widget.selectedIndex);
  }

  Widget _pageFor(int index) => switch (index) {
    0 => DashboardScreen(
      controller: widget.controller,
      onNavigateTab: widget.onSelect,
      onOpenAddChild: () => showChildProfileDialog(
        context: context,
        controller: widget.controller,
      ),
    ),
    1 => MilestonesScreen(controller: widget.controller),
    2 => LearningHubScreen(controller: widget.controller),
    3 => TimelineScreen(controller: widget.controller),
    4 => SettingsScreen(
      controller: widget.controller,
      reminderScheduler: widget.reminderScheduler,
    ),
    _ => const SizedBox.shrink(),
  };

  @override
  Widget build(BuildContext context) {
    final pages = List<Widget>.generate(
      widget.destinations.length,
      (index) => _visitedDestinations.contains(index)
          ? _pageFor(index)
          : const SizedBox.shrink(),
      growable: false,
    );
    final bannerError = widget.controller.bannerError;
    final body = Column(
      children: [
        if (bannerError != null)
          MaterialBanner(
            content: Text(bannerError),
            leading: const Icon(Icons.warning_amber_rounded),
            actions: [
              TextButton(
                onPressed: widget.controller.clearBannerError,
                child: const Text('Dismiss'),
              ),
            ],
          ),
        Expanded(
          child: IndexedStack(index: widget.selectedIndex, children: pages),
        ),
      ],
    );

    final lockEnabled =
        widget.controller.hasPin &&
        widget.controller.preferences.appLockEnabled;

    return AdaptiveShell(
      destinations: widget.destinations,
      selectedIndex: widget.selectedIndex,
      onSelect: (index) {
        setState(() => _visitedDestinations.add(index));
        widget.onSelect(index);
      },
      activeRoleLabel:
          '${widget.controller.activeCaregiver.name} • ${widget.controller.activeRole.label}',
      appLockActive: lockEnabled,
      onLockTap: lockEnabled ? widget.controller.lockNow : null,
      body: body,
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.child_care_rounded,
                size: 30,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text('Loading PlayPath...', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            const SizedBox(width: 140, child: LinearProgressIndicator()),
          ],
        ),
      ),
    );
  }
}
