# Week 9 — Networking: REST web services

**Outline chapters:** none directly — an added industry topic that the
outline's "app distribution" and Firebase chapters assume. Every project
needs two remote data sources: a REST web service (this week) and
Firebase (next week).
**Slides:** https://betsegawlemma.github.io/mobile-application-development-course/week09/
**Lab:** [lab/README.md](lab/README.md) · **Quiz:** [quiz.md](quiz.md)
**Backend:** [`backend/`](../../backend/README.md)

## Learning outcomes

By the end of this week you can:

1. **Describe** HTTP as a mobile client uses it: methods, status codes,
   headers, JSON bodies and timeouts; **explain** what an authentication
   token in the `authorization` header does (week 10 uses one).
2. **Read** an OpenAPI description and **exercise** an API with an HTTP
   client tool before writing any Dart.
3. **Call** a REST API from Flutter with `dio`, **map** wire DTOs to
   domain models, and **translate** failures into a sealed error type
   the UI can present.
4. **Implement** create, read, update and delete behind the repository
   interface so that screens do not change.
5. **Test** the network layer without a network, writing one test before
   the code; **diagnose** a failing request with a fixed procedure; and
   **handle** loading, error, empty and retry states in the UI.

## Before the lecture

- Read *Fetch data from the internet*:
  https://docs.flutter.dev/cookbook/networking/fetch-data
- Read the `backend/README.md` and start the server once; open
  http://localhost:8080/events in a browser.
- Skim the `dio` README: https://pub.dev/packages/dio

---

## 1. HTTP for mobile developers

### Why this matters
Almost every app is a client of some web service. The service is where
data is shared between users, kept safe from a lost phone, and processed
by things a phone cannot do. Understanding the protocol prevents a whole
class of bugs: wrong methods, ignored status codes, unbounded waits.

### The request–response model

```mermaid
sequenceDiagram
  participant App
  participant API as campus_backend
  App->>API: GET /events?page=1&limit=20<br/>accept: application/json
  API-->>App: 200 OK<br/>content-type: application/json<br/>{"items": [...], "total": 6}
  App->>API: POST /events<br/>content-type: application/json<br/>{"title": "...", ...}
  API-->>App: 201 Created<br/>{"id": "e7", ...}
  App->>API: GET /events/nope
  API-->>App: 404 Not Found<br/>{"error": "Event nope not found"}
```

| Method | Meaning | Body | Typical success |
|---|---|---|---|
| `GET` | read; no side effects; cacheable | none | 200 |
| `POST` | create, or an action | JSON | 201 (created) |
| `PUT` | replace a resource | JSON | 200 |
| `PATCH` | change part of a resource | JSON | 200 |
| `DELETE` | remove | none | 204 (no content) |

Status codes: **2xx** success; **3xx** redirect (handled by the client);
**4xx** the client's fault — 400 bad request, 401 not signed in, 403 not
allowed, 404 not found, 422 validation failed, 429 too many requests;
**5xx** the server's fault. A client must treat 4xx and 5xx differently:
retrying a 422 will never help; retrying a 503 after a pause often will.

Headers carry metadata: `content-type` (what the body is), `accept`
(what we can read), `authorization: Bearer <token>` (who we are — week
10 adds this with Firebase tokens). Bodies are JSON in almost every
modern API.

**Timeouts** are not optional on a phone. A request that never returns
leaves a spinner on screen forever; set connect and receive timeouts and
treat them as errors the user can retry.

### The course backend
`backend/` is a small Dart server built with `package:shelf`. It stores
events in memory, validates input, returns JSON for everything including
errors, and has two deliberately awkward endpoints so that error
handling can be tested whenever you want: `/fail` always answers 500,
and `/slow` answers after a delay — three seconds by default, or as many
seconds as you ask for with `/slow?seconds=15` (at most 60). Its contract is `backend/openapi.yaml`; open it
before writing client code, and try each endpoint with
`backend/requests.http` or `curl`:

```bash
curl -s localhost:8080/events?limit=2 | jq
curl -s -X POST localhost:8080/events -H 'content-type: application/json' \
  -d '{"title":"Demo","start":"2026-11-05T15:00:00.000","venue":"technology"}'
```

The app gives up on a request after the timeouts in
`lib/core/network/api_config.dart`: 5 seconds to connect and 10 seconds
to receive the answer. `/slow?seconds=15` is therefore slower than the
app will wait; the lab uses it to see a timeout.

