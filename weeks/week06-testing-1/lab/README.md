# Lab 6 — Writing tests

**Starter:** `lab/starter/` · **Solution:** `lab/solution/` appears in the repository after the lab week

## Goal

This lab is different: the production code is almost complete and you
write the tests. You choose test cases from a rule and check that your
tests find faults in wrong code, develop a notifier method test first,
check tests that an assistant wrote, test providers with a mock and with
a fake you write yourself, choose the cases for a screen's loading, data
and error states, and use a coverage report to find a branch that no
test runs.

## How this lab works

- **AI-use level.** Under each task heading you find its level (see
  `syllabus/policies.md`): **0** No AI, **1** Explain only, **2** Review,
  **3** Draft and verify. Choosing test cases and writing a test before
  the code are the skills this lab trains, so Tasks 1–3 are level 0: an
  assistant would do the thinking for you. In Tasks 4–6 you may ask an
  assistant what an error or a matcher means, but you write the tests.
- **Checkpoints.** Two checkpoints are signed by a TA (**Checkpoint A** and
  **Checkpoint B**). Steps called **Self-check** are for you and your
  neighbour. At Checkpoint A the TA gives you a small new requirement,
  and you write its failing test first, in front of the TA.
- **Minimum for the checkpoint.** If you are short of time, finish the
  steps marked *Minimum* first.
- **Worked examples.** `lib/exercises/lecture_testing.dart` and its tests
  in `test/exercises/lecture_testing_test.dart` are the lecture examples:
  test cases chosen from a rule (`badgeText`), a provider tested with a
  mock and with a hand-written fake (`quoteProvider`) and a screen with loading, data and error states
  (`QuotePage`). `lib/exercises/lecture_archive.dart` and
  `test/exercises/lecture_archive_test.dart` are the end of the live
  coding: `Memos.archive`, written test first. Each task is similar to
  one example, but not the same. Read the example, close it, then write
  your tests.
- **Faulty versions.** `tool/check_faults.sh` runs your tests against
  versions of the code with a fault in them, and tells you which faults
  your tests catch. A test that passes on wrong code does not protect
  you.
- **Exit task.** The lab ends with a short task on paper, with your laptop
  closed.
- **Stuck?** Read "If you are stuck" near the end of this file before you
  open anything else.

## Setup

```bash
dart tool/start_lab.dart 06 ../mad-labs-UGR-XXXX-YY   # once: copies the starter into your lab repository
cd ../mad-labs-UGR-XXXX-YY/week06
flutter pub get                 # or: flutter pub get --offline
flutter analyze --fatal-infos   # clean before you start
flutter test                    # some tests in note_test.dart fail until you finish Task 1, step 1
```

**No network?** If `flutter pub get` fails, copy the `pub-cache` folder
from the TA's USB drive and set `PUB_CACHE` to it, as in lab 1, then run
`flutter pub get --offline`. `mocktail` is already declared in
`pubspec.yaml`.

`tool/check_faults.sh` and `tool/coverage.sh` are `bash` scripts. They
run in a terminal on Linux and macOS, and in **Git Bash** on Windows (it
comes with Git). Run them from the `starter` folder.

Each test file you work on has a `TODO(lab)` comment that says which task
it belongs to. Delete the placeholder test when you add real ones. Copy
the prediction tables of this lab into one file, `predictions.md`.

## Tasks

### Task 1 — Unit tests for `Note`, from a rule

**AI-use level:** 0 — No AI. Choosing the cases is the skill this task
trains.

`Note.preview()` already exists in `lib/features/notes/domain/note.dart`.
Do not change that file in this lab. Your tests go in
`test/features/notes/note_test.dart`.

1. **Complete two tests (Minimum).** The file has a helper `note(...)`
   that builds a `Note`, one finished test, and two tests with a part
   missing (each has a `TODO(lab)` comment):
   - (a) the *arrange* step is not finished: build the note that the
     test name describes;
   - (b) the expected value is missing: replace `''` with the value that
     the rule below gives.

   Run `flutter test test/features/notes/note_test.dart`. Both tests
   fail first. When (b) fails, the message shows an *Actual* value. Do
   not copy it into the test: work out the value from the rule, and then
   check that the message agrees.
