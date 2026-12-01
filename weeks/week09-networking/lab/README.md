# Lab 9 — Talking to a REST API

**Starter:** `lab/starter/` · **Solution:** `lab/solution/` appears in the repository after the lab week ·
**Backend:** [`backend/`](../../../backend/README.md)

## Goal

The events feed stops using sample data and starts talking to the course
backend: listing, creating, editing and deleting events over HTTP, with errors
that say something useful. You write the test for one error case before
the code, make a request time out on purpose, follow a fixed procedure
when a request fails, check an assistant's answer about dio, and design
the client side of a new endpoint.

## How this lab works

- **AI-use level.** Under each task heading you find its level (see
  `syllabus/policies.md`): **0** No AI, **1** Explain only, **2** Review,
  **3** Draft and verify. Most tasks are level 2: you write the code
  first, then you may ask an assistant to review it. Task 5a is level 3.
  Task 6 is level 0: the assistant's answer is already saved, and the
  checking is your work.
- **Two checkpoints.** A TA signs **Checkpoint A** (after Task 3) and
  **Checkpoint B** (after Task 7). At each checkpoint the TA points at one
  line of your code and asks what happens if you remove it or change it.
  Predict first, then try it.
- **Minimum for the checkpoint.** If you are short of time, finish the
  steps marked *Minimum* first.
- **Worked example.** The lecture example is a client for a study-room
  booking API: `lib/exercises/lecture_networking.dart` (a DTO, a sealed
  failure type with `fromDio`, a client whose methods run inside a guard,
  and `describeFailure` for the UI). Its tests are in
  `test/exercises/lecture_networking_test.dart`. Each task is similar to
  one part of the example, but not the same: the events API has other
  paths, fields, status codes and cases. Read the example, close it, then
  write your code.
- **Interface and tests, not code.** The `TODO(lab)` comments say *what*
  must be true, not *how*. The tests are the specification.
- **Exit task.** The lab ends with a short task on paper, with your laptop
  closed.
- **Stuck?** Read "If you are stuck" near the end of this file before you
  open anything else.

## Setup

Two terminals. Every `cd` starts from the root of the course repository.

**Terminal 1 — the server:**

```bash
cd backend
dart pub get                    # or: dart pub get --offline
dart run bin/server.dart        # http://localhost:8080
```

**Terminal 2 — the app:**

```bash
dart tool/start_lab.dart 09 ../mad-labs-UGR-XXXX-YY   # once: copies the starter into your lab repository
cd ../mad-labs-UGR-XXXX-YY/week09
flutter pub get                 # or: flutter pub get --offline
flutter analyze --fatal-infos   # clean before you start
flutter test                    # some tests fail until the lab is done
flutter run                     # Android emulator: the default API_URL
                                # (10.0.2.2:8080) already points at the host
```

**No network?** If `flutter pub get` fails, copy the `pub-cache` folder
from the TA's USB drive and set `PUB_CACHE` to it, as in lab 1, then run
`flutter pub get --offline`. The backend runs on your own computer, so
the lab needs no internet after that.

On a physical phone, find your computer's address (`ip addr` or
`ipconfig`), make sure the phone is on the same Wi-Fi, and run
`flutter run --dart-define=API_URL=http://192.168.1.20:8080`. On the iOS
simulator use `--dart-define=API_URL=http://localhost:8080`.

The generated `*.g.dart` and `*.freezed.dart` files are already in the
starter. Run `dart run build_runner build -d` only if you change a file
that has a `part '*.g.dart'` or `part '*.freezed.dart'` line.

Already in the starter: the `Dio` provider with its timeouts and a
`LogInterceptor`, the event DTO, the sealed `AppException` cases, `_guard`
in the REST repository, the notifier with `create`, `delete` and
`refresh` (and the signature of `edit`), the new-event form, the
edit-title dialog, and the tests for every task except the one you
write.

Copy the prediction tables of this lab into one file, `predictions.md`.

## Tasks

### Task 1 — Explore the API

**AI-use level:** 1 — Explain only. You may ask what a status code or a
line of `openapi.yaml` means; you send the requests and write the notes.