Reaching the server from a device: the Android emulator sees the host
machine as `10.0.2.2`; the iOS simulator as `localhost`; a physical
phone needs the computer's LAN address. The app reads the base URL from
`--dart-define=API_URL=...` with the emulator address as the default.

---

## 2. The client: dio

`package:http` is Flutter's minimal client; `dio` adds what production
apps need: a base URL, timeouts, interceptors, typed responses, request
cancellation, file uploads.

```dart
// weeks/week09-networking/lab/solution/lib/core/network/dio_provider.dart
@riverpod
Dio dio(Ref ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: ApiConfig.connectTimeout,
      receiveTimeout: ApiConfig.receiveTimeout,
      headers: {'accept': 'application/json'},
    ),
  );
  if (kDebugMode) {
    dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: true, logPrint: (o) => debugPrint('$o')));
  }
  return dio;
}
```

One `Dio` instance for the app, provided by Riverpod so tests can
replace it. **Interceptors** run on every request and response: the log
interceptor here; an auth interceptor that attaches a token and refreshes
it on 401 in real apps; a retry interceptor for idempotent requests.

`dio.get<Map<String, dynamic>>(path, queryParameters: {...})` returns a
`Response<T>` whose `data` is already decoded from JSON. Non-2xx status
codes throw `DioException` with `type: badResponse`; timeouts and
connection failures throw with their own types.

---

## 3. DTOs and the domain

### Why separate them
The API's shape belongs to the API: `start` is a string, `venue` is a
name, the list comes wrapped in `{"items": ..., "total": ...}`. The
app's `Event` has a `DateTime` and a `Venue` enum. If the API changes a
field name, only the DTO and its mapping change.

```dart
// weeks/week09-networking/lab/solution/lib/features/events/data/dto/event_dto.dart
@JsonSerializable()
class EventDto {
  const EventDto({required this.id, required this.title, required this.start, required this.venue, this.description = '', this.isFree = true});
  factory EventDto.fromJson(Map<String, dynamic> json) => _$EventDtoFromJson(json);

  final String id;
  final String title;
  final String start;   // ISO-8601, as the API sends it
  final String venue;   // enum name on the wire
  // ...

  Event toDomain() {
    final venueValue = Venue.values.where((v) => v.name == venue).firstOrNull;
    if (venueValue == null) throw FormatException('Unknown venue "$venue"');
    return Event(id: id, title: title, start: DateTime.parse(start), venue: venueValue, description: description, isFree: isFree);
  }

  static EventDto fromDomain(Event e) => EventDto(/* ... */ start: e.start.toIso8601String(), venue: e.venue.name, /* ... */);
}
```

`toDomain` is where input is checked. A server can send anything; a
value the app cannot represent must become an error the app understands,
not a crash deep inside a widget.

---

## 4. Errors the UI can use

### A sealed hierarchy
`DioException` is the client library's type. The UI should never import
it. The data layer converts every failure into one of a few cases the
app defines. Campus Companion's cases are in
`lib/core/network/app_exception.dart`: `NetworkException` (no
connection, or no answer in time), `ServerException` (5xx, with the
status code), `NotFoundException` (404), `ValidationException` (400 or
422) and `ParseException` (a response of the wrong shape). Each carries
a `message` written for a person.

The lecture example is a client for a study-room booking API. Its
failure type has different cases, because its API has different status
codes. The mapping from `DioException` is one `switch`:

```dart
// weeks/week09-networking/lab/starter/lib/exercises/lecture_networking.dart
sealed class BookingFailure implements Exception {
  const BookingFailure(this.message);

  /// A short sentence for a person, not for a log file.
  final String message;

  /// Turns dio's exception into one of the cases below.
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

  static BookingFailure _fromResponse(Response<Object?>? response) {
    final status = response?.statusCode ?? 0;
    final body = response?.data;
    // This API puts its explanation in "detail" (the events API uses
    // "error"). Read the contract before you write the mapping.
    final detail = body is Map ? body['detail'] as String? : null;
    return switch (status) {
      409 => RoomTaken(detail ?? 'The room is already booked at that time'),
      401 || 403 => NotSignedIn(detail ?? 'Sign in to book a room'),
      _ => BookingServerError(
        status,
        detail ?? 'Booking service error $status',
      ),
    };
  }
}
```

Two things to notice. Timeouts and a lost connection are one case for
the user (try again later), while each status code the screens treat
differently gets its own case. And the server's own explanation is used
when the body has one, so the user reads "Booked until 15:00" instead of
"Error 409".