2. **Your own tests (Minimum).** This is the rule for `preview()`:

   > `preview()` returns the first line of the body. Spaces and blank
   > lines at the start and at the end of the body are ignored. If that
   > line is longer than `maxLength` characters, `preview()` returns the
   > first `maxLength` characters with trailing spaces removed, followed
   > by `…`. A body with no text gives an empty string. `maxLength` is 80
   > unless the caller gives another value.

   Write tests for this rule in the `Note.preview` group. **Choose the
   cases yourself.** Include at least one case at the exact boundary: a
   line whose length is exactly `maxLength`. Give each test a name that
   is a sentence about one behaviour. A small `maxLength` (for example
   5) makes the cases short and easy to read.
3. **Check your tests against faulty versions (Minimum).** First write
   your prediction in the table. Then run:

   ```bash
   tool/check_faults.sh
   ```

   The script runs your tests once on the correct code (they must pass),
   and then once on each faulty version of `preview()`. A fault is
   *caught* when at least one of your tests fails on it. For each fault
   that is *not caught*, write a test that passes on the correct code and
   fails on the faulty version, and run the script again. When every
   fault is caught, run `tool/check_faults.sh --show` to see the line
   that each fault changes, and write next to each fault which of your
   tests catches it. The script puts `note.dart` back after each run.

   | Step | Prediction | What you saw | Same? |
   |---|---|---|---|
   | Before the first run: which faults will your tests **not** catch? (Guess what the faults could be.) | | | |

<details><summary>Step-by-step help</summary>

- Read the rule sentence by sentence. Each sentence is at least one test.
- For a rule with a limit, test three lengths: shorter than the limit,
  exactly the limit, and one more than the limit.
- Test the special inputs: an empty body, a body with two lines, a body
  that starts with a blank line.
- For the cut: choose a line where the character just before the cut is
  a space, so that you can see whether it is removed.
- Each test checks the exact result with a plain value, for example
  `expect(p, 'abcde…')`, not only `endsWith('…')` or `isNotEmpty`.

</details>

**Self-check 1:** swap test names with your neighbour. Read only the
names. Could you write each of their tests from its name alone?

### Task 2 — Test first: `Notes.duplicate`

**AI-use level:** 0 — No AI. Writing the test before the code is the
skill this task trains and the step you repeat in front of the TA.

`Notes` (in `lib/features/notes/data/notes_notifier.dart`) does **not**
have a `duplicate` method yet. This is the rule:

> `duplicate(id)` adds a copy of the note with that id to the list and
> returns the copy. The copy's title is the original title followed by
> ` (copy)`, and its body is the same. The copy has its own id. A copy is
> never pinned, even when the original is pinned. Its `updatedAt` is the
> `now` that the caller gives, or the current time. For an id that does
> not exist, `duplicate` returns `null` and the list does not change.

The method signature is `Note? duplicate(String id, {DateTime? now})`.

1. **Red (Minimum).** In `test/features/notes/notes_duplicate_test.dart`,
   write tests for this rule **before** you write any code. Choose the
   cases yourself. Use `ProviderContainer.test()` in `setUp`, as in
   `test/exercises/lecture_archive_test.dart`. Run
   `flutter test test/features/notes/notes_duplicate_test.dart`. The
   tests do not compile, because `duplicate` does not exist. That is the
   failing ("red") state. Keep the output on screen or take a
   screenshot: you show it at Checkpoint A.
2. **Green (Minimum).** Write `duplicate` in `notes_notifier.dart` in the
   simplest way that makes your tests pass.
3. **Refactor.** Can `duplicate` reuse `add`? Change it, and run the
   tests again. They tell you whether the change broke something.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| Before step 1: what does `flutter test` report for a test that calls a method that does not exist? | | | |

**Checkpoint A (TA, Minimum: Task 1 and Task 2 steps 1–2):**

1. Run `tool/check_faults.sh` in front of the TA, and say which of your
   tests catches each fault.
