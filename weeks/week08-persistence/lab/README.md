# Lab 8 — Saving data

**Starter:** `lab/starter/` · **Solution:** `lab/solution/` appears in the repository after the lab week

This is the mid-exam week; the lab is shorter than usual. Notes, settings
and the About page get real storage.

## Goal

Notes stay after a restart (SQLite through drift), the theme choice is
remembered (`shared_preferences`), notes can be exported and imported as
JSON, dates are formatted for people, and the About screen loads a
bundled JSON file with a `FutureBuilder`. You write the test for the
drift `delete` before the code, read a migration step and predict what it
does, and decide where a new piece of data should be stored.

## How this lab works

- **AI-use level.** Under each task heading you find its level (see
  `syllabus/policies.md`): **0** No AI, **1** Explain only, **2** Review,
  **3** Draft and verify. Most tasks are level 2: you write the code
  first, then you may ask an assistant to review it. Task 4 (dates) is
  level 3: an assistant may write a first version, and you check every
  line against the tests and the app.
- **Two checkpoints.** A TA signs **Checkpoint A** (after Task 3) and
  **Checkpoint B** (after Task 5). At each checkpoint the TA points at one
  line of your code and asks what happens if you remove it or change it.
  Predict first, then try it.
- **Minimum for the checkpoint.** If you are short of time, finish the
  steps marked *Minimum* first.
- **Worked examples.** The lecture example is a reading list of
  bookmarks: `lib/exercises/lecture_persistence.dart` (JSON, preferences,
  a drift table with a migration, dates) and
  `lib/exercises/lecture_reading_tip.dart` (a `FutureBuilder`). Its tests
  are in `test/exercises/lecture_persistence_test.dart`. Each task is
  similar to one example, but not the same. Read the example, close it,
  then write your code. Run it on its own with
  `flutter run -t lib/exercises/lecture_reading_tip.dart`.
- **Interface and tests, not code.** The `TODO(lab)` comments say *what*
  must be true, not *how*. The tests are the specification. For drift you
  also use the package documentation, as you will in your project.
- **Exit task.** The lab ends with a short task on paper, with your laptop
  closed.
- **Stuck?** Read "If you are stuck" near the end of this file before you
  open anything else.

## Setup

```bash
dart tool/start_lab.dart 08 ../mad-labs-UGR-XXXX-YY   # once: copies the starter into your lab repository
cd ../mad-labs-UGR-XXXX-YY/week08
flutter pub get                 # or: flutter pub get --offline
flutter analyze --fatal-infos   # clean before you start
flutter test                    # some tests fail until the lab is done
flutter run                     # Android or iOS; web no longer works
                                # (drift uses dart:ffi)
```

**No network?** If `flutter pub get` fails, copy the `pub-cache` folder
from the TA's USB drive and set `PUB_CACHE` to it, as in lab 1, then run
`flutter pub get --offline`. For the drift documentation without network,
type `_db.into(_db.notes).` in your editor and read the methods it
suggests, with their documentation comments.

**SQLite for the tests.** The drift tests run against real SQLite on your
computer, not on the phone. On Linux, `test/sqlite_test_support.dart`
finds the library. On Windows and macOS the `sqlite3` package uses the
SQLite that comes with the operating system. If a drift test stops with
*Failed to load dynamic library*, see "Database" in
`guides/troubleshooting.md`.

The generated drift, freezed and JSON files are already in the starter.
Run `dart run build_runner build -d` only if you change a file that has
a `part '*.g.dart'` or `part '*.freezed.dart'` line, for example the
`Notes` table in the extra task.

Already in the starter: the `Notes` notifier as an `AsyncNotifier`, the
`NotesDatabase` schema with its migration, the settings model (with its
own `AppThemeMode` enum), notifier and screen, the theme switch in
`app.dart`, `assets/data/about.json`, and the tests for every task except
the one you write.

Copy the prediction tables of this lab into one file, `predictions.md`.

## Tasks

### Task 1 — JSON

**AI-use level:** 2 — Review. Write the code first; then you may ask an
assistant to review it.

