import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../milestones/domain/models.dart';
import '../domain/reminder_content.dart';
import '../domain/reminder_scheduler.dart';

final class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler({FlutterLocalNotificationsPlugin? notifications})
    : _notifications = notifications ?? FlutterLocalNotificationsPlugin();

  static const _notificationId = 7305;
  static const _channelId = 'playpath_daily_reminders';

  final FlutterLocalNotificationsPlugin _notifications;
  Future<void>? _initialization;
  Future<void> _syncQueue = Future<void>.value();
  Timer? _webTimer;
  String? _lastSyncKey;
  int _webScheduleGeneration = 0;

  @override
  bool get isSupported =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  @override
  String get deliveryNote {
    if (kIsWeb) {
      return 'Browser reminders appear only while PlayPath is open in this browser.';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'Android reminders are scheduled on this device each day.';
    }
    return 'Daily notifications are available on Android and the web.';
  }

  Future<void> _ensureInitialized() async {
    _initialization ??= _notifications
        .initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
            web: WebInitializationSettings(),
          ),
        )
        .then((initialized) {
          if (initialized != true) {
            throw Exception(
              'The reminder notification service did not initialize.',
            );
          }
        });
    try {
      await _initialization;
    } on Exception {
      _initialization = null;
      rethrow;
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!isSupported) return false;
    await _ensureInitialized();

    if (kIsWeb) {
      final web = _notifications
          .resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin
          >();
      if (web == null) {
        throw Exception('Browser notification support is unavailable.');
      }
      return await web.requestNotificationsPermission() ?? false;
    }

    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) {
      throw Exception('Android notification support is unavailable.');
    }
    return await android.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> sync(AppSnapshot snapshot) {
    if (!isSupported) return Future<void>.value();
    final queued = _syncQueue.then<void>(
      (_) => _syncSnapshot(snapshot),
      onError: (Object _, StackTrace _) => _syncSnapshot(snapshot),
    );
    _syncQueue = queued;
    return queued;
  }

  Future<void> _syncSnapshot(AppSnapshot snapshot) async {
    await _ensureInitialized();

    ChildProfile? child;
    for (final candidate in snapshot.children) {
      if (candidate.id == snapshot.activeChildId) {
        child = candidate;
        break;
      }
    }
    final content = child == null
        ? null
        : ReminderNotificationContent.build(
            child: child,
            preferences: snapshot.preferences.reminders,
            milestoneProgress:
                snapshot.progressByChild[child.id] ??
                const <String, MilestoneProgress>{},
            completedActivityIds:
                snapshot.completedActivityIdsByChild[child.id] ?? const {},
          );
    final preferences = snapshot.preferences.reminders;
    final syncKey = jsonEncode([
      preferences.toJson(),
      child?.id,
      content?.title,
      content?.body,
    ]);
    if (syncKey == _lastSyncKey) return;

    _webScheduleGeneration++;
    _webTimer?.cancel();
    _webTimer = null;
    await _notifications.cancel(id: _notificationId);

    if (!preferences.enabled || content == null) {
      _lastSyncKey = syncKey;
      return;
    }
    if (kIsWeb) {
      _scheduleWebReminder(preferences, content);
      _lastSyncKey = syncKey;
      return;
    }

    tz_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localTimezone.identifier));
    final now = tz.TZDateTime.now(tz.local);
    var nextTime = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      preferences.hour,
      preferences.minute,
    );
    if (!nextTime.isAfter(now)) {
      nextTime = nextTime.add(const Duration(days: 1));
    }

    await _notifications.zonedSchedule(
      id: _notificationId,
      title: content.title,
      body: content.body,
      scheduledDate: nextTime,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'PlayPath reminders',
          channelDescription: 'Daily milestone and activity reminders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    _lastSyncKey = syncKey;
  }

  void _scheduleWebReminder(
    ReminderPreferences preferences,
    ReminderNotificationContent content,
  ) {
    final now = DateTime.now();
    var nextTime = DateTime(
      now.year,
      now.month,
      now.day,
      preferences.hour,
      preferences.minute,
    );
    if (!nextTime.isAfter(now)) {
      nextTime = nextTime.add(const Duration(days: 1));
    }
    final generation = _webScheduleGeneration;
    _webTimer = Timer(nextTime.difference(now), () {
      unawaited(_showWebReminderAndRearm(preferences, content, generation));
    });
  }

  Future<void> _showWebReminderAndRearm(
    ReminderPreferences preferences,
    ReminderNotificationContent content,
    int generation,
  ) async {
    if (generation != _webScheduleGeneration || !preferences.enabled) return;
    try {
      await _notifications.show(
        id: _notificationId,
        title: content.title,
        body: content.body,
        notificationDetails: const NotificationDetails(
          web: WebNotificationDetails(),
        ),
      );
    } on Exception catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'PlayPath reminders',
          context: ErrorDescription('while showing a browser reminder'),
        ),
      );
    } finally {
      if (preferences.enabled && generation == _webScheduleGeneration) {
        _scheduleWebReminder(preferences, content);
      }
    }
  }

  @override
  void dispose() {
    _webScheduleGeneration++;
    _webTimer?.cancel();
    _webTimer = null;
  }
}