Before writing Dart, send the requests yourself.

1. **(Minimum)** Open `backend/openapi.yaml` and list every endpoint, its
   parameters and its possible status codes in `api-notes.md`.
2. **(Minimum)** Fill in the prediction column, then open
   `backend/requests.http` in VS Code with the *REST Client* extension
   (or import `openapi.yaml` into Bruno or Postman, or use `curl`) and
   send each request.

| Request | Predicted status and body | What you saw | Same? |
|---|---|---|---|
| `GET /events?limit=2` | | | |
| `GET /events/nope` | | | |
| `POST /events` with an empty title | | | |
| `DELETE /events/e6`, sent twice | | | |
| `GET /fail` | | | |
| `GET /slow?seconds=2` | | | |
| `GET /slow?seconds=abc` | | | |

You need these status codes and bodies in Task 2.

### Task 2 — Map failures to `AppException`

**AI-use level:** 2 — Review. Writing the test before the code is the
skill this task trains: write the test yourself.

`AppException.fromDio` in `lib/core/network/app_exception.dart` must
return the case that matches the failure. This table is the requirement:

| What happened | `DioExceptionType` | Becomes |
|---|---|---|
| No answer in time | `connectionTimeout`, `sendTimeout`, `receiveTimeout`, `transformTimeout` | `NetworkException('The server took too long to respond')` |
| The server cannot be reached | `connectionError` | `NetworkException('No connection to the server')` |
| The server answered 404 | `badResponse` | `NotFoundException` |
| The server answered 400 or 422 | `badResponse` | `ValidationException` |
| Any other status | `badResponse` | `ServerException` with the status code |
| Cancelled, a bad certificate, or unknown | `cancel`, `badCertificate`, `unknown` | `NetworkException` |

For a bad response, the message is the server's own `error` text when
the body has one (Task 1 shows its shape), and a short default otherwise.
The worked example is `BookingFailure.fromDio`, which maps other status
codes and reads a different field.

**2a — Red (Minimum).** In
`test/features/events/rest_events_repository_test.dart`, write the test
*a 422 becomes ValidationException with the server message* in the
`TODO(lab)` slot of the `fetchAll` group, **before** you change
`fromDio`. Make the fake server answer 422 with an `error` text, and
check both the type and the message.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| Run your test now. Does it fail? Which exception does it report, and why? | | | |

Keep the failing output on screen or take a screenshot: you show it at
Checkpoint A.

**2b — Green (Minimum).** Implement `fromDio` until your test passes. Then
run the whole file: the tests that still fail belong to Task 3.

### Task 3 — The REST repository

**AI-use level:** 2 — Review.

**3a (Minimum).** Implement the five methods of `RestEventsRepository` in
`lib/features/events/data/rest_events_repository.dart`. The test file is
the contract: read `test/features/events/rest_events_repository_test.dart`
first, then write the code. The requirements in words:

- `fetchAll` follows the pages until it has `total` events (the backend
  caps `limit` at 100);
- `fetchById` returns `null` for a missing event instead of throwing;
- `create` and `update` send the event without its `id` (the server
  chooses the id) and return the server's copy;
- `delete` sends `DELETE /events/{id}`;
- every failure reaches the caller as an `AppException`.

The worked example is `RoomsClient` (one GET and one POST).

```bash
flutter test test/features/events/rest_events_repository_test.dart
```

These tests use a fake HTTP adapter, so they pass whether or not the
server is running.

**3b — Find the error (Minimum).** A classmate's `_guard` has one word
missing:

```dart
Future<T> _guard<T>(Future<T> Function() action) async {
  try {
    return action();
  } on DioException catch (e) {
    throw AppException.fromDio(e);
  }
  // ...
}
```

Fill in the prediction column. Then remove `await` from your own
`_guard` in the same way, run `flutter analyze` and the test file, and
put `await` back.

| Question | Prediction | What you saw | Same? |
|---|---|---|---|
| Does `flutter analyze` report anything? If so, what? | | | |
| Which exception type does the test *a 500 becomes ServerException …* receive? | | | |
| Why does the `try` not catch it? | | | |

