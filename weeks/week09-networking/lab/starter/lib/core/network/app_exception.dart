import 'package:dio/dio.dart';

/// Errors the UI can show. A sealed hierarchy: a `switch` over an
/// AppException must handle every case.
///
/// The data layer converts low-level failures (DioException, socket
/// errors, bad JSON) into these; the rest of the app never sees dio.
sealed class AppException implements Exception {
  const AppException(this.message);

  /// A short sentence suitable for a snackbar or an error view.
  final String message;

  @override
  String toString() => '$runtimeType: $message';

  /// Maps a DioException to the closest AppException.
  // TODO(lab): Task 2 — return the case that matches the failure. The
  // table in lab Task 2 is the requirement; your Task 2a test and
  // test/features/events/rest_events_repository_test.dart are the
  // specification.
  static AppException fromDio(DioException e) {
    return NetworkException(e.message ?? 'Network error');
  }
}

/// Could not reach the server, or it did not answer in time.
final class NetworkException extends AppException {
  const NetworkException(super.message);
}

/// The server answered with 5xx.
final class ServerException extends AppException {
  const ServerException(this.statusCode, super.message);
  final int statusCode;
}

/// 404.
final class NotFoundException extends AppException {
  const NotFoundException(super.message);
}

/// 400 or 422: the server rejected what we sent.
final class ValidationException extends AppException {
  const ValidationException(super.message);
}

/// The response was not in the shape we expected.
final class ParseException extends AppException {
  const ParseException(super.message);
}
