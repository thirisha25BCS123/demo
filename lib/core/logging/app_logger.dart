import 'package:flutter/foundation.dart';

enum LogLevel { debug, info, warning, error }

/// Structured logger that automatically redacts sensitive child/caregiver values.
///
/// Never logs raw PINs, salts, hashes, tokens, or private notes.
final class AppLogger {
  AppLogger({this.verbose = false});

  final bool verbose;

  static final RegExp _sensitiveKeys = RegExp(
    r'(pin|passcode|password|secret|token|salt|hash|key|note|email|phone|ssn)',
    caseSensitive: false,
  );

  void debug(String tag, String message, {Map<String, Object?>? context}) {
    if (!verbose) return;
    _emit(LogLevel.debug, tag, message, context: context);
  }

  void info(String tag, String message, {Map<String, Object?>? context}) {
    _emit(LogLevel.info, tag, message, context: context);
  }

  void warning(String tag, String message, {Map<String, Object?>? context}) {
    _emit(LogLevel.warning, tag, message, context: context);
  }

  void error(
    String tag,
    String message, {
    Object? error,
    Map<String, Object?>? context,
  }) {
    _emit(LogLevel.error, tag, message, context: context, error: error);
  }

  /// Replaces values for sensitive keys before any message reaches logs.
  static Map<String, Object?> redactContext(Map<String, Object?>? context) {
    if (context == null || context.isEmpty) return const {};
    return {
      for (final entry in context.entries)
        entry.key: _sensitiveKeys.hasMatch(entry.key) ? '[REDACTED]' : entry.value,
    };
  }

  void _emit(
    LogLevel level,
    String tag,
    String message, {
    Map<String, Object?>? context,
    Object? error,
  }) {
    final safeContext = redactContext(context);
    final ctxSuffix = safeContext.isEmpty ? '' : ' $safeContext';
    final errSuffix = error == null ? '' : ' error=${error.runtimeType}';
    final line = '[${level.name.toUpperCase()}][$tag] $message$ctxSuffix$errSuffix';
    if (kDebugMode) {
      debugPrint(line);
    }
  }
}