**Checkpoint A (TA, Minimum: Tasks 1, 2a, 2b, 3a, 3b):**

1. Show your failing output from Task 2a, then your passing test.
2. Explain what `_guard` does, and use your Task 3b table to explain why
   it needs `await`.
3. Explain why `fetchById` treats 404 differently from the other
   methods, and why the DTO exists instead of parsing straight into
   `Event`.

### Task 4 — Switch the app to the server

**AI-use level:** 2 — Review.

**4a (Minimum).** In `lib/features/events/data/events_repository.dart`,
make `eventsRepositoryProvider` return the REST repository, built with
the app's `Dio` from `dioProvider` (see the `TODO(lab)` comment). Run the
app and check:

1. the feed shows the six seeded events;
2. create an event with `curl` or `requests.http`, then pull to refresh
   in the app — it appears.

**4b — Failures on purpose (Minimum).** Open
`lib/core/network/api_config.dart` and find the two timeouts. Fill in the
prediction column for every row before you run any of them. For the
`/slow` and `/fail` rows, change the path in `fetchAll` for a moment (for
example `'/slow?seconds=15'` instead of `'/events'`), pull to refresh, and
undo the change afterwards.

| Step | Prediction: what the error view says, and after how long | What you saw | Same? |
|---|---|---|---|
| Stop the server, then pull to refresh | | | |
| Start the server again and tap *Retry* | | | |
| `fetchAll` requests `/fail` | | | |
| `fetchAll` requests `/slow?seconds=3` | | | |
| `fetchAll` requests `/slow?seconds=15` | | | |

**4c — Follow the procedure (Minimum).** Choose one row of the table
where your prediction was wrong, or the `/slow?seconds=3` row. Follow
"When a request fails" in the week 9 notes (§7) step by step, and write
in `predictions.md`: the `LogInterceptor` lines for the request (method,
URL, status), the same request sent with `curl`, and one sentence that
says whether the error is in the request or in the mapping of the
response.

### Task 5 — Create and edit an event from the app

**AI-use level:** 3 — Draft and verify for 5a; 2 — Review for 5b.

#### 5a — Create

**AI-use level:** 3 — Draft and verify. An assistant may write a first
version of `_save`; you check each line against the requirement below and
the app, and record what you checked in your AI note.

In `lib/features/events/presentation/new_event_screen.dart`, complete
`_save` (Minimum):

- send the draft through the events notifier (`create`);
- when the server accepts it, close the screen;
- when an `AppException` arrives, show a snackbar whose text depends on
  the case: a `switch` over the sealed type, with its own text for a
  validation failure and for a network failure.

**Remember `mounted` (weeks 2 and 4).** After every `await`, the screen
may have been closed while the request was running. Before you use
`context` (to close the screen or show a snackbar), check
`if (!mounted) return;`. The analyzer warns about this
(`use_build_context_synchronously`); read the warning if you see it.

The worked example is `describeFailure`. Fill in the prediction column,
then test it in the app. Create a valid event (it appears in the feed and
in `curl`). Then try a title of three spaces. Then comment out the
`validator:` of the title field (two lines) for a moment, try the same
title again, and put it back. Finally stop the server and try a valid
event.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| The title is three spaces. Does the request reach the server? What does the user see? | | | |
| The same title with the title `validator:` commented out. What does the user see? | | | |
| The server is stopped. What does the user see, and is the screen still open? | | | |

#### 5b — Edit the title (Minimum)

**AI-use level:** 2 — Review. Write the code yourself; then you may ask
an assistant to review it.

Your repository has had an `update` method since Task 3a, but no screen
calls it yet. The requirement: on the event detail screen, the *Edit
title* button asks for a new title; a new, non-empty title is sent to the
server through the repository's `update`; the feed and the detail screen
then show the server's copy; if the server cannot be reached, the user
sees the message of the `AppException` and the old title stays.

1. Run `flutter test test/features/events/event_edit_test.dart` and read
   the failures. The test is the specification: it uses a fake
   repository, so it needs no server.
