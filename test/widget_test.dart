import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playpath/app/app.dart';
import 'package:playpath/app/app_controller.dart';
import 'package:playpath/core/security/secure_storage_service.dart';
import 'package:playpath/core/utils/age_calculator.dart';
import 'package:playpath/features/activities/domain/daily_activity_planner.dart';
import 'package:playpath/features/activities/domain/learning_game.dart';
import 'package:playpath/features/education/data/education_article_catalog.dart';
import 'package:playpath/features/education/presentation/education_screen.dart';
import 'package:playpath/features/milestones/data/milestone_catalog.dart';
import 'package:playpath/features/milestones/data/play_activities_catalog.dart';
import 'package:playpath/features/milestones/domain/models.dart';
import 'package:playpath/features/reminders/domain/reminder_scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/test_doubles.dart';

Future<AppController> _buildController() async {
  final controller = AppController(
    repository: testRepository(),
    config: testConfig(),
  );
  await controller.initialize();
  await controller.registerParent(
    name: 'Alex Morgan',
    email: 'alex@example.com',
    password: 'GrowingUp123',
  );
  return controller;
}

final class _FakeReminderScheduler implements ReminderScheduler {
  bool permissionGranted;
  int permissionRequests = 0;

  _FakeReminderScheduler({this.permissionGranted = true});

  @override
  bool get isSupported => true;

  @override
  String get deliveryNote => 'Test reminders stay local.';

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<void> sync(AppSnapshot snapshot) async {}

  @override
  void dispose() {}
}