2. Show the failing output from Task 2 step 1, then your passing tests.
3. **A new requirement.** The TA gives you a small new requirement for
   `duplicate` (for example, *a copy of a note with a blank title is
   titled `(copy)`*). In front of the TA: write the test first, run it
   and show that it fails, then change `duplicate` until it passes.
   Before you run the test, say which line of `duplicate` you expect to
   change.

### Task 3 — Check an assistant's tests

**AI-use level:** 0 — No AI. The assistant's answer is already saved; you
do the checking yourself.

Open `lab/ai_answers/seats_label_tests.md`. A student asked an assistant
to write tests for `seatsLabel`, which is in
`lib/exercises/seats_label.dart`. It is not part of Campus Companion. Do
not change `seats_label.dart`.

1. **Predict (Minimum).** Without running anything, write in
   `predictions.md`: (a) will the assistant's tests pass on the correct
   `seatsLabel`? (b) Give one wrong version of `seatsLabel` that would
   pass all of them. (c) Which of the five numbered sentences under
   "Why these tests are good" are true?
2. **Run (Minimum).** Copy the assistant's test file into a new file
   `test/exercises/seats_label_test.dart`. Run
   `flutter test test/exercises/seats_label_test.dart`, then
   `tool/check_faults.sh seats`. Write down what each run reported.
3. **Mark (Minimum).** In `predictions.md`, for each of the assistant's
   tests, write what it does **not** check. For each numbered sentence of
   the explanation, write whether it is true or false and how you found
   out: by running the tests, by running `tool/check_faults.sh seats`,
   by running `tool/coverage.sh` and reading the line for
   `seats_label.dart` (without `lcov`, open `coverage/lcov.info`, find
   `SF:lib/exercises/seats_label.dart`, and compare `LF`, the lines
   found, with `LH`, the lines hit), or by reading the matcher's documentation (hover
   over it in your editor, which works offline). There is more than one
   false sentence.
4. **Fix.** Change `test/exercises/seats_label_test.dart` until
   `tool/check_faults.sh seats` catches every fault, and keep the file.

If you have an assistant, you may also send it the same prompt and
compare its answer with the saved one. Record what you found in your AI
note.

### Task 4 — Provider tests with a mock and with a fake

**AI-use level:** 1 — Explain only. You may ask what a `mocktail` error
means; you write the tests and the fake.

**4a — A mock.** In `test/features/events/events_providers_test.dart`, create
`MockEventsRepository extends Mock implements EventsRepository` and a
`ProviderContainer.test` with `eventsRepositoryProvider` overridden by
the mock and `retry: (retryCount, error) => null`. The worked example is
the group `quoteProvider` in `test/exercises/lecture_testing_test.dart`.
Write tests that show (Minimum):

- `eventsProvider` gives the repository's list, and asks the repository
  once (`verify`);
- the value is cached: reading it twice asks the repository once;
- after `container.invalidate(eventsProvider)` the repository is asked
  again;
- when the repository fails (a failed `Future`), `eventsProvider` is an
  `AsyncError`; keep a listener open while you check;
- `eventProvider('e1')` asks the repository for `'e1'`.

Then try one change, and write your prediction first:

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| Remove the `retry:` line and run the failing-repository test. What happens, and why? | | | |

Put the line back.

**4b — A fake (Minimum).** In `test/features/events/events_fake_test.dart`,
write a class `CountingEventsRepository` that implements
`EventsRepository` by hand, without `mocktail`:

- its constructor takes a list of events and keeps it in memory;
- `fetchAll` returns that list, and a field `fetchAllCalls` counts how
  often `fetchAll` was called;
- `fetchById` returns the event with that id, or `null`.

Use your fake instead of a mock (override `eventsRepositoryProvider`
with it, retry turned off) in two tests:

- `eventProvider` gives the right event for a known id, and `null` for
  an unknown id;
- `eventsProvider` gives the fake's events, and reading it twice calls
  `fetchAll` once (check `fetchAllCalls`, not `verify`).