2. Complete `edit` in `lib/features/events/data/events_providers.dart`.
   Compare it with `create` and `delete` in the same class. Think about
   which other provider shows the same event, and what it still holds
   after the edit.
3. Complete `_editTitle` in
   `lib/features/events/presentation/event_detail_screen.dart`. The
   dialog (`_TitleDialog`) is already written. Compare with `_delete` in
   the same class, and remember `mounted`.
4. Run the test file until it passes, then edit an event in the app and
   check the change with `curl http://localhost:8080/events/<id>`.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| You leave out the line that refreshes the detail screen's provider. Which part of the test fails? | | | |
| The server is stopped and you save a new title. What does the user see? | | | |

```bash
flutter test
```

### Task 6 — Check an assistant's answer

**AI-use level:** 0 — No AI. The assistant's answer is already saved; you
do the checking yourself.

Open `lab/ai_answers/server_status.md`. A student asked an assistant for
a function `serverStatus` that says whether the backend is ready and
gives up after 2 seconds. It is not part of Campus Companion.

1. **Predict (Minimum).** Without running anything, write in
   `predictions.md` what `serverStatus` returns, and after how long, for
   the paths `/health`, `/fail` and `/slow?seconds=5`, and with the
   server stopped. Then write which of the five numbered sentences under
   "How it handles errors" you think are true.
2. **Run (Minimum).** Create `tool/server_status_check.dart` with the code
   below, paste the assistant's function where the comment says, and run
   `dart run tool/server_status_check.dart` with the server running.
   Then stop the server and run it again.

   ```dart
   import 'dart:io';

   import 'package:dio/dio.dart';

   // Paste the assistant's serverStatus function below this line.

   Future<void> main() async {
     final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
     stdout.writeln('receiveTimeout: ${dio.options.receiveTimeout}');
     for (final path in ['/health', '/fail', '/slow?seconds=5']) {
       final watch = Stopwatch()..start();
       final result = await serverStatus(dio, path: path);
       stdout.writeln('$path -> $result after ${watch.elapsedMilliseconds} ms');
     }
   }
   ```

3. **Mark (Minimum).** For each numbered sentence, write whether it is
   true or false and how you found out: by the output of the script, by
   the analyzer, by reading the code, or by reading the documentation of
   `sendTimeout` and `receiveTimeout` (hover over them in your editor,
   which works offline). There is more than one false sentence. Also
   judge the last line of the answer.
4. **Fix.** Change your copy of `serverStatus` so that it gives up after
   2 seconds and returns `'error 500'` for `/fail`. Run the script again.

If you have an assistant, you may also send it the same prompt and
compare its answer with the saved one. Record what you found in your AI
note.

### Task 7 — Your own design: a register endpoint

**AI-use level:** 2 — Review. Make the decisions yourself first; then
you may ask an assistant to criticise them.

The event detail screen has a *Register* button that does nothing on
the server. The backend team will add this endpoint:

```
POST /events/{id}/registrations
201  {"eventId": "e3", "registeredAt": "2026-11-02T09:15:00.000"}
404  {"error": "Event e3 not found"}
409  {"error": "The event is full"}
```

The requirement: a user can register for an event from the detail
screen, and the screen tells the user clearly what happened in each case.
Write in `DECISIONS.md` (Minimum):

1. the method you add to `EventsRepository`: its name, parameters and
   return type;
2. what each status (201, 404, 409, no connection) becomes in the app,
   and whether you add a new case to the sealed `AppException`; if you
   do, name the code that stops compiling and say why that is useful;
3. what the detail screen shows in each case, and in which cases it
   offers *Retry*.

You do not implement it. You defend one decision at Checkpoint B.

<details><summary>Step-by-step help</summary>

1. Look at `create` in `EventsRepository`: what does it return, and why?
   Decide whether `register` needs to return anything the screen uses.
2. Look at your `fromDio`: which case does a 409 become now? Is that
   what the user should see for "the event is full"?
