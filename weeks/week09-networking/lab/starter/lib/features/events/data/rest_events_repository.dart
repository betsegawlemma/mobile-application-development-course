import 'package:dio/dio.dart';

import '../../../core/network/app_exception.dart';
import '../domain/event.dart';
import 'dto/event_dto.dart';
import 'events_repository.dart';

/// Talks to the campus_backend REST API.
///
/// Every public method: call dio → map DTOs to domain → convert failures
/// to AppException. The rest of the app sees only Events and
/// AppExceptions.
class RestEventsRepository implements EventsRepository {
  RestEventsRepository(this._dio);

  final Dio _dio;

  static const _pageSize = 100;

  // TODO(lab): Task 3 — implement the five methods; _guard translates the
  // failures. The test file
  // test/features/events/rest_events_repository_test.dart is the
  // contract: read it, then implement the methods. fetchAll and fetchById
  // below work only for the simplest case.
  @override
  Future<List<Event>> fetchAll() => _guard(() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/events',
      queryParameters: {'page': 1, 'limit': _pageSize},
    );
    final pageDto = EventPageDto.fromJson(_body(response));
    return [for (final d in pageDto.items) d.toDomain()];
  });

  @override
  Future<Event?> fetchById(String id) => _guard(() async {
    final response = await _dio.get<Map<String, dynamic>>('/events/$id');
    return EventDto.fromJson(_body(response)).toDomain();
  });

  @override
  Future<Event> create(Event event) async => throw UnimplementedError();

  @override
  Future<Event> update(Event event) async => throw UnimplementedError();

  @override
  Future<void> delete(String id) async => throw UnimplementedError();

  /// Runs [action], translating dio and parsing failures.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    } on FormatException catch (e) {
      throw ParseException(e.message);
    } on TypeError catch (e) {
      // A field with the wrong JSON type (e.g. "isFree": "yes").
      throw ParseException('Unexpected response shape: $e');
    }
  }

  static Map<String, dynamic> _body(Response<Map<String, dynamic>> response) {
    final data = response.data;
    if (data == null) throw const FormatException('Empty response body');
    return data;
  }
}
