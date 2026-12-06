import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Logger internal yang hanya aktif di mode debug dan menyamarkan kredensial.
class SecureLogger {
  static final RegExp _googleKeyPattern = RegExp(r'AIza[0-9A-Za-z\-_]{10,}');
  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  /// Menyamarkan API key dan Bearer token agar tidak bocor ke log.
  static String redact(String input) {
    return input
        .replaceAll(_googleKeyPattern, '[REDACTED_API_KEY]')
        .replaceAll(_bearerPattern, 'Bearer [REDACTED_TOKEN]');
  }

  static void logDebug(String message, {String name = 'app.debug'}) {
    if (kDebugMode) {
      developer.log(redact(message), name: name);
    }
  }
}