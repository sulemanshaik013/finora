import 'package:flutter/foundation.dart';

class AppLogger {
  /// Debug logs: only visible in debug builds. No-op in release/profile.
  static void debug(String message) {
    if (kDebugMode) {
      debugPrint('[DEBUG] $message');
    }
    // Release build: intentional no-op — no financial data in logs
  }

  /// Warnings: active in all builds, but callers must NOT pass raw
  /// financial data (amounts, merchant names) in the message.
  static void warning(String message) {
    debugPrint('[WARN] $message');
  }

  /// Errors: active in all builds. Passes to Flutter's error reporter.
  /// Callers must NOT pass raw financial data in message or error objects.
  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    debugPrint('[ERROR] $message${error != null ? ': $error' : ''}');
    if (stackTrace != null && kDebugMode) {
      debugPrint(stackTrace.toString());
    }
    // In production, forward to crash reporting (Firebase Crashlytics, Sentry, etc.)
    // FlutterError.reportError(FlutterErrorDetails(...));  // wire up as needed
  }
}
