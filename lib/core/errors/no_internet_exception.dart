import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Thrown when an API call fails due to no internet (socket/timeout/connection errors).
class NoInternetException implements Exception {}

/// Thrown from HTTP client code paths; UI should never handle it directly — extends [NoInternetException]
/// so shared `on NoInternetException` / global observers treat it the same.
class NoConnectionException extends NoInternetException {}

/// Returns true if [error] is a network/connection error that should be treated as no internet.
bool isNoInternetError(Object error) {
  return error is SocketException ||
      error is TimeoutException ||
      error is http.ClientException ||
      error is OSError;
}

/// True when an async provider / [Future] failed with [NoInternetException] (or a wrapped form).
bool isNoInternetAsyncError(Object? error) {
  if (error == null) return false;
  if (error is NoInternetException || error is NoConnectionException)
    return true;
  final s = error.toString();
  return s.contains('NoInternetException') ||
      s.contains('NoConnectionException');
}

/// Whether this error should trigger the global offline / connection UI.
bool isGlobalOfflineTriggerError(Object error) {
  if (error is NoInternetException || error is NoConnectionException)
    return true;
  return isNoInternetAsyncError(error);
}