The worked example is `FakeQuoteRepository` and the group *quoteProvider
with a fake* in `test/exercises/lecture_testing_test.dart`. In
`predictions.md`, answer in two sentences: which of your 4a tests would
you keep as a mock, and why?

### Task 5 — Widget tests for `EventDetailScreen`

**AI-use level:** 1 — Explain only.

**Requirement.** `EventDetailScreen` shows one event. While the event
loads, it shows a loading indicator. Then it shows the event's title,
description and price (`Paid` or `Free`), or `Event not found` when there
is no event with that id, or an error message when the repository fails.
Its *Register* button shows a snackbar.

In `test/features/events/event_detail_screen_test.dart`, write a helper
`screen(id)` that wraps `EventDetailScreen` in a `ProviderScope` (mock
repository, retry turned off) and a `MaterialApp`. The worked example is
the group `QuotePage` in `test/exercises/lecture_testing_test.dart`.

Read the screen's code and the requirement, and **choose the cases
yourself**. Before you write a test, list your cases in `predictions.md`:
one line per case, saying what the repository returns and what the test
expects to see. Then write one widget test per case (Minimum: every state
of the screen that the requirement names). At Checkpoint B the TA reads
your list and asks why you chose it, and which case you would add next.

<details><summary>Step-by-step help</summary>

Write tests that show:

- (Minimum) a `CircularProgressIndicator` first, then, after
  `pumpAndSettle`, the title, the description and `Paid` or `Free`;
- (Minimum) `Event not found` when `fetchById` returns `null`;
- (Minimum) the error message when the repository fails;
- tapping *Register* shows the snackbar.

</details>

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| In the snackbar test, leave out the `pump` after the tap. Does the test pass? | | | |
| Use `pumpAndSettle()` instead of `pump()` after the tap. Does the test pass? | | | |

### Task 6 — Coverage: find one untested branch

**AI-use level:** 1 — Explain only.

```bash
tool/coverage.sh
```

Coverage tells you which lines *ran* during the tests, not whether a test
*checked* their result. Here you use it to find one branch that no test
runs. Find one file under `lib/features/notes/` or
`lib/features/events/` with an untested branch (an `if` or `else`, or an
error path, that did not run). Write a test that runs it and checks the
result (Minimum). In `predictions.md`, note the file, the line, and the
name of your test.

**Checkpoint B (TA, Minimum: Task 3 steps 1–3, Task 4a and 4b, Task 5
every state the requirement names, Task 6):** show your Task 3 marks and
the output of `tool/check_faults.sh seats` after your fix, your provider
tests with the mock and with your fake passing, your list of Task 5 cases
and its widget tests passing, and your coverage test. The TA checks that
your Task 5 cases cover every state of the screen. The TA reads your AI
note and asks one question, for example *your fake and your mock both
check that `fetchAll` ran once: which test would still pass if the
repository's interface gained a method, and why?* or *which of the
assistant's sentences is false, and how did you show it?* The TA may also point at
one line of your tests and ask *what happens if I remove this line?*
Write your prediction, then try it.

### Task 7 — Extra task: the drawer shows the profile name

**AI-use level:** 2 — Review.

`test/core/app_shell_test.dart`: open the drawer and check that it shows
the name from `profileProvider.overrideWithValue(const Profile(name:
'Test User'))`.

## If you are stuck

Try each level in order, and stop as soon as you can continue.

**Task 1 — choosing cases**
1. *Question:* which sentence of the rule talks about a limit? What are
   the three lengths around a limit?
2. *Steps:* (1) one test for a short first line; (2) one for a body with
   two lines; (3) one for a line of exactly `maxLength`; (4) one for a
   line one longer; (5) one with a space just before the cut; (6) one for
   an empty body. Run `tool/check_faults.sh` after each step.
3. *Completion:* fill in the two blanks.
   ```dart
   test('returns a line of exactly maxLength characters unchanged', () {
     expect(note(body: ________).preview(maxLength: 5), ________);
   });
   ```

**Task 2 — the test that comes first**
1. *Question:* what will you call on the notifier, and what do you expect
   to get back?
