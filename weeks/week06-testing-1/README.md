# Week 6 — Testing I: unit and widget tests

**Outline chapters:** none directly — an added industry topic. Testing is
used in every remaining week and is 15 % of the project rubric.
**Slides:** https://betsegawlemma.github.io/mobile-application-development-course/week06/
**Lab:** [lab/README.md](lab/README.md) · **Quiz:** [quiz.md](quiz.md)

## Learning outcomes

By the end of this week you can:

1. **Explain** the testing pyramid for a Flutter app and **name** the
   test level (unit, widget, integration) that fits a given behaviour.
2. **Choose** test cases from a rule, including the exact boundary, and
   **write** them as unit tests (`group`, `setUp`, matchers,
   `expectLater`) and widget tests (`WidgetTester`, finders, `pump`).
3. **Replace** dependencies with fakes and with `mocktail` mocks, and
   **verify** interactions.
4. **Test** Riverpod providers and notifiers with `ProviderContainer`
   and overrides, including asynchronous providers and errors.
5. **Apply** test-driven development to a small feature, **check**
   whether tests (your own or an assistant's) fail on faulty code, and
   **use** a coverage report to find an untested branch.

## Before the lecture

- Read *Testing Flutter apps* (overview): https://docs.flutter.dev/testing/overview
- Read *An introduction to widget testing*:
  https://docs.flutter.dev/cookbook/testing/widget/introduction
- Milestone 1 is due on Friday 27 November 2026, at the end of next week; its rubric includes tests.

---

## 1. Why test, and what to test

### Why this matters
Since week 1 you have run tests, and in weeks 2, 4 and 5 you wrote a
few, each from a given pattern. Now you choose the test cases yourself.
Writing tests is a skill employers ask about in interviews, because a
code base without tests cannot be changed safely: every change risks
breaking something nobody notices until a user does. Tests also change how you
design code — code that is easy to test is code with clear boundaries,
which is why week 5's architecture makes this week possible.

### The testing pyramid

```mermaid
flowchart TB
  I["Integration tests<br/>whole app on a device or emulator<br/>few, slow, most realistic"]
  W["Widget tests<br/>one widget or screen in a test renderer<br/>some, fast"]
  U["Unit tests<br/>pure Dart: models, notifiers, providers, repositories<br/>many, very fast"]
  I --- W --- U
```

| Level | Tool | Runs where | Speed | Use for |
|---|---|---|---|---|
| Unit | `package:test` via `flutter_test` | Dart VM | milliseconds | domain logic, notifiers, providers, repositories |
| Widget | `flutter_test` `WidgetTester` | Dart VM with a fake renderer | tens of milliseconds | one widget or screen: rendering, taps, text entry |
| Integration | `integration_test` (week 12) | real device or emulator | seconds | end-to-end flows, platform plugins |

Push logic down the pyramid: if a behaviour can be tested as a unit test,
do not test it through widgets. The week 5 architecture makes that
possible — sorting notes is a provider, so it has a unit test, and the
widget test only checks that the list shows what the provider gives it.

### What makes a good test
- **One behaviour per test**, named as a sentence: *archive unpins a
  pinned memo*.
- **Arrange, act, assert** — set up, do one thing, check the result.
- **Deterministic** — no real time, no real network, no shared state
  between tests. `setUp` creates fresh objects for every test.
- **Readable failure** — the matcher's message should tell you what went
  wrong without a debugger.

---

## 2. Unit tests

The lecture example is a small function with a rule
(`lib/exercises/lecture_testing.dart`):

> `badgeText(count)` gives the text of a notification badge. For a count
> of 0 or less it is empty (no badge). For a count from 1 to `max` it is
> the count. For a count above `max` it is `max` followed by `+`.

```dart
// weeks/week06-testing-1/lab/starter/test/exercises/lecture_testing_test.dart
group('badgeText', () {
  test('is empty when there is nothing to show', () {
    expect(badgeText(0), '');
  });

  test('is the count for a small count', () {
    expect(badgeText(7), '7');
  });

  test('is the count when the count is exactly max', () {
    expect(badgeText(99), '99');
  });

  test('is max followed by + when the count is one more than max', () {
    expect(badgeText(100), '99+');
  });
});
```

- `test(name, body)` and `group` come from `package:test`, re-exported by
  `flutter_test`.
- `expect(actual, matcher)`. A plain value is an equality matcher; others
  include `isTrue`, `isNull`, `isEmpty`, `isA<T>()`, `contains`,
  `closeTo`, `throwsA(...)`, `throwsArgumentError`, `isNot(...)`.
- Asynchronous code: `await` inside the test body, and `expectLater` for
  matchers on futures and streams.

Domain classes are the easiest to test because they have no
dependencies. If a class is hard to test, that usually means it does too
much.

### Choosing the cases
A test can only find a mistake in a case it tries. Choose the cases from
the rule, not from the code:

- **One case for each part of the rule.** `badgeText` has three parts
  (empty, the count, `max+`), so at least three cases.
- **The boundary, exactly.** Where the rule says "up to `max`", test
  `max` and `max + 1`. Mistakes such as `<` instead of `<=` are only
  visible there: `badgeText(7)` and `badgeText(250)` give the same result
  with either.
- **Special inputs.** Zero, an empty string, a negative number, a list
  with one element.
- **The exact result.** `expect(badgeText(100), '99+')` checks the
  result. `expect(badgeText(100), isNotEmpty)` passes for many wrong
  results.

---

## 3. Widget tests

A widget test builds a widget tree in a headless renderer, lets you
interact with it, and inspects the result.

```dart
// weeks/week06-testing-1/lab/starter/test/exercises/lecture_testing_test.dart
testWidgets('shows a spinner, then the quote', (tester) async {
  when(() => repo.today()).thenAnswer((_) async => 'Test early.');

  await tester.pumpWidget(page());
  expect(find.byType(CircularProgressIndicator), findsOneWidget);

  await tester.pumpAndSettle();
  expect(find.text('Test early.'), findsOneWidget);
});
```

`QuotePage` (in `lib/exercises/lecture_testing.dart`) shows a spinner
while the quote loads, the quote when it arrives, and a message when the
repository fails. `repo` is a mock (section 4).

### Pumping
- `pumpWidget(w)` — build the tree once.
- `pump([duration])` — advance one frame (optionally by a duration of
  *fake* time). Use after `setState` or to start an animation.
- `pumpAndSettle()` — pump repeatedly until no frames are scheduled.
  Use after navigation and animations. It throws if animations never
  stop (an infinite spinner) — then use `pump(duration)` instead.

Time in widget tests is fake: `pump(const Duration(seconds: 1))` advances
the clock instantly, which is how the loading test in week 5 waits for a
one-second delay in milliseconds.

### Finders
`find.text`, `find.textContaining`, `find.byType`, `find.byIcon`,
`find.byTooltip`, `find.byKey(const Key('save'))`,
`find.widgetWithText(TextField, 'Title')`, `find.byWidgetPredicate`.
Prefer text and semantics the user sees; use keys when text is ambiguous.

Matchers: `findsOneWidget`, `findsNothing`, `findsWidgets`,
`findsNWidgets(n)`.

### Interactions
`tester.tap(finder)`, `tester.enterText(finder, 'x')`,
`tester.drag(finder, const Offset(-300, 0))`, `tester.longPress`. Always
`pump` afterwards — interactions schedule frames, they do not render
them.

### Wrapping
Most widgets need ancestors: `MaterialApp` for theme and directionality,
`Scaffold` for snackbars, `ProviderScope` for Riverpod. A small helper
in the test file builds them once:

```dart
// weeks/week06-testing-1/lab/starter/test/exercises/lecture_testing_test.dart
Widget page() => ProviderScope(
      overrides: [quoteRepositoryProvider.overrideWithValue(repo)],
      retry: (retryCount, error) => null,
      child: const MaterialApp(home: QuotePage()),
    );
```

---

## 4. Fakes and mocks

### Why this matters
The event detail screen depends on a repository that, from week 9,
calls the network. Tests must not depend on the network: they would be
slow, they would sometimes pass and sometimes fail for reasons outside
your code, and they would fail without internet. Replace the dependency.

### Fakes
A **fake** is a working implementation with shortcuts — the
`FakeEventsRepository` in `test/helpers.dart` returns a list instantly.
Write a fake when you need realistic behaviour across many tests.

A fake is an ordinary class that you write by hand. It implements the
interface and keeps its data in memory. It can also count how often it
was asked, so a test can check that without a mocking package:

```dart
// weeks/week06-testing-1/lab/starter/test/exercises/lecture_testing_test.dart
class FakeQuoteRepository implements QuoteRepository {
  FakeQuoteRepository(this.quotes);

  final List<String> quotes;
  int calls = 0;

  @override
  Future<String> today() async {
    final quote = quotes[calls % quotes.length];
    calls++;
    return quote;
  }
}

test('gives the next quote after invalidate', () async {
  final fake = FakeQuoteRepository(['First.', 'Second.']);
  final container = ProviderContainer.test(
    overrides: [quoteRepositoryProvider.overrideWithValue(fake)],
  );

  expect(await container.read(quoteProvider.future), 'First.');
  container.invalidate(quoteProvider);
  expect(await container.read(quoteProvider.future), 'Second.');
  expect(fake.calls, 2);
});
```

There is no `when` and no `verify`: the fake already behaves like a
small repository, and the test reads its state.

### Mocks with mocktail
A **mock** records calls and returns what you tell it to. Use one when a
test needs to control a specific answer or verify that a call happened.

```dart
// weeks/week06-testing-1/lab/starter/test/exercises/lecture_testing_test.dart
class MockQuoteRepository extends Mock implements QuoteRepository {}

test('gives the quote from the repository and asks once', () async {
  when(() => repo.today()).thenAnswer((_) async => 'Test early.'); // stub

  final quote = await container.read(quoteProvider.future);

  expect(quote, 'Test early.');
  verify(() => repo.today()).called(1);                             // verify
});
```

- `when(() => mock.method(args)).thenReturn(x)` for synchronous methods,
  `.thenAnswer((_) async => x)` for asynchronous ones, `.thenThrow(e)`
  to fail.
- `any()` matches any argument; `verify(...).called(n)`,
  `verifyNever(...)`.
- Failing asynchronous calls should return a **failed future**
  (`thenAnswer((_) async => throw Exception('offline'))`), because that
  is what real network code does; a synchronous `thenThrow` on an
  asynchronous method behaves differently.

Mocks are only possible because the code depends on an **interface**
(`QuoteRepository`, or `EventsRepository` in the app). Without the interface there would be
nothing to replace.

---

## 5. Testing Riverpod

### Providers and notifiers without widgets
```dart
// weeks/week06-testing-1/lab/starter/test/exercises/lecture_archive_test.dart
setUp(() {
  container = ProviderContainer.test();
  memos = container.read(memosProvider.notifier);
});

test('archive unpins a pinned memo', () {
  final memo = memos.add('Buy a notebook');
  memos.togglePinned(memo.id);

  memos.archive(memo.id);

  expect(container.read(memosProvider).single.isPinned, isFalse);
});
```

`Memos` (in `lib/exercises/lecture_archive.dart`) is a small notifier
like `Notes`, with a list of memos that can be pinned and archived.

`ProviderContainer.test()` creates a container that is disposed
automatically at the end of the test.

### Asynchronous providers
`container.read(eventsProvider.future)` returns the `Future` behind the
`AsyncValue`; `await` it. To inspect the `AsyncValue` itself, keep a
listener open (`container.listen(provider, (_, _) {})`) so the provider
is not disposed between reads.

### Overrides
`ProviderContainer.test(overrides: [quoteRepositoryProvider.overrideWithValue(repo)])`
— the same mechanism as `ProviderScope(overrides:)` in widget tests.
A notifier's initial state can be replaced too:
`profileProvider.overrideWithValue(const Profile(name: 'Test User'))`.

### Automatic retry
Riverpod 3 retries a provider that fails, with increasing delays. That is
useful in the app (a brief network problem recovers by itself) but in a
test a failing mock is retried again and again, and the test never
finishes. Turn it off in test containers and scopes:
`retry: (retryCount, error) => null`.

---

## 6. Test-driven development

Write the test first, watch it fail, write the smallest code that makes
it pass, then improve the code. The tests show you whether the change
broke something. The live coding develops `Memos.archive` in this way
(`lib/exercises/lecture_archive.dart`):

1. **Red** — the test calls `memos.archive(...)`, which does not exist;
   the test does not compile. That is the failing state. Seeing it fail
   shows that the test really checks something.
2. **Green** — write `archive` in the simplest way that passes.
3. **Refactor** — `togglePinned` and `archive` both replace one memo by a
   changed copy, so both can use one private helper. The tests confirm
   that nothing broke.

```dart
// weeks/week06-testing-1/lab/starter/lib/exercises/lecture_archive.dart
bool archive(String id, {DateTime? now}) {
  if (!state.any((m) => m.id == id)) return false;
  _replace(
    id,
    (m) => m.copyWith(isPinned: false, archivedAt: now ?? DateTime.now()),
  );
  return true;
}
```

TDD is not compulsory, but for logic with clear inputs and outputs it is
faster than debugging in the app, and it makes you decide what "correct"
means before you write code.

---

## 7. Do your tests find mistakes?

A test that passes tells you little on its own: a test that checks
nothing also passes. The real question is whether your tests **fail
when the code is wrong**.

You can check this. Make a copy of the code with one small, deliberate
fault (`<` instead of `<=`, one character cut too early, a missing
`trimRight()`), run the tests, and see whether at least one fails. If
none fails, the fault "survives", and you need a test for that case.
This is called **mutation testing**; tools that do it automatically
exist for many languages. In the lab, `tool/check_faults.sh` does it for
`Note.preview` with a fixed list of faults.

The same check works for tests that **someone else** wrote, including
an assistant. An assistant's tests usually pass, and its explanation can
sound sure. Neither shows that the tests find mistakes. Run them against
a faulty version before you trust them. Lab Task 3 gives you a saved
assistant answer to check in this way.

---

## 8. Coverage

`flutter test --coverage` writes `coverage/lcov.info`; `tool/coverage.sh`
filters out generated files and prints a per-file summary (and an HTML
report if `lcov` is installed).

Coverage tells you which lines *ran* during tests, not whether they were
*checked*. A file at 100 % can still have tests that check nothing: the
assistant's tests in lab Task 3 run every line of `seatsLabel` and still
miss two faults. A lower figure with tests that check exact results is
worth more than a high figure with weak tests. Use the report to find
untested branches — an `else` that never ran, an error state that no
test reached — not as a score to make as high as possible.

The course uses one coverage figure everywhere: **line coverage of at
least 60 % in the project** (the final rubric's Testing row). In this
week's lab, coverage has a different job: you use it to find one branch
that no test runs, and write that test.

---

## How the exams check testing

The mid exam has multiple-choice questions on testing. Part E of the
final exam asks you to write test cases for a given function, on paper.
`../../syllabus/exams.md` has the exam blueprints, the one-page API
reference sheet and sample questions with answers. Try the sample
questions under exam conditions before the mid exam.

## Common mistakes

1. **Weak assertions** — `isNotNull`, `isNotEmpty`, `isA<String>()` or
   `contains('3')` pass for many wrong results. Check the exact value.
2. **No test at the boundary** — testing 3 and 250 for a rule that
   changes at 5. Test the limit and one past it.
3. **Copying the "Actual" value from a failure message into `expect`** —
   the test then agrees with the code, right or wrong. Work out the
   expected value from the rule.
4. **Forgetting to `pump` after an interaction** — the tap happened but
   the screen was not rebuilt, so the assertion sees the old state.
5. **`pumpAndSettle` with an infinite animation** (a spinner that never
   stops) — it times out. Use `pump(duration)`.
6. **Testing real time** — `DateTime.now()` inside code under test. Pass
   the time as a parameter or a provider, as `nowProvider` does.
7. **Sharing state between tests** — a notifier created once at file
   level. Create it in `setUp`.
8. **Mocking what you own** — mocking `Notes` to test `NotesScreen`
   hides real bugs. Mock at boundaries (repositories, network, platform
   plugins); use real notifiers with a `ProviderContainer`.
9. **Asserting on implementation details** — the number of `Column`s, the
   exact widget tree. Assert on what the user sees.
10. **One test that does everything** — when it fails, you do not know
   what broke. Split by behaviour.
11. **Leaving retry on** when testing failures — the test waits for
    retries that will never succeed, and never finishes.

## Industry note

At most companies a pull request without tests is not merged. Reviewers
look for tests at the right level (a unit test for logic, a widget test
for interaction), for fakes at boundaries rather than mocks everywhere,
and for test names that read like requirements. The tests you write this
week are the same shape as those in production Flutter code bases; the
difference is only scale.

## Further reading

- Flutter testing overview: https://docs.flutter.dev/testing/overview
- `flutter_test` API: https://api.flutter.dev/flutter/flutter_test/flutter_test-library.html
- Matchers: https://pub.dev/documentation/matcher/latest/
- mocktail: https://pub.dev/packages/mocktail
- Testing Riverpod: https://riverpod.dev/docs/how_to/testing
- Riverpod retry: https://riverpod.dev/docs/whats_new#retry

## Key terms

All key terms of the course, in one list: [`guides/glossary.md`](../../guides/glossary.md).

- **unit test** — a test of one function or class in plain Dart, with no
  widgets and no device.
- **widget test** — a test that builds one widget or screen in a test
  renderer, taps it and checks what it shows.
- **integration test** — a test of the whole app on a device or
  emulator (week 12).
- **arrange, act, assert** — the three steps of a test: set up, do one
  thing, check the result.
- **matcher** — the second argument of `expect`, which says what the
  value must be, such as `isNull` or `contains('x')`.
- **boundary** — the value where a rule changes, such as `max` in "from
  1 to `max`"; test the boundary and the value just past it.
- **weak test** — a test that also passes on wrong code, because it
  checks too little.
- **faulty version** — a copy of the code with one small, deliberate
  mistake, used to check that the tests fail on it.
- **mutation testing** — running the tests against many faulty versions
  to see which faults no test catches.
- **fake** — a simple, working replacement for a dependency, such as an
  in-memory repository.
- **mock** — a replacement that returns what the test tells it to and
  records how it was called (`mocktail`).
- **stub** — the instruction to a mock for what to return:
  `when(...).thenAnswer(...)`.
- **verify** — checking that a mock was called, and how often.
- **override** — a replacement for a provider in one `ProviderScope` or
  `ProviderContainer`.
- **pump** — telling the test renderer to build the next frame.
- **test-driven development (TDD)** — writing a failing test first, then
  the code that makes it pass, then improving the code.
- **red / green / refactor** — the three steps of TDD: the test fails,
  the test passes, the code is improved while the tests still pass.
- **coverage** — which lines of code ran during the tests; it does not
  show whether their results were checked.
