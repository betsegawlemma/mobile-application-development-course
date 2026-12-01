---
marp: true
theme: course
title: "Week 9 — Networking: REST web services"
paginate: true
footer: "Mobile Applications Development · Week 9 · Betsegaw Lemma · AAU"
---

<!-- _class: lead -->
<!-- _paginate: false -->

# Networking: REST web services

Week 9 · Mobile Applications Development
B.Sc. Computer Science · Addis Ababa University

---

## Lecture topics

1. HTTP for mobile developers
2. The course backend and its contract
3. The client: `dio`
4. DTOs and the domain model
5. Errors the UI can use
6. Create, read, update, delete
7. Testing without a network
8. When a request fails
9. Other web-service styles: an overview

---

<!-- _class: lead -->

# 1 · HTTP for mobile developers

---

## Request and response

```
App                                   campus_backend
 │  GET /events?page=1&limit=20              │
 │  accept: application/json                 │
 │ ─────────────────────────────────────────►│
 │                                           │
 │  200 OK · content-type: application/json  │
 │  {"items": [...], "total": 6}             │
 │ ◄─────────────────────────────────────────│
```

The service is where data is shared between users, survives a lost phone, and does what a phone cannot.

---

## Methods

| Method | Meaning | Body | Success |
|---|---|---|---|
| `GET` | read, no side effects | — | 200 |
| `POST` | create | JSON | 201 |
| `PUT` | replace | JSON | 200 |
| `PATCH` | change part | JSON | 200 |
| `DELETE` | remove | — | 204 |

---

## Status codes

- **2xx** success
- **3xx** redirect (the client library follows it)
- **4xx** the client's fault — 400 bad request · 401 not signed in · 403 not allowed · 404 not found · **422 validation failed** · 429 too many requests
- **5xx** the server's fault

Retrying a **422** will never help. Retrying a **503** after a pause often will.

---

## Headers, bodies, timeouts

```
content-type: application/json        what the body is
accept: application/json              what we can read
authorization: Bearer <token>         who we are (week 10)
```

**Timeouts are not optional on a phone.**
No timeout ⇒ a spinner that never ends.

```dart
// lab/starter/lib/core/network/api_config.dart
static const connectTimeout = Duration(seconds: 5);
static const receiveTimeout = Duration(seconds: 10);
```

---

<!-- _class: lead -->

# 2 · The course backend

---

## backend/ — a small Dart server

```bash
cd backend && dart run bin/server.dart      # http://localhost:8080
```

| Path | Purpose |
|---|---|
| `GET /events?page=&limit=` | paged list, soonest first |
| `GET /events/{id}` | one event · 404 if missing |
| `POST /events` | create · 201 · 422 on bad input |
| `PUT /events/{id}` · `DELETE /events/{id}` | update · delete |
| `GET /fail` | **always 500** — for error handling |
| `GET /slow?seconds=15` | answers after 15 s (default 3) — for timeouts |

Contract: `backend/openapi.yaml` · Requests: `backend/requests.http`

---

## Try the API before writing Dart

```bash
curl -s localhost:8080/events?limit=2 | jq

curl -s -X POST localhost:8080/events \
  -H 'content-type: application/json' \
  -d '{"title":"Demo","start":"2026-11-05T15:00:00.000","venue":"technology"}'
```

Reaching it from a device:

| Client | Address |
|---|---|
| Android emulator | `http://10.0.2.2:8080` |
| iOS simulator | `http://localhost:8080` |
| Physical phone | the computer's LAN address, same Wi-Fi |

`flutter run --dart-define=API_URL=http://192.168.1.20:8080`

---

<!-- _class: lead -->

# 3 · The client: dio

---

## One configured client

```dart
// lab/solution/lib/core/network/dio_provider.dart
@riverpod
Dio dio(Ref ref) {
  final dio = Dio(BaseOptions(
    baseUrl: ApiConfig.baseUrl,
    connectTimeout: ApiConfig.connectTimeout,
    receiveTimeout: ApiConfig.receiveTimeout,
    headers: {'accept': 'application/json'},
  ));
  if (kDebugMode) {
    dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: true, …));
  }
  return dio;
}
```

`package:http` is smaller; `dio` adds base URL, timeouts, **interceptors**, typed responses, cancellation.

---

## Interceptors

Run on **every** request and response:

- logging (here, in debug builds)
- authentication: attach the token, refresh it on 401 (week 10)
- retry for idempotent requests
- caching

```dart
// lab/starter/lib/exercises/lecture_networking.dart
final response = await _dio.get<Map<String, dynamic>>('/rooms');
final items = response.data?['rooms'];   // already decoded JSON
```