3. Compare two options for 409: keep `ServerException` and check its
   status code in the screen, or add a case such as `ConflictException`.
   Write one advantage of each.
4. For each case, decide whether trying again can help (Task 4 and
   lecture §1: retrying a 4xx does not help).

</details>

**Checkpoint B (TA, Minimum: Tasks 4–7):**

1. Show a successful create, a validation failure and a network failure,
   each with its own message, and point at your `mounted` checks.
   Show an edited title in the app and in `curl`, and explain how the
   screen reaches the repository's `update` without knowing about HTTP.
2. Show your Task 4b table and the procedure record from Task 4c.
3. Show your Task 6 marks and how you found each false sentence.
4. **Defend your decision** from Task 7. The TA may ask: *what if the
   server later adds 401 for a user who is not signed in?*
5. The TA reads your AI note and one row of your `predictions.md` where
   your prediction was wrong, and asks what you understand now.

### Task 8 — Extra task: infinite scrolling

**AI-use level:** 3 — Draft and verify.

Change the feed to request one page at a time (`limit: 20`) and load the
next page when the user reaches the end of the list (a
`ScrollController` listener, or `NotificationListener<ScrollNotification>`).
Keep `total` so the app stops requesting when everything is loaded. Add a
test with the fake adapter that asserts the second page is requested only
after scrolling.

## Mid-exam review

**AI-use level:** 0 — No AI.