**1a — Read the generated code.** Open
`lib/features/notes/domain/note.g.dart` (generated). Fill in the first
column before you look, then find how `updatedAt` is written and read.
Change nothing.

| Question | Prediction | What you found | Same? |
|---|---|---|---|
| A note has `updatedAt` = 2 October 2026, 14:05. What value does `toJson` put in the map? | | | |
| Which function turns that value back into a `DateTime`? | | | |

Compare with `Bookmark.toJson` in `lecture_persistence.dart`, which is
written by hand.

**1b (Minimum).** Implement `NotesJson.encode` and `decode` in
`lib/features/notes/data/notes_json.dart`. The comment above the class
gives the requirement; `test/features/notes/notes_json_test.dart` is the
specification. The worked example is `BookmarksExport`.

Run `flutter test test/features/notes/notes_json_test.dart`. Then in the
app: Settings → *Copy notes as JSON*, paste into any text field to look
at it, and *Import notes from clipboard*.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| You copy the notes, change `"version": 1` to `2` in the text, copy it again and import. What does the app show? | | | |

### Task 2 — Preferences

**AI-use level:** 2 — Review.

**2a (Minimum).** Implement `load` and `save` in
`lib/features/settings/data/settings_repository.dart`. The comment above
`load` gives the requirement; `test/features/settings/settings_test.dart`
is the specification. The worked example is `ReadingPrefsStore`.

The settings model uses its own enum, `AppThemeMode`, not Flutter's
`ThemeMode`: the domain layer is plain Dart (week 5). Find the function
in `app.dart` that turns one into the other.

Run `flutter test test/features/settings`. In the app, choose *Dark* in
Settings, stop the app completely, and start it again.

**2b — Your own design: where to store it (Minimum).** The event detail
screen has a *Register* button, but the app forgets the registration
when it stops. The requirement: the app remembers which events the user
has registered for, and the events screen can later show a mark on
those events. Decide where to store this: preferences, a file, or a new
drift table. Write your decision, the reason, and one change in the
requirement that would make you choose differently, in `DECISIONS.md`.
You do not implement it.

### Task 3 — drift

**AI-use level:** 2 — Review. Writing the test before the code is the
skill this task trains: write it yourself.

In `lib/features/notes/data/notes_repository.dart`, `getAll` in
`DriftNotesRepository` is done for you as the worked example of a drift
query. The `_toDomain` and `_toRow` converters are provided.

**3a (Minimum).** Implement `upsert`: it inserts a note whose id is new
and replaces the row of a note whose id exists. Find the right call in the
drift documentation, page *Writes (update, insert, delete)*:
https://drift.simonbinder.eu/dart_api/writes/. The lecture example uses
`insert` and `update`; neither does both.

Run `flutter test test/features/notes/drift_notes_repository_test.dart`.
This test runs against real SQLite in memory.

**3b — Red (Minimum).** In
`test/features/notes/drift_notes_repository_test.dart`, write the test
*delete removes only the row with that id* in the `TODO(lab)` slot,
**before** you change `delete`. Store two notes, delete one, and check
what `getAll` returns.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| Run your test now. Does it fail? Which line, and why? | | | |

Keep the failing output on screen or take a screenshot: you show it at
Checkpoint A.

**3c — Green (Minimum).** Implement `delete` until your test passes. The
worked example is `BookmarksStore.removeRead`, which deletes by a
different condition. Then change `notesRepositoryProvider` so the app
uses the drift repository (see the `TODO(lab)` comment). Create two
notes, pin one, stop the app, and start it again.

**3d — Read the migration (Minimum).** Open
`lib/features/notes/data/db/notes_database.dart`. Find `schemaVersion`
and the `onUpgrade` step. Version 1 of the app had no `isPinned` column.
Fill in the first column of the table, then open
`test/features/notes/notes_migration_test.dart`, which builds a
version-1 database, and run it.

