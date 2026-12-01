# Week 9 quiz — self-check

Answer on paper, without running code and before you open the answers or
any tool. Then open each answer to check. Week 9 is examined in the final
exam. Item 14 is marked as an exam-style question: it has the form of the
writing part of the final exam (`syllabus/exams.md`).

**1.** Which HTTP method and success status would you expect for:
(a) reading a list, (b) creating an item, (c) deleting an item?

<details><summary>Answer</summary>
(a) `GET` → 200, (b) `POST` → 201, (c) `DELETE` → 204.
</details>

**2.** The server returns 422 with `{"error": "title is required"}`.
Should the app retry? What should it show?

<details><summary>Answer</summary>
No — retrying the same invalid request will fail again. Show the server's
message next to the field the user must correct.
</details>

**3.** Why does the repository convert `DioException` into
`AppException` instead of letting it reach the UI?

<details><summary>Answer</summary>
So that the UI does not depend on the HTTP client library, and so that
failures are reduced to a small set of cases with messages meant for
people. Replacing dio would then change only the data layer.
</details>

**4.** What does `sealed` add to `AppException`?

<details><summary>Answer</summary>
All subtypes are known to the compiler, so a `switch` over an
`AppException` must handle every case; adding a new case makes existing
switches fail to compile until they are updated.
</details>

**5.** Why does `fetchById` return `null` for a 404 while `fetchAll`
throws?

<details><summary>Answer</summary>
"No event with this id" is a normal answer to a lookup (a stale deep
link), so the caller decides what to show. A failing list request is a
genuine error.
</details>

**6.** Find the error. The server returns `{"error": "Event e9 not
found"}` with status 404. What does this method return, and what should
it return?

```dart
Future<Event?> fetchById(String id) => _guard(() async {
  final r = await _dio.get<Map<String, dynamic>>('/events/$id');
  return EventDto.fromJson(_body(r)).toDomain();
});
```

<details><summary>Answer</summary>
It returns nothing: it throws `NotFoundException`, because dio throws a
`DioException` for the 404 and `_guard` turns it into that exception. It
should return `null`, because "not found" is a normal answer for a
lookup by id (for example a stale link), and the return type `Event?`
promises it.
</details>

**7.** An app works in the emulator but shows "No connection to the
server" on a physical phone. Give two likely reasons.

<details><summary>Answer</summary>
The base URL still points at `10.0.2.2` (only meaningful in the Android
emulator) or `localhost`; or the phone is on a different network / the
computer's firewall blocks the port.
</details>

**8.** What is the purpose of a `FakeHttpAdapter` in the tests?

<details><summary>Answer</summary>
It replaces dio's transport so tests can return any status, body or
failure without a network or a running server, and can assert what was
sent.
</details>

**9.** What does `AsyncValue.guard` do?

<details><summary>Answer</summary>
Runs a future and produces `AsyncData` on success or `AsyncError` on
failure, so a notifier does not need its own `try`/`catch`.
</details>

**10.** The API changes `start` from an ISO-8601 string to a Unix
timestamp. Which files must change?

<details><summary>Answer</summary>
Only the DTO and its `toDomain`/`fromDomain` mapping (and their tests).
The domain model, providers and widgets are unaffected.
</details>

**11.** Trace the lecture example (`lecture_networking.dart`). What does
`BookingFailure.fromDio` return for each response, and what text does
`describeFailure` give for it?

(a) status 503 with `{"detail": "Down for repairs"}`
(b) status 409 with `{"error": "Booked until 15:00"}`

<details><summary>Answer</summary>
(a) `BookingServerError(503, 'Down for repairs')`; the text is
*Something went wrong: Down for repairs*.
(b) `RoomTaken` with the **default** message *The room is already booked
at that time*, because this API's explanation is in `detail`, and the
body has `error` instead; the text is *Choose another time. The room is
already booked at that time*.
</details>

**12.** The app's `receiveTimeout` is 10 seconds. The repository asks for
`/slow?seconds=15`. What does the user see, and after how long? What
changes if the request is `/slow?seconds=3` instead?

<details><summary>Answer</summary>
After about 10 seconds the error view says *The server took too long to
respond*: dio stops waiting and throws a `DioException` of type
`receiveTimeout`, which `fromDio` turns into `NetworkException`. With
`/slow?seconds=3` there is no timeout: after about 3 seconds the server
answers 200, but the body has no `items`, so the mapping fails and the
user sees *Unexpected response shape …* (`ParseException`).
</details>