Because the class is `sealed`, a `switch` in the UI must handle every
case, and the compiler tells you when a new one is added:

```dart
// weeks/week09-networking/lab/starter/lib/exercises/lecture_networking.dart
String describeFailure(BookingFailure failure) => switch (failure) {
  RoomTaken() => 'Choose another time. ${failure.message}',
  BookingOffline() => 'Not booked. Check the connection and try again.',
  NotSignedIn() => failure.message,
  BookingServerError() ||
  BadRoomData() => 'Something went wrong: ${failure.message}',
};
```

A screen calls it inside `on BookingFailure catch (e)` and shows the text
in a snackbar.

### The repository does the translating
```dart
// weeks/week09-networking/lab/starter/lib/features/events/data/rest_events_repository.dart
Future<T> _guard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on DioException catch (e) {
    throw AppException.fromDio(e);
  } on FormatException catch (e) {
    throw ParseException(e.message);
  } on TypeError catch (e) {
    throw ParseException('Unexpected response shape: $e');
  }
}
```

This method is in the starter. Every public method of the repository
runs inside `_guard`, so callers see only `Event`s and `AppException`s.
The lecture example's `RoomsClient` has the same kind of method, called
`_run`. `fetchById` is the one exception to the rule "a failure is an
exception": "no such event" is a normal answer for a lookup, so it
returns `null`.

> **Optional / Advanced.** A `Result<T>` sealed type (`Success(value)` /
> `Failure(error)`) instead of exceptions makes failure part of the
> return type and forces callers to handle it. `freezed` generates such
> unions well. Both styles are common; the course uses exceptions plus
> `AsyncValue`, which already models failure.

---

## 5. Create, read, update, delete

A `POST` sends a JSON body and returns the server's copy of what it
created. In the lecture example, booking a room:

```dart
// weeks/week09-networking/lab/starter/lib/exercises/lecture_networking.dart
/// POST /bookings with `{"room_id": ..., "start": ...}` → 201 with
/// `{"booking_id": ..., "start": ...}`. The server chooses the id.
Future<Booking> book(String roomId, DateTime start) => _run(() async {
  final response = await _dio.post<Map<String, dynamic>>(
    '/bookings',
    data: {'room_id': roomId, 'start': start.toIso8601String()},
  );
  final data = response.data;
  if (data == null) throw const FormatException('Empty response body');
  return Booking(
    id: data['booking_id'] as String,
    roomId: roomId,
    start: DateTime.parse(data['start'] as String),
  );
});
```

The client does not invent an id: the server chooses it and sends it
back, and the app uses the server's copy from then on. `PUT` and
`DELETE` follow the same pattern with their own paths; the contract in
`openapi.yaml` says which body each one takes and which status it
returns.

For the events API, `fetchAll` must follow pages: the backend caps
`limit` at 100 and reports `total`, so one request is not always enough. Infinite-scroll
pagination in the UI is the extra task.

The notifier grows to match: `create` sends the draft and appends the
server's copy; `delete` removes locally after the server confirms;
`refresh` re-fetches without dropping the current list:

```dart
// weeks/week09-networking/lab/solution/lib/features/events/data/events_providers.dart
Future<void> refresh() async {
  state = await AsyncValue.guard(_repo.fetchAll);
}
```

`AsyncValue.guard` runs the future and produces `AsyncData` or
`AsyncError` without a `try`/`catch`. The screen wraps its lists in
`RefreshIndicator(onRefresh: () => ref.read(eventsProvider.notifier).refresh())`.

The screens changed very little: `EventsScreen` gained a floating action
button and pull-to-refresh, the detail gained a delete action. The
repository interface absorbed the rest — the promise made in week 5.

### FutureBuilder or a provider?

Week 8 loaded the About page with a `FutureBuilder`; the events list uses
a provider and `AsyncValue`. Both show the same three states (loading,
error, data). The difference is where the future lives:

| | `FutureBuilder` | Riverpod `AsyncValue` |
|---|---|---|
| Where the future lives | in one widget's `State` | in a provider, shared and kept |
| Other widgets can read it | no | yes |
| Load again | create a new future yourself | `ref.invalidate`, or a method such as `refresh` |
| Testing | widget test only | unit test of the provider, without widgets |
| Use for | a one-off load that only one screen needs | data the app needs in several places |

The About page is a good fit for `FutureBuilder`; events and notes are
not: several screens read them, and they must be reloaded after a change.