Non-2xx ⇒ `DioException(type: badResponse)` · timeout ⇒ its own type

---

<!-- _class: lead -->

# 4 · DTOs and the domain

---

## Two shapes, one mapping

| Wire (`EventDto`) | Domain (`Event`) |
|---|---|
| `start: String` (ISO-8601) | `start: DateTime` |
| `venue: String` (enum name) | `venue: Venue` |
| wrapped in `{"items": …, "total": …}` | a `List<Event>` |

An API rename touches **one file**.

---

## The DTO

```dart
// lab/solution/lib/features/events/data/dto/event_dto.dart
@JsonSerializable()
class EventDto {
  factory EventDto.fromJson(Map<String, dynamic> json) => _$EventDtoFromJson(json);

  final String id, title, start, venue, description;
  final bool isFree;

  Event toDomain() {
    final venueValue = Venue.values.where((v) => v.name == venue).firstOrNull;
    if (venueValue == null) throw FormatException('Unknown venue "$venue"');
    return Event(id: id, title: title, start: DateTime.parse(start),
                 venue: venueValue, description: description, isFree: isFree);
  }

  static EventDto fromDomain(Event e) => EventDto(…, start: e.start.toIso8601String(), venue: e.venue.name, …);
}
```

`toDomain` is where the response is **checked**, not trusted.

---

<!-- _class: lead -->

# 5 · Errors the UI can use

---

## A sealed error type

```dart
// lab/solution/lib/core/network/app_exception.dart
sealed class AppException implements Exception {
  const AppException(this.message);
  final String message;        // a sentence fit for a snackbar
}

final class NetworkException    extends AppException {}   // offline, timeout
final class ServerException     extends AppException {}   // 5xx
final class NotFoundException   extends AppException {}   // 404
final class ValidationException extends AppException {}   // 400 / 422
final class ParseException      extends AppException {}   // wrong shape
```

The UI never imports `dio`.

---

## Translating at the boundary

The lecture example: a study-room booking API.

```dart
// lab/starter/lib/exercises/lecture_networking.dart
static BookingFailure fromDio(DioException e) => switch (e.type) {
  DioExceptionType.connectionTimeout ||
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout => const BookingOffline(
    'The booking service did not answer in time',
  ),
  DioExceptionType.connectionError => const BookingOffline(
    'Cannot reach the booking service',
  ),
  DioExceptionType.badResponse => _fromResponse(e.response),
  _ => BookingOffline(e.message ?? 'Network problem'),
};
```

`_fromResponse`: 409 ⇒ `RoomTaken` · 401/403 ⇒ `NotSignedIn` · other ⇒ `BookingServerError`, with the server's `detail` text when present.

---

## Every method guarded

```dart
// lab/solution/lib/features/events/data/rest_events_repository.dart
Future<T> _guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on DioException catch (e) {
    throw AppException.fromDio(e);
  } on FormatException catch (e) {
    throw ParseException(e.message);
  } on TypeError catch (e) {                    // "isFree": "yes"
    throw ParseException('Unexpected response shape: $e');
  }
}
```

`fetchById` turns 404 into **null** — "no such event" is a normal answer there.

---

## The UI decides what to say

```dart
// lab/starter/lib/exercises/lecture_networking.dart
String describeFailure(BookingFailure failure) => switch (failure) {
  RoomTaken() => 'Choose another time. ${failure.message}',
  BookingOffline() => 'Not booked. Check the connection and try again.',
  NotSignedIn() => failure.message,
  BookingServerError() ||
  BadRoomData() => 'Something went wrong: ${failure.message}',
};
```

`sealed` ⇒ add a case to the hierarchy and **every** switch stops compiling until it is handled.

---

<!-- _class: pause -->

## Which exception, and what should the UI do?

1. Aeroplane mode is on
2. The title field was left empty and the server rejected it
3. The event was deleted by someone else a second ago
4. The API now sends `"start": 1762329600`

---

<!-- _class: lead -->

# 6 · CRUD

---

## Create: the server chooses the id

```dart
// lab/starter/lib/exercises/lecture_networking.dart
Future<Booking> book(String roomId, DateTime start) => _run(() async {
  final response = await _dio.post<Map<String, dynamic>>(
    '/bookings',
    data: {'room_id': roomId, 'start': start.toIso8601String()},
  );
  final data = response.data;
  if (data == null) throw const FormatException('Empty response body');
  return Booking(id: data['booking_id'] as String, roomId: roomId,
                 start: DateTime.parse(data['start'] as String));
});
```