Your mid exam was returned in the lecture. In `MIDEXAM_REVIEW.md`, for
each mid-exam question you lost marks on, write which week it came from
and which quiz item practises it (for example "Q4 — week 3, layout —
week 3 quiz item 6"). Then add one line: which of these topics you will
practise again before the final exam, and how. The TA does not mark this
file; it is for you.

## If you are stuck

Try each level in order, and stop as soon as you can continue.

**Task 2a — the test that comes first**
1. *Question:* which test in the same group already makes the fake server
   answer with an error status? What must change for a 422?
2. *Steps:* (1) `install` a handler that returns `FakeResponse.json(422,
   {...})` with an `error` text; (2) call `repo.fetchAll` inside
   `expectLater`; (3) expect `throwsA(isA<ValidationException>())`;
   (4) add `.having` for the message.
3. *Completion:* fill in the two blanks.
   ```dart
   test('a 422 becomes ValidationException with the server message', () async {
     install((_) async => ________________);

     await expectLater(
       repo.fetchAll,
       throwsA(________________),
     );
   });
   ```

**Task 2b — fromDio**
1. *Question:* for a bad response, where are the status code and the
   body? (Hover over `e.response`.)
2. *Steps:* (1) `switch (e.type)` with one `case` group per row of the
   table; (2) for `badResponse`, read the status code; (3) read `error`
   from the body only if the body is a `Map`; (4) return the case for
   404, then for 400 and 422, then the rest.
3. *Look at:* `BookingFailure._fromResponse` reads `detail` in the same
   way.

**Task 3a — fetchAll**
1. *Question:* after the first page, how do you know whether there is
   another page?
2. *Steps:* (1) an empty list and `page = 1`; (2) in a loop, request the
   page; (3) add its items, mapped with `toDomain()`; (4) stop when you
   have `total` events or the page is empty; (5) otherwise `page++`.
3. *Completion:* fill in the two blanks.
   ```dart
   final events = <Event>[];
   var page = 1;
   while (true) {
     final response = await _dio.get<Map<String, dynamic>>(
       '/events',
       queryParameters: {'page': page, 'limit': _pageSize},
     );
     final pageDto = EventPageDto.fromJson(_body(response));
     ________________;
     if (________________) break;
     page++;
   }
   return events;
   ```

**Task 3a — fetchById**
1. *Question:* after `_guard` has done its work, what type does a 404
   have?
2. *Steps:* (1) run the request inside `_guard`; (2) wrap that call in a
   `try`; (3) catch the case a 404 becomes and return `null`.

**Task 5a — _save**
1. *Question:* which two lines must not run if the screen was closed
   while the request was running?
2. *Steps:* (1) `await` the notifier's `create`; (2) check `mounted`;
   (3) close the screen; (4) `on AppException catch (e)`; (5) a `switch`
   expression that gives the text; (6) check `mounted`, then show the
   snackbar.
3. *Look at:* `describeFailure` in the worked example.

**Task 5b — edit**
1. *Question:* after the server has answered, which two places still
   hold the old title?
2. *Steps:* (1) `await` the repository's `update`; (2) build a new list
   in which the event with the same id is replaced by the server's copy;
   (3) set `state`; (4) invalidate `eventProvider` for that id; (5) in
   `_editTitle`, `await` the dialog, return if the result is `null`,
   empty or unchanged, check `mounted`, call `edit` inside `try`, and
   show the message `on AppException`.
3. *Completion:* fill in the two blanks.
   ```dart
   final saved = await _repo.update(changed);
   state = AsyncData([
     for (final e in state.value ?? const <Event>[])
       ________________,
   ]);
   ________________;
   return saved;
   ```

## Exit task

At the end of the lab, close your laptop. The TA gives you one short
question on paper. It is like the tasks in this lab but not the same. You
have until the TA collects the papers. It is worth 2 of the 10 points and
shows you, and the instructor, what you can do without help.

## Rubric (10 points)

The TA records a level for each checkpoint and writes one "Next step"
line for you.

| What is checked | Not yet | Working | Can explain and change it |
|---|---|---|---|
| **Checkpoint A** — API notes; `fromDio` maps every case; repository with paging, CRUD and 404 handling; the missing-`await` table explained | 0 | 2 | 3 |
| **Test written first and seen failing (show the TA)** — the 422 test of Task 2a | 0 | 1 | 2 |
| **Checkpoint B** — app runs against the server; failure and timeout table; procedure record; create flow with per-case messages and `mounted` checks; edit through `update` from the detail screen; assistant's answer marked; design defended; AI note | 0 | 2 | 3 |
| **Exit task** (marked 0–2 by the TA from the key) | | | |

*Next step (written by the TA):* ______________________________

## AI note

Add a file `AI_NOTE.md` with three lines. The TA reads it at
Checkpoint B.

1. Which task did you use an assistant for (or "none")?
2. What did it get wrong, or what did you not understand?
3. What did you check yourself, and how?

## Submit

Lab work is individual. Push your lab work (with your test and
`tool/server_status_check.dart`), `api-notes.md`, `predictions.md`,
`DECISIONS.md`, `MIDEXAM_REVIEW.md` and `AI_NOTE.md` to `week09/` of
your lab repository by the start of the next lab. **Milestone 2** is due
at the end of next week and requires both remote data sources working:
the REST source from this week and Firebase from next week.

Make at least one commit for each required task, with the week and the
task in the message, for example `feat(week09): task 2 <what changed>`,
and push. Before the deadline, run `dart tool/check_lab_commits.dart
../mad-labs-UGR-XXXX-YY 09` from the root of the course repository. Your
work is collected from GitHub at the start of the next lab. A required
task without a commit costs 1 of the 10 rubric points (see
`guides/lab-repository.md`).

## Before the next lab

Week 10 uses the Firebase Emulator Suite, which needs tools that you
download once. Do this before the week 10 lab, on a day when you have
internet; after that the emulators work offline.

- [ ] Install **Node.js** (the LTS version) from https://nodejs.org.
      Check: `node --version`.
- [ ] Install a **Java runtime, JDK 21 or newer** (for example Temurin
      from https://adoptium.net). Check: `java -version`.
- [ ] Install the Firebase command-line tools:
      `npm install -g firebase-tools`. Check: `firebase --version`.
- [ ] Install the rules-test packages and download the emulators:

  ```bash
  cd weeks/week10-firebase/lab/starter/firebase
  npm install
  firebase emulators:start --only auth,firestore,storage
  ```

  Wait until the terminal says that all emulators are ready, then stop
  them with Ctrl+C. The emulator files are now on your computer.

If a step fails, write down the error message and bring it to the TA at
the start of the week 10 lab. `guides/troubleshooting.md` has a section
"Ports and emulators".