---

## 6. Testing without a network

Network tests must not need the server running, must be fast, and must
be able to produce every failure on demand. Replace dio's transport:

```dart
// weeks/week09-networking/lab/solution/test/fake_http_adapter.dart
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);
  final Future<FakeResponse> Function(RequestOptions request) handler;
  final List<RequestOptions> requests = [];   // for assertions
  // fetch() records the request and returns the handler's response
}
```

```dart
// weeks/week09-networking/lab/solution/test/features/events/rest_events_repository_test.dart
test('a 500 becomes ServerException with the server message', () async {
  install((_) async => FakeResponse.json(500, {'error': 'Simulated server failure', 'status': 500}));
  await expectLater(repo.fetchAll, throwsA(isA<ServerException>().having((e) => e.message, 'message', 'Simulated server failure')));
});

test('POSTs the DTO without an id and returns the server copy', () async {
  final adapter = install((req) async => FakeResponse.json(201, {...req.data as Map, 'id': 'e9'}));
  final created = await repo.create(draft);
  expect(created.id, 'e9');
  expect((adapter.requests.single.data as Map).containsKey('id'), isFalse);
});
```

Three levels, as in week 6: the repository against the fake adapter
(wire format, error mapping); the notifier and screens against
`FakeEventsRepository` (flows); and, when the server is running, a
manual check with `requests.http`. The `backend/` has its own tests that
call the handler directly.

As in week 6, a test you write **before** the code shows you what "done"
means and proves that the test can fail. In the lab you write one error
case this way, and see it fail on the starter's `fromDio`, before you
change the mapping.

The fake adapter cannot produce a real timeout: dio measures timeouts in
its real network adapter, which the fake replaces. A test therefore
throws the same `DioException` that the real adapter would
(`DioException.receiveTimeout`), and the real timeout is checked against
the server with `/slow?seconds=15`.

---

## 7. When a request fails

A failing request has two possible causes: the request was wrong (wrong
address, path, method or body), or the request was right and the app
handled the answer wrongly (the mapping to DTOs, domain models or
`AppException`). Find out which one before you change any code. Follow
these steps in order and write down what each one shows.