**13.** Evaluate this test. A classmate wrote it before implementing
`fromDio`, and it passed at once. Is it a good test? What would you
change?

```dart
test('a 422 is an error', () async {
  install((_) async => FakeResponse.json(422, {'error': 'title is required'}));
  await expectLater(repo.fetchAll, throwsA(isA<AppException>()));
});
```

<details><summary>Answer</summary>
It is weak. Every case of the sealed type is an `AppException`, so the
test also passes when `fromDio` returns `NetworkException` for
everything — which is why it passed before the code was written. Check
the exact case and the message:
`throwsA(isA<ValidationException>().having((e) => e.message, 'message',
'title is required'))`. A test written first must fail first.
</details>

**14.** *(Exam-style question.)* Add a method `findRoom` to `RoomsClient`
in the lecture example. It sends `GET /rooms/{id}` and returns the room,
mapped with `RoomDto` and `toDomain()`. For a 404 it returns `null`.
Every other failure must reach the caller as a `BookingFailure`. Write
the method, with its signature. Then say in one sentence why it does not
simply return `null` for every failure.

<details><summary>Answer</summary>

```dart
Future<Room?> findRoom(String id) async {
  try {
    final response = await _dio.get<Map<String, dynamic>>('/rooms/$id');
    final data = response.data;
    if (data == null) throw const FormatException('Empty response body');
    return RoomDto.fromJson(data).toDomain();
  } on DioException catch (e) {
    if (e.response?.statusCode == 404) return null;
    throw BookingFailure.fromDio(e);
  } on FormatException catch (e) {
    throw BadRoomData(e.message);
  }
}
```

Also correct: calling `_run` inside a `try` and catching the case that a
404 becomes. A server error, a timeout or a lost connection is not "no
such room": returning `null` for them would tell the user the room does
not exist when the real problem is the network or the server. Marking:
the 404 check and `null`; the other failures converted (not thrown as
`DioException`); `await` inside the `try`; the mapping with `toDomain`.
</details>

**15.** Put these lines in order to make a button handler in a booking
screen. One line is not needed. Then say why each `mounted` check is
where it is.

```dart
    if (!mounted) return;
} catch (e) {
  try {
Future<void> _book() async {
    Navigator.of(context).pop();
    await client.book(roomId, start);
  } on BookingFailure catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(describeFailure(e))));
  }
}
```

<details><summary>Answer</summary>

```dart
Future<void> _book() async {
  try {
    await client.book(roomId, start);
    if (!mounted) return;
    Navigator.of(context).pop();
  } on BookingFailure catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(describeFailure(e))));
  }
}
```

`} catch (e) {` is not needed: catching everything would hide
programming errors. Each `mounted` check comes after an `await` and
before the next use of `context`: the user may have left the screen while
the request was running, and then its `context` must not be used.
</details>

**16.** Which web-service style fits a chat screen that must show new
messages as soon as they are sent, and why? Which style fits a profile
screen that needs a name from one resource and a photo from another, in
one request?

<details><summary>Answer</summary>
Chat: WebSockets. The connection stays open, so the server can send each
new message at once; with REST the app would have to ask again and again.
Profile: GraphQL, because one query can name exactly the fields from
both resources; REST would need two requests or send unused fields.
</details>

## Questions from earlier weeks

**17.** (From weeks 2 and 4) After
`await ref.read(eventsProvider.notifier).create(draft);` the code calls
`context.pop()`. What must be checked first, and why?

<details><summary>Answer</summary>
`if (!mounted) return;` (or `context.mounted`). The widget may have been
removed while the request was running, and then its `context` must not
be used. The analyzer warns about it with
`use_build_context_synchronously`.
</details>

**18.** (From weeks 5 and 6) In week 9 `eventsRepositoryProvider` starts
returning `RestEventsRepository`. Why do the notifier and screen tests
not need a server, and why do they not change?

<details><summary>Answer</summary>
The tests override `eventsRepositoryProvider` with a fake or a mock
(`ProviderScope(overrides: ...)` or `ProviderContainer.test`), so they
never build the REST repository. The notifier and screens depend only on
the `EventsRepository` interface, which did not change.
</details>