void _setSurface(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('welcomes new families and starts child setup', (tester) async {
    _setSurface(tester, const Size(420, 900));
    final controller = AppController(
      repository: testRepository(),
      config: testConfig(),
    );
    await controller.initialize();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('PlayPath'), findsOneWidget);
    expect(find.text('Little steps.\nBig milestones.'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('parent-name')),
      'Alex Morgan',
    );
    await tester.enterText(
      find.byKey(const ValueKey('parent-email')),
      'alex@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('parent-password')),
      'GrowingUp123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('parent-password-confirmation')),
      'GrowingUp123',
    );
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(controller.hasCompletedOnboarding, isTrue);
    expect(controller.hasParentAccount, isTrue);
    expect(controller.isAuthenticated, isTrue);
    expect(controller.activeCaregiver.name, 'Alex Morgan');
    expect(controller.activeCaregiver.email, 'alex@example.com');
    expect(find.text('Add Child Profile'), findsOneWidget);
  });

  testWidgets(
    'registration validates fields and supports password visibility',
    (tester) async {
      _setSurface(tester, const Size(420, 900));
      final controller = AppController(
        repository: testRepository(),
        config: testConfig(),
      );
      await controller.initialize();

      await tester.pumpWidget(PlayPathApp(controller: controller));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a caregiver name.'), findsOneWidget);
      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(
        find.text('Use at least 8 characters for your password.'),
        findsOneWidget,
      );
      expect(find.text('Please confirm your password.'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('toggle-password-visibility')),
      );
      await tester.pump();
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const ValueKey('parent-password')),
                matching: find.byType(TextField),
              ),
            )
            .obscureText,
        isFalse,
      );
    },
  );

  testWidgets('login offers account creation and secure recovery guidance', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 900));
    final controller = AppController(
      repository: testRepository(),
      config: testConfig(),
    );
    await controller.initialize();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(
      find.text('No parent account is saved on this device yet.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Password recovery'), findsOneWidget);
    expect(
      find.textContaining('Password reset is unavailable'),
      findsOneWidget,
    );
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create a parent account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets('Login authenticates the saved parent account', (tester) async {
    _setSurface(tester, const Size(420, 900));
    final storage = InMemorySecureStorageService();
    final config = testConfig(namespace: 'login_widget_test');
    final repository = testRepository(secureStorage: storage, config: config);
    await repository.createParentAccount(
      email: 'alex@example.com',
      password: 'GrowingUp123',
    );
    final controller = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await controller.initialize();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'alex@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'GrowingUp123',
    );
    await tester.tap(find.text('Keep me signed in'));
    await tester.tap(find.widgetWithText(FilledButton, 'Login'));
    await tester.pumpAndSettle();

    expect(controller.isAuthenticated, isTrue);
    expect(find.text("Maya's PlayPath"), findsOneWidget);

    final restarted = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await restarted.initialize();
    expect(restarted.isAuthenticated, isTrue);
  });

  testWidgets('remembered login still enforces the family PIN', (tester) async {
    _setSurface(tester, const Size(420, 900));
    final controller = await _buildController();
    await controller.enablePinLock('1234');
    controller.lockNow();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('PlayPath is Locked'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.text('Unlock Workspace'));
    await tester.pumpAndSettle();

    expect(find.text("Maya's PlayPath"), findsOneWidget);
  });

  testWidgets('logout returns to login and removes remembered session', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 900));
    final storage = InMemorySecureStorageService();
    final config = testConfig(namespace: 'logout_widget_test');
    final controller = AppController(
      repository: testRepository(secureStorage: storage, config: config),
      config: config,
    );
    await controller.initialize();
    await controller.registerParent(
      name: 'Alex Morgan',
      email: 'alex@example.com',
      password: 'GrowingUp123',
    );
    await controller.logoutParent();
    await controller.loginParent(
      email: 'alex@example.com',
      password: 'GrowingUp123',
      rememberLogin: true,
    );

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Family'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Family & Security'), findsOneWidget);

    final logoutButton = find.widgetWithText(OutlinedButton, 'Log out');
    await tester.ensureVisible(logoutButton);
    await tester.pumpAndSettle();
    if (tester.getCenter(logoutButton).dy > 900) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -1600));
      await tester.pumpAndSettle();
    }
    await tester.tap(logoutButton);
    await tester.pumpAndSettle();

    expect(controller.isAuthenticated, isFalse);
    expect(
      (await testRepository(
        secureStorage: storage,
        config: config,
      ).hasRememberedParentSession()).dataOrNull,
      isFalse,
    );
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('reminder settings request permission before saving', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 900));
    final controller = await _buildController();
    final scheduler = _FakeReminderScheduler(permissionGranted: false);

    await tester.pumpWidget(
      PlayPathApp(controller: controller, reminderScheduler: scheduler),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Family'),
      ),
    );
    await tester.pumpAndSettle();

    final toggle = find.byKey(const ValueKey('daily-reminders-toggle'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enable daily reminders'));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 1);
    expect(controller.preferences.reminders.enabled, isFalse);
    expect(find.byKey(const ValueKey('reminder-error')), findsOneWidget);

    scheduler.permissionGranted = true;
    await tester.tap(find.text('Enable daily reminders'));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 2);
    expect(controller.preferences.reminders.enabled, isTrue);
  });

  testWidgets('education articles filter, bookmark, and show their source', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 900));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('learning-hub-mode')),
        matching: find.text('Learn'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Parenting & Development'), findsOneWidget);
    final article = EducationArticleCatalog.all.first;
    final bookmarkButton = find.byKey(ValueKey('bookmark-${article.id}'));
    await tester.ensureVisible(bookmarkButton);
    await tester.pumpAndSettle();
    await tester.tap(bookmarkButton);
    await tester.pumpAndSettle();
    expect(controller.snapshot.bookmarkedArticleIds, contains(article.id));

    final savedFilter = find.byKey(
      const ValueKey('education-bookmarks-filter'),
    );
    await tester.ensureVisible(savedFilter);
    await tester.pumpAndSettle();
    await tester.tap(savedFilter);
    await tester.pumpAndSettle();
    expect(find.text(article.title), findsOneWidget);
    expect(find.text(EducationArticleCatalog.all[1].title), findsNothing);

    final articleCard = find.byKey(ValueKey('education-article-${article.id}'));
    await tester.ensureVisible(articleCard);
    await tester.pumpAndSettle();
    await tester.tap(articleCard);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text(article.sourceName),
      ),
      findsOneWidget,
    );
    expect(find.text('Read the source'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('article-detail-bookmark')),
      findsOneWidget,
    );
  });

  testWidgets('professional guidance shows age-band prompts and contacts', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 900));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('learning-hub-mode')),
        matching: find.text('Learn'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('education-guidance-mode')),
        matching: find.text('Professional guidance'),
      ),
    );
    await tester.pumpAndSettle();

    final ageBand = controller.activeChild.currentAgeBand();
    expect(
      find.text('Conversation starters for ${ageBand.shortLabel}'),
      findsOneWidget,
    );
    expect(
      find.text('United States: state and territory directory'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Outside the United States, ask your local primary-care or child-health service which early-childhood assessment and support services are available in your area.',
      ),
      findsOneWidget,
    );

    final currentBandPrompts = MilestoneCatalog.forBand(ageBand)
        .where((item) => item.pediatricianNote.trim().isNotEmpty)
        .toList();
    expect(currentBandPrompts, isNotEmpty);
    final prompt = currentBandPrompts.first;
    final group = find.byKey(
      ValueKey('guidance-prompts-${prompt.domain.name}'),
    );
    await tester.ensureVisible(group);
    await tester.pumpAndSettle();
    await tester.tap(group);
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey('guidance-prompt-${prompt.id}')),
      findsOneWidget,
    );

    final otherBandPrompt = MilestoneCatalog.all.firstWhere(
      (item) =>
          item.ageBand != ageBand && item.pediatricianNote.trim().isNotEmpty,
    );
    expect(
      find.byKey(ValueKey('guidance-prompt-${otherBandPrompt.id}')),
      findsNothing,
    );
  });

  testWidgets('professional guidance fits a narrow mobile viewport', (
    tester,
  ) async {
    _setSurface(tester, const Size(320, 780));
    final controller = await _buildController();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: EducationScreen(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('education-guidance-mode')),
        matching: find.text('Professional guidance'),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('When you have questions'), findsOneWidget);
  });

  testWidgets('child profiles show age preview and can be added repeatedly', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 900));
    final controller = await _buildController();
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Family'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Child'));
    await tester.pumpAndSettle();

    expect(find.text('Profile photo'), findsOneWidget);
    expect(find.text('Choose photo'), findsOneWidget);
    expect(find.byKey(const ValueKey('child-age-preview')), findsOneWidget);
    final firstAvatarColor = find.bySemanticsLabel('Avatar color 1');
    expect(firstAvatarColor, findsOneWidget);
    expect(tester.getSize(firstAvatarColor).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(firstAvatarColor).height, greaterThanOrEqualTo(48));
    semantics.dispose();

    await tester.enterText(
      find.byKey(const ValueKey('child-name-field')),
      'Luna',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(controller.children, hasLength(3));
    expect(controller.activeChild.name, 'Luna');
    expect(controller.activeChild.ageInMonths(), greaterThanOrEqualTo(0));
  });

  testWidgets('renders the dashboard with bottom navigation on a phone', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 900));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text("Maya's PlayPath"), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Milestones'), findsWidgets);
    expect(
      find.byKey(const ValueKey('journal-history-search'), skipOffstage: false),
      findsNothing,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.auto_stories_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('journal-history-search')),
      findsOneWidget,
    );
  });

  testWidgets('personalizes the dashboard and lists recent family activity', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 900));
    final controller = await _buildController();
    final child = controller.activeChild;
    final milestone = MilestoneCatalog.forBand(child.currentAgeBand()).first;
    final progress = await controller.updateMilestoneProgress(
      childId: child.id,
      milestoneId: milestone.id,
      status: MilestoneStatus.emerging,
    );
    final stageMilestones = MilestoneCatalog.forBand(child.currentAgeBand());
    final emergingCount = stageMilestones
        .where(
          (item) =>
              controller.milestoneProgress(child.id, item.id).status ==
              MilestoneStatus.emerging,
        )
        .length;
    final achievedCount = stageMilestones
        .where(
          (item) =>
              controller.milestoneProgress(child.id, item.id).status ==
              MilestoneStatus.achieved,
        )
        .length;
    final journal = await controller.addJournalEntry(
      title: 'First garden walk',
      note: 'Paused to watch a butterfly together.',
      domain: DevelopmentalDomain.cognitive,
      date: DateTime.now(),
    );
    expect(progress.isSuccess, isTrue);
    expect(journal.isSuccess, isTrue);

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text("Maya's PlayPath"), findsOneWidget);
    expect(
      find.textContaining(
        achievedCount == 0
            ? 'You\'ve noticed $emergingCount emerging skill${emergingCount == 1 ? '' : 's'}'
            : 'Your notes show $achievedCount celebrated milestone${achievedCount == 1 ? '' : 's'} and $emergingCount emerging skill${emergingCount == 1 ? '' : 's'} in this stage.',
      ),
      findsOneWidget,
    );
    expect(find.text('Recent activity'), findsOneWidget);
    expect(find.text('First garden walk'), findsOneWidget);
    expect(find.text('Milestone • Emerging'), findsOneWidget);
    expect(find.text('View journal'), findsOneWidget);

    final journalButton = find.text('View journal');
    await tester.drag(find.byType(ListView).first, const Offset(0, -2400));
    await tester.pumpAndSettle();
    await tester.tap(journalButton);
    await tester.pumpAndSettle();
    expect(find.text('Journal & Timeline'), findsOneWidget);
    expect(find.text('First garden walk'), findsOneWidget);
  });

  testWidgets(
    'compares completed milestone percentages by developmental area',
    (tester) async {
      _setSurface(tester, const Size(420, 1400));
      final controller = await _buildController();
      final child = controller.activeChild;
      final ageBand = child.currentAgeBand();
      final physicalMilestones = MilestoneCatalog.all.where(
        (milestone) =>
            milestone.domain == DevelopmentalDomain.physical &&
            milestone.ageBand.index <= ageBand.index,
      );

      for (final milestone in physicalMilestones) {
        expect(
          (await controller.updateMilestoneProgress(
            childId: child.id,
            milestoneId: milestone.id,
            status: MilestoneStatus.achieved,
          )).isSuccess,
          isTrue,
        );
      }

      await tester.pumpWidget(PlayPathApp(controller: controller));
      await tester.pumpAndSettle();
      expect(find.text('A gentle reminder'), findsOneWidget);
      expect(
        find.textContaining('Age ranges are general guides, not a diagnosis.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Growth by area'));
      await tester.pumpAndSettle();

      final percentages = <DevelopmentalDomain, int>{};
      for (final domain in DevelopmentalDomain.values) {
        final milestones = MilestoneCatalog.all
            .where(
              (milestone) =>
                  milestone.domain == domain &&
                  milestone.ageBand.index <= ageBand.index,
            )
            .toList();
        final achieved = milestones
            .where(
              (milestone) =>
                  controller.milestoneProgress(child.id, milestone.id).status ==
                  MilestoneStatus.achieved,
            )
            .length;
        final percent = (achieved / milestones.length * 100).round();
        percentages[domain] = percent;

        final category = find.byKey(ValueKey('domain-progress-${domain.name}'));
        expect(category, findsOneWidget);
        expect(
          find.descendant(of: category, matching: find.text('$percent%')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: category,
            matching: find.text('$achieved / ${milestones.length} achieved'),
          ),
          findsOneWidget,
        );
      }

      final rankedDomains = DevelopmentalDomain.values.toList()
        ..sort((a, b) {
          final percentOrder = percentages[b]!.compareTo(percentages[a]!);
          return percentOrder != 0 ? percentOrder : a.index.compareTo(b.index);
        });
      for (var index = 0; index < rankedDomains.length - 1; index++) {
        expect(
          tester
              .getTopLeft(
                find.byKey(
                  ValueKey('domain-progress-${rankedDomains[index].name}'),
                ),
              )
              .dy,
          lessThan(
            tester
                .getTopLeft(
                  find.byKey(
                    ValueKey(
                      'domain-progress-${rankedDomains[index + 1].name}',
                    ),
                  ),
                )
                .dy,
          ),
        );
      }
    },
  );

  testWidgets('timeline combines history in date order and filters events', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 1200));
    final controller = await _buildController();
    final child = controller.activeChild;
    final milestone = MilestoneCatalog.all.firstWhere(
      (item) =>
          item.ageBand == child.currentAgeBand() &&
          item.domain == DevelopmentalDomain.physical,
    );
    final milestoneDate = child.birthDate.add(const Duration(days: 30));
    final observationDate = child.birthDate.add(const Duration(days: 60));
    final milestoneUpdate = await controller.updateMilestoneProgress(
      childId: child.id,
      milestoneId: milestone.id,
      status: MilestoneStatus.achieved,
      achievedDate: milestoneDate,
      note: 'Practiced outside with a grown-up nearby.',
    );
    final observation = await controller.addJournalEntry(
      title: 'First little story',
      note: 'Pointed to the pictures and named a favorite.',
      domain: DevelopmentalDomain.language,
      date: observationDate,
    );
    expect(milestoneUpdate.isSuccess, isTrue);
    expect(observation.isSuccess, isTrue);

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.auto_stories_outlined),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('export-progress-report')),
      findsOneWidget,
    );
    final milestoneNote = find.text(
      'Caregiver note: Practiced outside with a grown-up nearby.',
    );
    expect(milestoneNote, findsOneWidget);
    expect(find.text('First little story'), findsOneWidget);
    expect(
      tester.getTopLeft(milestoneNote).dy,
      lessThan(tester.getTopLeft(find.text('First little story')).dy),
    );
    expect(find.text('Milestone achieved'), findsWidgets);
    expect(milestoneNote, findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Milestones'));
    await tester.pumpAndSettle();
    expect(milestoneNote, findsOneWidget);
    expect(find.text('First little story'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Observations'));
    await tester.pumpAndSettle();
    expect(milestoneNote, findsNothing);
    expect(find.text('First little story'), findsOneWidget);

    final languageFilter = find.widgetWithText(ChoiceChip, 'Language');
    await tester.ensureVisible(languageFilter);
    await tester.pumpAndSettle();
    await tester.tap(languageFilter);
    await tester.pumpAndSettle();
    expect(find.text('First little story'), findsOneWidget);
    final editButton = find.byTooltip('Edit observation');
    await tester.ensureVisible(editButton);
    await tester.pumpAndSettle();
    await tester.tap(editButton);
    await tester.pumpAndSettle();
    expect(find.text('Edit Observation'), findsOneWidget);
    expect(find.byKey(const ValueKey('journal-date-picker')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('journal-title-field')),
      'First little story updated',
    );
    await tester.enterText(
      find.byKey(const ValueKey('journal-note-field')),
      'Pointed to the pictures and named a favorite animal.',
    );
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();
    expect(find.text('First little story updated'), findsOneWidget);
    expect(
      controller
          .journalForChild(child.id)
          .singleWhere((entry) => entry.id == observation.dataOrNull!.id)
          .note,
      'Pointed to the pictures and named a favorite animal.',
    );

    final search = find.byKey(const ValueKey('journal-history-search'));
    await tester.ensureVisible(search);
    await tester.pumpAndSettle();
    await tester.enterText(search, 'favorite animal');
    await tester.pumpAndSettle();
    expect(find.text('First little story updated'), findsOneWidget);
    await tester.enterText(search, 'no matching observation');
    await tester.pumpAndSettle();
    expect(find.text('No history matches these filters'), findsOneWidget);
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    expect(find.text('First little story updated'), findsOneWidget);

    expect(find.byTooltip('Delete observation'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete observation'));
    await tester.pumpAndSettle();
    expect(find.text('First little story'), findsNothing);
    expect(find.text('No history matches these filters'), findsOneWidget);
  });

  testWidgets('timeline fits a narrow mobile layout', (tester) async {
    _setSurface(tester, const Size(280, 800));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(Icons.auto_stories_outlined),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Journal & Timeline'), findsOneWidget);
    expect(find.text('Export PDF'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'milestones follow the child age band when the birthday changes',
    (tester) async {
      _setSurface(tester, const Size(420, 900));
      final controller = await _buildController();

      await tester.pumpWidget(PlayPathApp(controller: controller));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Milestones'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Takes first independent steps'), findsOneWidget);
      final today = DateTime.now();
      final child = controller.activeChild;
      final updated = await controller.updateChild(
        child.copyWith(
          birthDate: DateTime(today.year - 3, today.month, today.day),
        ),
      );
      expect(updated.isSuccess, isTrue);
      await tester.pumpAndSettle();

      expect(find.text('Takes first independent steps'), findsNothing);
      expect(
        find.text('Asks "why", "who", and "how" questions'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '3–4 yrs ★'))
            .selected,
        isTrue,
      );
    },
  );

  testWidgets(
    'age-wise review compares records and highlights emerging areas',
    (tester) async {
      _setSurface(tester, const Size(420, 1200));
      final controller = await _buildController();
      final child = controller.activeChild;
      final currentBand = child.currentAgeBand();
      final languageMilestone = MilestoneCatalog.forBand(currentBand)
          .firstWhere(
            (milestone) => milestone.domain == DevelopmentalDomain.language,
          );
      final markedEmerging = await controller.updateMilestoneProgress(
        childId: child.id,
        milestoneId: languageMilestone.id,
        status: MilestoneStatus.emerging,
      );
      final recorded = await controller.addJournalEntry(
        title: 'Shared a new sound',
        note: 'Tried a sound during play.',
        domain: DevelopmentalDomain.language,
        date: DateTime.now(),
      );
      expect(markedEmerging.isSuccess, isTrue);
      expect(recorded.isSuccess, isTrue);

      await tester.pumpWidget(PlayPathApp(controller: controller));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Milestones'),
        ),
      );
      await tester.pumpAndSettle();

      final languageSummary = find.byKey(
        const ValueKey('age-review-domain-language'),
      );
      expect(find.text('Age-wise review'), findsOneWidget);
      expect(
        find.text(
          'Age ranges are general guides, not diagnostic tests. Children develop at different paces; a missing entry only means it has not been recorded here. Talk with your pediatrician if you have concerns.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('age-review-observation-highlights')),
        findsOneWidget,
      );
      expect(find.text('Keep observing'), findsOneWidget);
      expect(
        find.descendant(
          of: languageSummary,
          matching: find.text('1 journal observation'),
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.widgetWithText(ChoiceChip, AgeBand.m0to6.shortLabel),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Selected age group • ${AgeBand.m0to6.shortLabel}'),
        findsOneWidget,
      );
    },
  );

  testWidgets('physical milestone progress is summarized age by age', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 900));
    final controller = await _buildController();
    final child = controller.activeChild;
    final physicalMilestones = MilestoneCatalog.forDomain(
      DevelopmentalDomain.physical,
    );
    final target = MilestoneCatalog.forBand(child.currentAgeBand()).firstWhere(
      (milestone) => milestone.domain == DevelopmentalDomain.physical,
    );
    final achievedBefore = physicalMilestones
        .where(
          (milestone) =>
              controller.milestoneProgress(child.id, milestone.id).status ==
              MilestoneStatus.achieved,
        )
        .length;

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Milestones'),
      ),
    );
    await tester.pumpAndSettle();
    final physicalFilter = find.widgetWithText(FilterChip, 'Physical');
    await tester.ensureVisible(physicalFilter);
    await tester.pumpAndSettle();
    await tester.tap(physicalFilter);
    await tester.pumpAndSettle();

    expect(find.text('Physical development progress'), findsOneWidget);
    expect(
      find.text(
        'Birth to 5 years • $achievedBefore of ${physicalMilestones.length} completed',
      ),
      findsOneWidget,
    );
    for (final band in AgeBand.values) {
      expect(find.text(band.shortLabel), findsWidgets);
    }

    final updated = await controller.updateMilestoneProgress(
      childId: child.id,
      milestoneId: target.id,
      status: MilestoneStatus.achieved,
    );
    expect(updated.isSuccess, isTrue);
    await tester.pumpAndSettle();
    final achievedAfter = physicalMilestones
        .where(
          (milestone) =>
              controller.milestoneProgress(child.id, milestone.id).status ==
              MilestoneStatus.achieved,
        )
        .length;
    expect(
      find.text(
        'Birth to 5 years • $achievedAfter of ${physicalMilestones.length} completed',
      ),
      findsOneWidget,
    );
  });

  testWidgets('cognitive play ideas track explored steps interactively', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 1400));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();

    final firstStep = find.byKey(
      const ValueKey('activity-step-act_scarf_breeze-0'),
    );
    await tester.ensureVisible(firstStep);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(firstStep).value, isFalse);
    await tester.tap(firstStep);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(firstStep).value, isTrue);
    expect(find.text('1 of 3 steps explored'), findsOneWidget);

    final secondStep = find.byKey(
      const ValueKey('activity-step-act_scarf_breeze-1'),
    );
    await tester.ensureVisible(secondStep);
    await tester.pumpAndSettle();
    await tester.tap(secondStep);
    final thirdStep = find.byKey(
      const ValueKey('activity-step-act_scarf_breeze-2'),
    );
    await tester.ensureVisible(thirdStep);
    await tester.pumpAndSettle();
    await tester.tap(thirdStep);
    await tester.pumpAndSettle();
    expect(find.text('3 of 3 steps explored'), findsOneWidget);
    expect(
      find.text('All steps explored! Great thinking together.'),
      findsOneWidget,
    );
  });

  testWidgets('language milestones and play ideas filter by skill and age', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 1400));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Milestones'),
      ),
    );
    await tester.pumpAndSettle();
    final milestoneLanguageFilter = find.widgetWithText(FilterChip, 'Language');
    await tester.ensureVisible(milestoneLanguageFilter);
    await tester.pumpAndSettle();
    await tester.tap(milestoneLanguageFilter);
    await tester.pumpAndSettle();

    expect(find.text('Language skills'), findsOneWidget);
    for (final skill in LanguageSkill.values) {
      expect(find.widgetWithText(FilterChip, skill.label), findsOneWidget);
    }

    await tester.tap(find.widgetWithText(FilterChip, 'Speaking'));
    await tester.pumpAndSettle();
    expect(find.text('Says 3–10 recognizable words'), findsOneWidget);
    expect(find.text('Follows simple 1-step directions'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();
    final activityLanguageFilter = find.widgetWithText(FilterChip, 'Language');
    await tester.ensureVisible(activityLanguageFilter);
    await tester.pumpAndSettle();
    await tester.tap(activityLanguageFilter);
    await tester.pumpAndSettle();

    expect(find.text('Copy My Coo'), findsOneWidget);
    expect(find.text('Name & Point Book Safari'), findsOneWidget);
    expect(
      find.text('Listening • understanding • speaking • communication'),
      findsOneWidget,
    );
  });

  testWidgets('social milestones and parent-child activities are age-based', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 1400));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Milestones'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'All ages'));

    final milestoneSocialFilter = find.widgetWithText(FilterChip, 'Social');
    await tester.ensureVisible(milestoneSocialFilter);
    await tester.pumpAndSettle();
    await tester.tap(milestoneSocialFilter);
    await tester.pumpAndSettle();

    expect(find.text('Social skills'), findsOneWidget);
    for (final skill in SocialSkill.values) {
      expect(find.widgetWithText(FilterChip, skill.label), findsOneWidget);
    }

    await tester.tap(find.widgetWithText(FilterChip, 'Sharing'));
    await tester.pumpAndSettle();
    expect(find.text('Shares toys with gentle reminders'), findsOneWidget);
    expect(find.text('Begins taking turns in play'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();
    final activitySocialFilter = find.widgetWithText(FilterChip, 'Social');
    await tester.ensureVisible(activitySocialFilter);
    await tester.pumpAndSettle();
    await tester.tap(activitySocialFilter);
    await tester.pumpAndSettle();

    expect(
      find.text('Interaction • sharing • cooperation • relationships'),
      findsOneWidget,
    );
    expect(find.text('Smile, Pause & Connect'), findsOneWidget);
    expect(find.text('Pretend Café for Two'), findsOneWidget);
    expect(find.text('Team-Up Building Challenge'), findsOneWidget);
  });

  testWidgets('emotional milestones record observations and show activities', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 1400));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Milestones'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'All ages'));

    final milestoneEmotionalFilter = find.widgetWithText(
      FilterChip,
      'Emotional',
    );
    await tester.ensureVisible(milestoneEmotionalFilter);
    await tester.pumpAndSettle();
    await tester.tap(milestoneEmotionalFilter);
    await tester.pumpAndSettle();

    expect(find.text('Emotional skills'), findsOneWidget);
    for (final skill in EmotionalSkill.values) {
      expect(find.widgetWithText(FilterChip, skill.label), findsOneWidget);
    }

    await tester.tap(find.widgetWithText(FilterChip, 'Self-regulation'));
    await tester.pumpAndSettle();
    const milestoneTitle = 'Settles with a familiar caregiver';
    final milestoneFinder = find.text(milestoneTitle);
    await tester.ensureVisible(milestoneFinder);
    await tester.pumpAndSettle();
    await tester.tap(milestoneFinder);
    await tester.pumpAndSettle();

    expect(find.text('A gentle observation prompt'), findsOneWidget);
    final observationField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText ==
              'e.g., Felt frustrated at cleanup; a song helped.',
    );
    await tester.enterText(observationField, 'Settled after a cuddle.');
    await tester.tap(find.text('Save Update'));
    await tester.pumpAndSettle();
    expect(
      controller
          .milestoneProgress(controller.activeChild.id, 'ms_0_6_soothe')
          .note,
      'Settled after a cuddle.',
    );

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();
    final activityEmotionalFilter = find.widgetWithText(
      FilterChip,
      'Emotional',
    );
    await tester.ensureVisible(activityEmotionalFilter);
    await tester.pumpAndSettle();
    await tester.tap(activityEmotionalFilter);
    await tester.pumpAndSettle();

    expect(find.text('Comfort Cues Together'), findsOneWidget);
    expect(find.text('My Calm-Down Choices'), findsOneWidget);
    expect(
      find.text(
        'Emotion recognition • expression • confidence • self-regulation',
      ),
      findsOneWidget,
    );
  });

  testWidgets('activity library filters formats and records completion', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 1400));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Activity Library'), findsOneWidget);
    final trackedActivityCount =
        PlayActivitiesCatalog.all.length + LearningGame.values.length;
    expect(
      find.text('0 of $trackedActivityCount activities complete'),
      findsOneWidget,
    );

    final drawingFilter = find.widgetWithText(FilterChip, 'Drawing');
    await tester.ensureVisible(drawingFilter);
    await tester.pumpAndSettle();
    await tester.tap(drawingFilter);
    await tester.pumpAndSettle();
    expect(find.text('Big Shape Marks'), findsOneWidget);
    expect(find.text('Sidewalk Chalk Town'), findsOneWidget);
    expect(find.text('Draw & Tell a Little Story'), findsOneWidget);

    final growingFilter = find.widgetWithText(FilterChip, 'Growing');
    await tester.ensureVisible(growingFilter);
    await tester.pumpAndSettle();
    await tester.tap(growingFilter);
    await tester.pumpAndSettle();
    expect(find.text('Big Shape Marks'), findsNothing);
    expect(find.text('Sidewalk Chalk Town'), findsOneWidget);
    expect(find.text('Draw & Tell a Little Story'), findsOneWidget);

    final allDifficulties = find.widgetWithText(
      FilterChip,
      'All difficulty levels',
    );
    await tester.ensureVisible(allDifficulties);
    await tester.pumpAndSettle();
    await tester.tap(allDifficulties);
    await tester.pumpAndSettle();

    final completionButton = find.byKey(
      const ValueKey('complete-activity-act_big_shape_marks'),
    );
    await tester.ensureVisible(completionButton);
    await tester.pumpAndSettle();
    await tester.tap(completionButton);
    await tester.pumpAndSettle();

    final childId = controller.activeChild.id;
    expect(
      controller.isActivityCompleted(childId, 'act_big_shape_marks'),
      isTrue,
    );
    expect(
      find.text('1 of $trackedActivityCount activities complete'),
      findsOneWidget,
    );

    final completedFilter = find.widgetWithText(FilterChip, 'Completed');
    await tester.ensureVisible(completedFilter);
    await tester.pumpAndSettle();
    await tester.tap(completedFilter);
    await tester.pumpAndSettle();
    expect(find.text('Big Shape Marks'), findsOneWidget);
    expect(find.text('Sidewalk Chalk Town'), findsNothing);
  });

  testWidgets('shows a personalized daily plan with activity details', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 1600));
    final controller = await _buildController();
    final child = controller.activeChild;
    final ageBand = child.currentAgeBand();
    final suggestions = DailyActivityPlanner.suggest(
      childId: child.id,
      ageBand: ageBand,
      date: DateTime.now(),
    );

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Today's learning plan"), findsOneWidget);
    expect(
      find.text('Personalized for ${child.name} • ${ageBand.shortLabel}'),
      findsOneWidget,
    );
    expect(
      find.text(
        '${suggestions.length} ideas • about '
        '${suggestions.fold<int>(0, (total, activity) => total + activity.durationMinutes)} '
        'minutes of play',
      ),
      findsOneWidget,
    );

    for (final activity in suggestions) {
      final activityCard = find.byKey(ValueKey('daily-plan-${activity.id}'));
      expect(activityCard, findsOneWidget);
      expect(
        find.descendant(
          of: activityCard,
          matching: find.text('${activity.durationMinutes} min'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: activityCard,
          matching: find.text(activity.materials.join(' • ')),
        ),
        findsOneWidget,
      );
      for (final step in activity.steps) {
        expect(
          find.descendant(of: activityCard, matching: find.text(step)),
          findsOneWidget,
        );
      }
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('memory game rewards a match and saves completion', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 1200));
    final controller = await _buildController();
    final child = controller.activeChild;
    final ageBand = child.currentAgeBand();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();

    final launchButton = find.byKey(
      ValueKey('launch-${LearningGame.memoryPairs.id}'),
    );
    await tester.ensureVisible(launchButton);
    await tester.pumpAndSettle();
    await tester.tap(launchButton);
    await tester.pumpAndSettle();

    final pairCount = ageBand.index >= AgeBand.y3to4.index ? 3 : 2;
    for (var pair = 0; pair < pairCount; pair++) {
      await tester.tap(find.byKey(ValueKey('game-memory-card-$pair')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey('game-memory-card-${pair + pairCount}')),
      );
      await tester.pumpAndSettle();
    }

    expect(find.text('You did it!'), findsOneWidget);
    expect(
      controller.isActivityCompleted(child.id, LearningGame.memoryPairs.id),
      isTrue,
    );
    await tester.tap(find.text('Play again'));
    await tester.pumpAndSettle();
    for (var pair = 0; pair < pairCount; pair++) {
      await tester.tap(find.byKey(ValueKey('game-memory-card-$pair')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ValueKey('game-memory-card-${pair + pairCount}')),
      );
      await tester.pumpAndSettle();
    }
    expect(
      controller.isActivityCompleted(child.id, LearningGame.memoryPairs.id),
      isTrue,
    );
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Played • Play again'), findsOneWidget);
  });

  testWidgets('picture matching and shape games are playable', (tester) async {
    _setSurface(tester, const Size(420, 1200));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();

    final pictureGame = LearningGame.pictureMatch;
    final pictureLaunch = find.byKey(ValueKey('launch-${pictureGame.id}'));
    await tester.ensureVisible(pictureLaunch);
    await tester.pumpAndSettle();
    await tester.tap(pictureLaunch);
    await tester.pumpAndSettle();
    for (var round = 0; round < 3; round++) {
      await tester.tap(find.byKey(const ValueKey('game-picture-choice-1')));
      await tester.pumpAndSettle();
    }
    expect(find.text('You did it!'), findsOneWidget);
    expect(
      controller.isActivityCompleted(controller.activeChild.id, pictureGame.id),
      isTrue,
    );
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    final shapeGame = LearningGame.shapeFinder;
    final shapeLaunch = find.byKey(ValueKey('launch-${shapeGame.id}'));
    await tester.ensureVisible(shapeLaunch);
    await tester.pumpAndSettle();
    await tester.tap(shapeLaunch);
    await tester.pumpAndSettle();
    for (final shape in ['circle', 'square', 'triangle']) {
      await tester.tap(find.byKey(ValueKey('game-shape-$shape')));
      await tester.pumpAndSettle();
    }
    expect(find.text('You did it!'), findsOneWidget);
    expect(
      controller.isActivityCompleted(controller.activeChild.id, shapeGame.id),
      isTrue,
    );
  });

  testWidgets('activity library fits a narrow mobile layout', (tester) async {
    _setSurface(tester, const Size(280, 800));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Play'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Activity Library'), findsOneWidget);
    expect(find.text('Play progress'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('adapts dashboard controls to narrow mobile widths', (
    tester,
  ) async {
    _setSurface(tester, const Size(280, 800));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text("Maya's PlayPath"), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses the expanded sidebar on desktop-width web', (tester) async {
    _setSurface(tester, const Size(1440, 1000));
    final controller = await _buildController();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('PlayPath'), findsWidgets);
    expect(find.text('Family'), findsWidgets);
  });

  testWidgets('PIN gate blocks the workspace until unlocked', (tester) async {
    _setSurface(tester, const Size(420, 900));
    final controller = await _buildController();
    await controller.enablePinLock('1234');
    controller.lockNow();

    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('PlayPath is Locked'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.text('Unlock Workspace'));
    await tester.pumpAndSettle();

    expect(find.text('PlayPath is Locked'), findsNothing);
    expect(find.text("Maya's PlayPath"), findsOneWidget);
  });

  testWidgets('secure-storage errors fail closed during startup', (
    tester,
  ) async {
    _setSurface(tester, const Size(420, 900));
    final controller = AppController(
      repository: testRepository(secureStorage: FailingSecureStorageService()),
      config: testConfig(),
    );

    await controller.initialize();
    await tester.pumpWidget(PlayPathApp(controller: controller));
    await tester.pumpAndSettle();

    expect(controller.isLocked, isTrue);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(
      find.text('Could not verify the App Lock configuration.'),
      findsOneWidget,
    );
  });
}