| Question | Prediction | What you saw | Same? |
|---|---|---|---|
| A phone has a version-1 database with three notes. The new app starts. Which value of `from` does `onUpgrade` get, and which line runs? | | | |
| What is `isPinned` for the three old notes afterwards? | | | |
| You comment out the `addColumn` line and run the migration test. Does it pass? If not, what is the error? | | | |

Comment out the `addColumn` line, run the test, read the error, and put
the line back.

**Checkpoint A (TA, Minimum: Tasks 1b, 2, 3a–3d):**

1. Show notes and the theme staying after a restart.
2. Show your failing output from Task 3b, then your passing test.
3. Explain what your `upsert` call does when the id exists, and why the
   notifier tests use `InMemoryNotesRepository` while the drift tests use
   `NativeDatabase.memory()`.
4. Explain your Task 3d table: what `onUpgrade` does for a user who
   updates the app, and what goes wrong without it.
5. **Defend your decision** from Task 2b. The TA may ask: *what if the
   app must also show the date on which the user registered?*

### Task 4 — Dates

**AI-use level:** 3 — Draft and verify. An assistant may write a first
version; you check each line against the tests and the app.

**4a.** In `event_card.dart`, replace the month array with
`DateFormat.MMM()` and add the start time (`DateFormat.jm()`) to the
venue line. In `event_detail_screen.dart`, format the start with
`DateFormat.yMMMMEEEEd().add_jm()`. The worked example is `formatSaved`.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| An event starts on 18 October 2026 at 8:30. What text does the detail screen show? | | | |

**4b.** In `events_screen.dart`, sort `upcoming` by start, soonest first,
and `past` by start, most recent first. The worked example is
`newestFirst`.

Run `flutter test test/features/events/event_dates_test.dart`. If the
time does not match, read the test: `DateFormat.jm()` puts a narrow
no-break space (U+202F), not an ordinary space, before `AM`.

### Task 5 — FutureBuilder

**AI-use level:** 2 — Review.

**5a (Minimum).** Convert `AboutScreen`
(`lib/core/presentation/about_screen.dart`) to a `StatefulWidget` that
loads `assets/data/about.json` once and shows it with a `FutureBuilder`.
The comment above the class says what to show while it loads, on an
error and when it has loaded; `test/core/about_screen_test.dart` is the
specification. The worked example is `ReadingTipScreen`.

**5b.** Add a `debugPrint('loading about.json')` at the start of
`_load` and open the About screen. Fill in the table, then press `r` (hot
reload) twice in the terminal where `flutter run` runs. Hot reload runs
`build` again but not `initState`. Then move the creation of the future
into `build` for a moment and do the same. Put it back afterwards.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| The future is created in `initState`. You hot reload twice. How many new lines does the console print? | | | |
| The future is created in `build`. You hot reload twice. How many new lines does the console print? | | | |

Run `flutter test`.

**Checkpoint B (TA, Minimum: Task 5a):**

1. Show the About screen and the sorted events with formatted dates.
2. Explain why the future is created in `initState`, using your Task 5b
   table.
3. Say when you would use a provider instead of a `FutureBuilder` (week
   5); week 9 compares them in detail.
4. The TA reads your AI note and one row of your `predictions.md` where
   your prediction was wrong, and asks what you understand now.

### Task 6 — Extra task: a migration

**AI-use level:** 3 — Draft and verify.

Add a nullable text column `colour` to the `Notes` table (in Dart:
`TextColumn get colour`), bump `schemaVersion` to 3 and add the migration
step. Write a test like `notes_migration_test.dart` that starts from a
version-2 database. Then install the version-2 build on the emulator,
create notes, install version 3, and check that the notes are still
there.

## If you are stuck

Try each level in order, and stop as soon as you can continue.

**Task 1b — decode**
1. *Question:* what can be wrong with a text that someone pastes? Name
   three cases that the test checks.
2. *Steps:* (1) `jsonDecode` the text; (2) check that the result is a
   map; (3) check the version; (4) check that `notes` is a list;
   (5) turn each item into a `Note`.
