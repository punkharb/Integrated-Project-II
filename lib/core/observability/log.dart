import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

enum LogLevel { debug, info, warn, error }

class Log {
  Log._();

  static void debug(String message, {Map<String, Object?>? context}) {
    _emit(LogLevel.debug, message, context);
  }

  static void info(String message, {Map<String, Object?>? context}) {
    _emit(LogLevel.info, message, context);
  }

  static void warn(String message, {Map<String, Object?>? context}) {
    _emit(LogLevel.warn, message, context);
    if (!kIsWeb) {
      try {
        FirebaseCrashlytics.instance.log(
          _format(LogLevel.warn, message, context),
        );
      } catch (_) {}
    }
  }

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, Object?>? context,
    bool fatal = false,
  }) {
    _emit(LogLevel.error, message, context, error: error, stack: stackTrace);
    if (!kIsWeb) {
      FirebaseCrashlytics.instance.log(
        _format(LogLevel.error, message, context),
      );
      FirebaseCrashlytics.instance.recordError(
        error ?? message,
        stackTrace,
        fatal: fatal,
        reason: message,
      );
    }
  }

  static void _emit(
    LogLevel level,
    String message,
    Map<String, Object?>? context, {
    Object? error,
    StackTrace? stack,
  }) {
    if (kReleaseMode && level == LogLevel.debug) return;
    debugPrint(_format(level, message, context));
    if (error != null) debugPrint('  error: $error');
    if (stack != null) debugPrintStack(stackTrace: stack);
  }

  static String _format(
    LogLevel level,
    String message,
    Map<String, Object?>? context,
  ) {
    final tag = level.name.toUpperCase().padRight(5);
    final ctx = (context == null || context.isEmpty) ? '' : ' $context';
    return '[$tag] $message$ctx';
  }
}