`PUT` and `DELETE` follow the same pattern · the events API also has **pages**: follow them until `total`.

---

## The notifier and the screen

```dart
// lab/solution/lib/features/events/data/events_providers.dart
Future<void> refresh() async {
  state = await AsyncValue.guard(_repo.fetchAll);   // data or error, no try/catch
}

Future<Event> create(Event draft) async {
  final created = await _repo.create(draft);
  state = AsyncData([...?state.value, created]);
  return created;
}
```

```dart
RefreshIndicator(
  onRefresh: () => ref.read(eventsProvider.notifier).refresh(),
  child: ListView.builder(…),
)
```

The screens barely changed — the repository interface absorbed the rest.

---

<!-- _class: lead -->

# 7 · Testing without a network

---

## Replace dio's transport

```dart
// lab/solution/test/fake_http_adapter.dart
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);
  final Future<FakeResponse> Function(RequestOptions request) handler;
  final List<RequestOptions> requests = [];     // for assertions
}

dio.httpClientAdapter = FakeHttpAdapter((req) async => FakeResponse.json(200, {...}));
```

No socket · no server · any failure on demand.

---

## What the tests assert

```dart
// lab/solution/test/features/events/rest_events_repository_test.dart
test('a 500 becomes ServerException with the server message', () async {
  install((_) async => FakeResponse.json(500, {'error': 'Simulated server failure'}));
  await expectLater(repo.fetchAll,
      throwsA(isA<ServerException>().having((e) => e.message, 'message', 'Simulated server failure')));
});

test('POSTs the DTO without an id', () async {
  final adapter = install((req) async => FakeResponse.json(201, {...req.data as Map, 'id': 'e9'}));
  await repo.create(draft);
  expect((adapter.requests.single.data as Map).containsKey('id'), isFalse);
});
```

Repository ⇄ fake adapter · notifier and screens ⇄ fake repository · backend ⇄ its own tests

In the lab you write one of these tests **first** and see it fail.

---

<!-- _class: lead -->

# 8 · When a request fails

---

## A procedure, not a guess

1. **Read the status code and the body** — the `LogInterceptor` lines in the `flutter run` terminal (`flutter logs` on a phone)
2. **Check the address** — host, port, path, query
3. **Send the same request outside the app** — `curl -i …` or `requests.http`; read the server's log line
4. **Decide where the error is** — status as the contract says ⇒ the app's mapping · wrong status ⇒ the request
5. **Timeouts** — DevTools *Network* tab: a request that ends after exactly `receiveTimeout` was stopped by the app

Fix only after step 4.

---

<!-- _class: pause -->

## Request or mapping?

The log shows `statusCode: 200` and a body without `items`.
The screen shows *Unexpected response shape*.

Where is the error, and which step told you?

---

<!-- _class: lead -->

# 9 · Other web-service styles

---

## Other web-service styles: an overview

| Style | What it does | Fits |
|---|---|---|
| **REST + JSON** | one URL per resource, HTTP methods | most apps; this course |
| **GraphQL** | one query names exactly the fields needed | screens that combine several resources |
| **WebSockets** | one connection stays open; both sides send at any time | chat, live scores |
| **gRPC** | function calls with compact binary messages | services talking to services |

DTO · repository · sealed failures — the same structure with every style.

---

## Lab topics

1. Explore the API with `requests.http` or `curl`; read `openapi.yaml`
2. Write the 422 test first, then implement `AppException.fromDio`
3. Implement `RestEventsRepository`; find the error in a `_guard`
4. Run against the server: stopped server, `/fail`, a timeout with `/slow?seconds=15`; follow the procedure
5. Create an event from the app, with per-case messages and `mounted`
6. Check a saved assistant answer about dio
7. Your own design: a register endpoint
8. Extra task: infinite scrolling

AI-use levels 2–3 (Task 6 is 0). Checkpoint A after Task 3, Checkpoint B after Task 7, then the exit task. **Milestone 2 is due after next week.**

---

## Before the next lecture

- Create a Google account if you do not have one (at no cost) — week 10 uses Firebase
- Read *Get to know Firebase for Flutter* (firebase.google.com/docs/flutter/setup)
- Do the lab's "Before the next lab" checklist **while you have internet**: Node.js LTS, JDK 21+, `npm install -g firebase-tools`, start the emulators once

---

<!-- _class: lead -->
<!-- _paginate: false -->

# Questions?

Notes, lab and quiz: github.com/betsegawlemma/mobile-application-development-course