3. *Completion:* fill in the two blanks.
   ```dart
   final decoded = jsonDecode(source);
   if (decoded is! Map<String, dynamic>) {
     throw const FormatException('Expected a JSON object');
   }
   if (________________) {
     throw FormatException('Unsupported version: ${decoded['version']}');
   }
   final items = decoded['notes'];
   if (items is! List) {
     throw const FormatException('Expected "notes" to be a list');
   }
   return [for (final item in items) ________________];
   ```

**Task 2a — load**
1. *Question:* what does `getString` return the first time the app runs,
   and what must `load` return then?
2. *Steps:* (1) read the stored name; (2) find the `AppThemeMode` with
   that name, or use `system`; (3) read the bool with a default;
   (4) build the `Settings`; (5) `save` writes the name and the bool.
3. *Look at:* `ReadingPrefsStore.load` does the same for `ListDensity`.

**Task 3a — upsert**
1. *Question:* in SQL, what happens when you insert a row whose primary
   key exists? What do you want to happen instead?
2. *Steps:* (1) open the drift page *Writes*; (2) find the section on
   upserts; (3) start from `_db.into(_db.notes)`; (4) pass `_toRow(note)`.
3. *Look at:* the test *upsert with the same id replaces the row*.

**Task 3b — the test that comes first**
1. *Question:* if `delete` deleted every row, would a test with one note
   find the mistake?
2. *Steps:* (1) make a second note with `note.copyWith(id: 'n2')`;
   (2) `upsert` both; (3) `delete('n1')`; (4) expect `getAll` to return
   only the second note.
3. *Completion:* fill in the two blanks.
   ```dart
   test('delete removes only the row with that id', () async {
     final other = note.copyWith(id: 'n2', title: 'Other');
     await repo.upsert(note);
     ________________;
     await repo.delete('n1');
     expect(________________, [other]);
   });
   ```

**Task 5a — FutureBuilder**
1. *Question:* where can you create the future so that it is created
   once for the life of the screen?
2. *Steps:* (1) make the class a `StatefulWidget` with a `State`;
   (2) a `late final` future field set in `initState`; (3) a
   `FutureBuilder` with that future; (4) check `hasError`, then
   `hasData`; (5) build the content from the map.
3. *Look at:* `ReadingTipScreen` has the same parts.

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
| **Checkpoint A** — JSON export and import; theme and notes stay after a restart; `upsert` explained; migration table explained; storage decision defended | 0 | 2 | 3 |
| **Test written first and seen failing (show the TA)** — the `delete` test of Task 3b | 0 | 1 | 2 |
| **Checkpoint B** — dates formatted and sorted; About screen with a `FutureBuilder` whose future is created once, explained with your table; AI note | 0 | 2 | 3 |
| **Exit task** (marked 0–2 by the TA from the key) | | | |

*Next step (written by the TA):* ______________________________

## AI note

Add a file `AI_NOTE.md` with three lines. The TA reads it at
Checkpoint B.

1. Which task did you use an assistant for (or "none")?
2. What did it get wrong, or what did you not understand?
3. What did you check yourself, and how?

## Reflection

Add a file `REFLECTION.md` with two lines. Write it alone.

1. One topic from weeks 5–8 that you can explain without an assistant.
2. One topic that you cannot explain yet, and whether you used an
   assistant in this lab.

## Submit

Lab work is individual. Push your lab work (with your test),
`predictions.md`, `DECISIONS.md`, `AI_NOTE.md` and `REFLECTION.md` to
`week08/` of your lab repository by the start of the next lab.

Make at least one commit for each required task, with the week and the
task in the message, for example `feat(week08): task 2 <what changed>`,
and push. Before the deadline, run `dart tool/check_lab_commits.dart
../mad-labs-UGR-XXXX-YY 08` from the root of the course repository. Your
work is collected from GitHub at the start of the next lab. A required
task without a commit costs 1 of the 10 rubric points (see
`guides/lab-repository.md`).

## Before the next lab

- Week 9 calls a REST server that runs on your computer. Install Docker
  Desktop or Podman if you can; otherwise the server runs with `dart run`
  (see the week 9 lab).
