import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_controller.dart';
import 'core/di/service_locator.dart';
import 'features/reminders/data/local_reminder_scheduler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final locator = ServiceLocator.createDefault();

  // Global error guards prevent raw stack/PII leakage in release builds.
  FlutterError.onError = (details) {
    locator.logger.error(
      'FlutterError',
      'Unhandled framework exception',
      error: details.exception,
    );
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    locator.logger.error(
      'PlatformError',
      'Unhandled platform exception',
      error: error,
    );
    return true;
  };

  final controller = AppController(
    repository: locator.repository,
    config: locator.config,
  );
  unawaited(controller.initialize());

  runApp(
    PlayPathApp(
      controller: controller,
      reminderScheduler: LocalReminderScheduler(),
    ),
  );
}