2. *Steps:* (1) `setUp` with `ProviderContainer.test()` and the notifier;
   (2) add one note with `add`; (3) call `duplicate` with its id; (4)
   expect the title; (5) one more test for each sentence of the rule.
3. *Completion:* fill in the two blanks.
   ```dart
   test('the copy is unpinned even when the original is pinned', () {
     final original = notifier.add(title: 'Plan', body: '');
     ________________;
     final copy = notifier.duplicate(original.id)!;
     expect(________________);
   });
   ```

**Task 4a — the mock**
1. *Question:* what must the mock return when the provider calls
   `fetchAll()`, and how do you tell it that?
2. *Steps:* (1) the mock class; (2) `setUp` with the mock and the
   container; (3) `when(...).thenAnswer(...)`; (4) read
   `eventsProvider.future`; (5) `expect` and `verify`.
3. *Look at:* the test *gives the quote from the repository and asks
   once* in `lecture_testing_test.dart` has the same four parts.

**Task 4b — the fake**
1. *Question:* which two methods must every class that implements
   `EventsRepository` have, and what must each return?
2. *Steps:* (1) the class with `implements EventsRepository`; (2) a
   constructor that keeps the list; (3) `fetchAll`, which adds one to the
   counter; (4) `fetchById` with `where` and `firstOrNull`; (5) the
   container with the override; (6) the two tests.
3. *Completion:* fill in the two blanks.
   ```dart
   @override
   Future<List<Event>> fetchAll() async {
     ________________;
     return ________________;
   }
   ```

**Task 5 — the screen**
1. *Question:* which widgets must be above `EventDetailScreen` for it to
   build in a test? Which branches does its `build` method have?
2. *Steps:* (1) the `screen(id)` helper; (2) one case for each branch of
   the screen's `when`; (3) one case for each button.
3. *Look at:* the helper `page()` in the group `QuotePage`.

## Exit task

At the end of the lab, close your laptop. The TA gives you one short
question on paper. It is like the tasks in this lab but not the same. You
have until the TA collects the papers. It is worth 2 of the 10 points and
shows you, and the instructor, what you can do without help.

## Rubric (10 points)

The TA records a level for each row and writes one "Next step" line for
you.

| What is checked | Not yet | Working | Can explain and change it |
|---|---|---|---|
| **Checkpoint A** — Task 1 tests complete and well named; `duplicate` working; the new requirement done test first; you can say which test catches each fault | 0 | 1 | 2 |
| **Your tests fail on every faulty version** — `tool/check_faults.sh` on your `note_test.dart` (Not yet: two or more faults not caught; Working: one not caught; full marks: every fault caught) | 0 | 1 | 2 |
| **Test written first and seen failing (show the TA)** — your `duplicate` tests before the method, and the new requirement at Checkpoint A | 0 | 1 | 2 |
| **Checkpoint B** — Task 3 marks with how each was found, and the fixed tests; provider tests with a mock and with your own fake passing, and when you would use each; your own Task 5 cases cover every state of the screen and their tests pass; the coverage test; AI note | 0 | 1 | 2 |
| **Exit task** (marked 0–2 by the TA from the key) | | | |

*Next step (written by the TA):* ______________________________

## AI note

Add a file `AI_NOTE.md` with three lines. The TA reads it at Checkpoint B.

1. Which task did you use an assistant for (or "none")?
2. What did it get wrong, or what did you not understand?
3. What did you check yourself, and how?

## Submit

Lab work is individual. Push your lab work (with your tests in `test/`),
`predictions.md` and `AI_NOTE.md` to `week06/` of your lab repository by
the start of the next lab.

Make at least one commit for each required task, with the week and the
task in the message, for example `feat(week06): task 2 <what changed>`,
and push. Before the deadline, run `dart tool/check_lab_commits.dart
../mad-labs-UGR-XXXX-YY 06` from the root of the course repository. Your
work is collected from GitHub at the start of the next lab. A required
task without a commit costs 1 of the 10 rubric points (see
`guides/lab-repository.md`).

**Milestone 1** (`m1` tag) is due at the end of this week. Its tests are
group work in the project repository, not this lab.