1. **Read the status code and the body.** In the terminal where
   `flutter run` runs (or the editor's debug console), the
   `LogInterceptor` prints every request and its answer: `*** Request ***`
   with `uri` and `method`, then `*** Response ***` with `statusCode` and
   `Response Text`, or `*** DioException ***` with the error and, when the
   server answered, its status and body. On a phone, `flutter logs` in a
   second terminal shows the same lines.
2. **Check the address.** Is `uri` the address you expected (host, port,
   path, query)? `10.0.2.2` works only in the Android emulator.
3. **Send the same request outside the app.** Use `curl` or
   `backend/requests.http` with the same method, path and body:

   ```bash
   curl -i 'localhost:8080/events?page=1&limit=100'
   ```

   `-i` prints the status line and headers before the body. Also look at
   the server's terminal: `logRequests` prints one line per request with
   its status.
4. **Decide where the error is.** If `curl` gives the same status and
   body, and the status is what the contract (`openapi.yaml`) promises,
   the request is right and the error is in the app's mapping: read the
   DTO and `fromDio`. If the status is wrong (404 for a path that should
   exist, 400 or 422 for a body you think is valid), the error is in the
   request: compare the path and body with the contract.
5. **Look at the timing for timeouts.** In Flutter DevTools, open the
   *Network* tab (from the link that `flutter run` prints): each request
   shows its method, status and duration. A request that ends after
   exactly the `receiveTimeout` was stopped by the app, not by the
   server.

Write the fix only after step 4. Then repeat the request and check that
the log shows what you expected.

---

## 8. Other web-service styles: an overview

REST with JSON is the most common style, and the one you build in this
course. You should be able to recognise three others and say when each
fits:

- **GraphQL** — the client sends one query that names exactly the fields
  it needs, and the server returns only those, in one response. It fits
  screens that combine data from several resources, where REST would
  need several requests or would send many fields the screen does not
  use. Flutter package: `graphql_flutter`.
- **WebSockets** — the client opens one connection that stays open, and
  both sides can send messages at any time. It fits chat, live scores
  and other screens where the server must push new data at once,
  instead of the app asking again and again. Flutter package:
  `web_socket_channel`.
- **gRPC** — the client calls functions on the server with messages in a
  compact binary format (Protocol Buffers) defined in a shared file. It
  fits services that exchange many messages with each other, where speed
  and a strict contract matter more than being readable. Flutter
  package: `grpc`.

The structure from this week stays the same with every style: a DTO for
the wire shape, a repository interface the UI depends on, and failures
translated into the app's own sealed type.

---

## Common mistakes

1. **Importing `dio` in a widget** — the UI now depends on the transport.
   Keep dio inside the data layer.
2. **No timeouts** — a spinner that never ends.
3. **Treating every failure the same** — a 422 and a lost connection need
   different messages and different actions.
4. **Checking `response.statusCode` for errors** — by default dio throws
   a `DioException` for any status outside 200–299, so an
   `if (response.statusCode != 200)` after the `await` never sees a 500.
5. **Throwing on 404 in a lookup** — "not found" is an expected answer
   for a lookup by id; return `null`.
6. **Sending the id on create** — the server chooses the id. The course
   backend ignores an id in the body, but other servers reject it, and an
   id the client made up means nothing to the server.
7. **Using `context` after `await` without checking `mounted`** — the
   screen may have closed while the request was running (weeks 2 and 4).
   The analyzer warns: `use_build_context_synchronously`.
8. **`DateTime.toString()` on the wire** — use `toIso8601String()`, and
   parse with `DateTime.parse`.
9. **Trusting the response shape** — a wrong type produces a `TypeError`
   deep in the app; catch it at the boundary.
10. **Hard-coding `localhost`** — the emulator cannot reach it. Use
    `10.0.2.2` on Android or a `--dart-define`.
11. **Cleartext HTTP in release** — Android blocks plain `http://` by
    default in release builds; the local server is fine in debug, a
    deployed API must use HTTPS.

## Industry note

Almost every job posting asks for "REST API integration". What
distinguishes a good candidate is not calling an endpoint but the
boundaries: DTOs separate from models, errors translated into a small
set of cases, a repository interface so the UI never changes when the
transport does, and tests that run without a server. Reviewers also
check timeouts, retry policy and what happens when the phone is
offline. The lab is a small version of that structure; your project
should follow it for whichever API you use.

## Before the next lecture

- Create a Google account if you do not have one (at no cost); week 10
  uses Firebase.
- Read *Get to know Firebase for Flutter*:
  https://firebase.google.com/docs/flutter/setup
- Do the "Before the next lab" checklist at the end of the week 9 lab:
  Node.js, a JDK and the Firebase tools, installed once while you have
  internet.

## Further reading

- HTTP status codes: https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status
- `dio` documentation: https://pub.dev/packages/dio
- Flutter networking cookbook: https://docs.flutter.dev/cookbook/networking
- OpenAPI specification: https://swagger.io/specification/v3/
- `shelf` (the backend framework): https://pub.dev/packages/shelf
- Android network security configuration (HTTPS in release):
  https://developer.android.com/privacy-and-security/security-config

## Key terms

All key terms of the course, in one list: [`guides/glossary.md`](../../guides/glossary.md).

- **HTTP method** — the verb of a request: `GET` reads, `POST` creates,
  `PUT` replaces, `PATCH` changes part, `DELETE` removes.
- **status code** — the three-digit number in a response that says how
  the request went: 2xx success, 4xx the client's fault, 5xx the
  server's fault.
- **header** — a name and a value sent with a request or a response,
  such as `content-type: application/json`.
- **endpoint** — one path and method of an API, such as
  `GET /events/{id}`.
- **OpenAPI** — a file format that describes an API's endpoints,
  parameters, bodies and status codes; the contract between client and
  server.
- **timeout** — the longest time the client waits before it gives up on
  a request: to connect, or to receive the answer.
- **interceptor** — code that dio runs on every request, response and
  error, for example to log them or to add a token.
- **DTO (data transfer object)** — a class with the exact shape of the
  JSON on the wire, kept apart from the app's domain model.
- **sealed class** — a class whose subclasses are all in the same file,
  so a `switch` over it can be checked for every case.
- **guard** — a helper that runs a request and converts every low-level
  failure into the app's own error type.
- **fake adapter** — a replacement for dio's network layer in tests; it
  returns any status or body without a server.
- **pagination** — getting a long list in pages, with `page` and
  `limit`, until `total` items have arrived.
- **GraphQL** — an API style in which the client asks for exactly the
  fields it needs in one query.
- **WebSocket** — a connection that stays open so that client and server
  can send messages to each other at any time.
