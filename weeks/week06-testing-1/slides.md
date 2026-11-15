---
marp: true
theme: course
title: "Week 6 — Testing I: unit and widget tests"
paginate: true
footer: "Mobile Applications Development · Week 6 · Betsegaw Lemma · AAU"
---

<!-- _class: lead -->
<!-- _paginate: false -->

# Testing I: unit and widget tests

Week 6 · Mobile Applications Development
B.Sc. Computer Science · Addis Ababa University

---

## Lecture topics

1. Why test, and at which level
2. Unit tests: `test`, `group`, matchers
3. Widget tests: `WidgetTester`, finders, pumping
4. Fakes and mocks with `mocktail`
5. Testing Riverpod: `ProviderContainer`, overrides, retry
6. Test-driven development, faulty versions and coverage

---

<!-- _class: lead -->

# 1 · Why test, and at which level

---

## Why

- Without tests, every change can break something that nobody notices until a user does
- Tests let you change code with confidence
- Tests improve design: code that is easy to test has clear boundaries
- Employers ask about it in interviews; reviewers refuse pull requests without it

---

## The testing pyramid

```
        ┌──────────────────┐
        │   Integration    │  few · slow · whole app on a device (week 12)
        ├──────────────────┤
        │      Widget      │  some · fast · one widget or screen
        ├──────────────────┤
        │       Unit       │  many · very fast · models, notifiers, providers
        └──────────────────┘
```

Push logic **down**: if a behaviour can be a unit test, do not test it through widgets.

---

## A good test

- **One behaviour**, named as a sentence
- **Arrange, act, assert**
- **Deterministic**: no real time, no network, fresh objects in `setUp`
- **Readable failure**: the message says what went wrong

```dart
// lab/starter/test/exercises/lecture_archive_test.dart
test('archive unpins a pinned memo', () {
  final memo = memos.add('Buy a notebook');                    // arrange
  memos.togglePinned(memo.id);

  memos.archive(memo.id);                                       // act

  expect(container.read(memosProvider).single.isPinned, isFalse); // assert
});
```

---

<!-- _class: lead -->

# 2 · Unit tests

---

## test, group, expect

Rule: `badgeText(count)` is empty for 0 or less, the count from 1 to `max`, and `max+` above `max`.

```dart
// lab/starter/test/exercises/lecture_testing_test.dart
group('badgeText', () {
  test('is empty when there is nothing to show', () {
    expect(badgeText(0), '');
  });

  test('is the count when the count is exactly max', () {
    expect(badgeText(99), '99');
  });

  test('is max followed by + when the count is one more than max', () {
    expect(badgeText(100), '99+');
  });
});
```

Domain code is the easiest to test: no dependencies.

---

## Choosing the cases

A test can only find a mistake in a case it tries.

- **One case for each part of the rule** — empty, the count, `max+`
- **The boundary, exactly** — `max` and `max + 1`
- **Special inputs** — 0, an empty string, a negative number
- **The exact result** — `'99+'`, not `isNotEmpty`

---

## Matchers you will use

| Matcher | Checks |
|---|---|
| `equals(x)` / plain value | equality |
| `isTrue`, `isNull`, `isEmpty`, `isNotNull` | state |
| `isA<T>()` | type |
| `contains(x)`, `hasLength(n)` | collections and strings |
| `closeTo(v, delta)` | doubles |
| `throwsA(isA<E>())`, `throwsArgumentError` | exceptions |
| `isNot(m)` | negation |

Asynchronous: `await` in the body, `expectLater(future, throwsException)`.

---

<!-- _class: lead -->

# 3 · Widget tests

---

## A widget test

```dart
// lab/starter/test/exercises/lecture_testing_test.dart
testWidgets('shows a spinner, then the quote', (tester) async {
  when(() => repo.today()).thenAnswer((_) async => 'Test early.');

  await tester.pumpWidget(page());
  expect(find.byType(CircularProgressIndicator), findsOneWidget);

  await tester.pumpAndSettle();
  expect(find.text('Test early.'), findsOneWidget);
});
```

Headless renderer, fake clock, real widgets.

---

## Pumping

| Call | Effect |
|---|---|
| `pumpWidget(w)` | build the tree |
| `pump()` | one frame — after `setState`, taps, text entry |
| `pump(Duration)` | advance **fake** time, then one frame |
| `pumpAndSettle()` | frames until nothing is scheduled — after navigation |

`pumpAndSettle` throws if an animation never stops (an endless spinner) → use `pump(duration)`.

---

## Finders and interactions

```dart
find.text('Save')                         find.byType(TextField)
find.byIcon(Icons.add)                    find.byTooltip('Pin')
find.widgetWithText(TextField, 'Title')   find.byKey(const Key('save'))

await tester.tap(find.text('Save'));
await tester.enterText(find.byType(TextField), 'Hana');
await tester.drag(find.byType(ListTile), const Offset(-300, 0));
await tester.pump();     // always, afterwards
```

`findsOneWidget` · `findsNothing` · `findsWidgets` · `findsNWidgets(n)`

Prefer what the user sees (text, icons, tooltips); keys when text is ambiguous.

---

<!-- _class: pause -->

## Why does this fail?

```dart
// QuotePage has loaded its quote.
await tester.tap(find.byTooltip('Save'));
expect(find.text('Quote saved'), findsOneWidget);
```

---

<!-- _class: lead -->

# 4 · Fakes and mocks

---

## Replace what you cannot control

The event detail screen depends on a repository that will call the **network** (week 9).

Tests must not: slow, sometimes pass and sometimes fail, need internet.

| | Fake | Mock |
|---|---|---|
| what | a working, simplified implementation | records calls, returns what you say |
| example | `FakeEventsRepository` (helpers.dart) | `MockEventsRepository` (mocktail) |
| use when | realistic behaviour across many tests | one specific answer, or verify a call |

Both are possible only because the screen depends on the **interface**.

---

## A fake, written by hand

```dart
// lab/starter/test/exercises/lecture_testing_test.dart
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
```

---

## Using the fake in a test

```dart
// lab/starter/test/exercises/lecture_testing_test.dart
final fake = FakeQuoteRepository(['First.', 'Second.']);
final container = ProviderContainer.test(
  overrides: [quoteRepositoryProvider.overrideWithValue(fake)],
);

expect(await container.read(quoteProvider.future), 'First.');
container.invalidate(quoteProvider);
expect(await container.read(quoteProvider.future), 'Second.');
expect(fake.calls, 2);
```

The test reads the fake's state: no `when`, no `verify`.

---

## mocktail

```dart
// lab/starter/test/exercises/lecture_testing_test.dart
class MockQuoteRepository extends Mock implements QuoteRepository {}

when(() => repo.today()).thenAnswer((_) async => 'Test early.'); // stub

final quote = await container.read(quoteProvider.future);

expect(quote, 'Test early.');
verify(() => repo.today()).called(1);                             // verify
```

- `thenReturn` (sync) · `thenAnswer((_) async => …)` (async) · `thenThrow`
- `any()` matches any argument · `verifyNever(…)`
- Async failure: `thenAnswer((_) async => throw Exception('offline'))` — a **failed future**, like real network code

---

<!-- _class: lead -->

# 5 · Testing Riverpod

---

## Notifiers without widgets

```dart
// lab/starter/test/exercises/lecture_archive_test.dart
setUp(() {
  container = ProviderContainer.test();       // disposed automatically
  memos = container.read(memosProvider.notifier);
});

test('archive stores the given time as archivedAt', () {
  final memo = memos.add('Buy a notebook');

  memos.archive(memo.id, now: DateTime(2026, 3, 1));

  final archived = container.read(memosProvider).single;
  expect(archived.archivedAt, DateTime(2026, 3, 1));
  expect(archived.isArchived, isTrue);
});
```

---

## Async providers and overrides

```dart
// lab/starter/test/exercises/lecture_testing_test.dart
container = ProviderContainer.test(
  overrides: [quoteRepositoryProvider.overrideWithValue(repo)],
  retry: (retryCount, error) => null,
);

when(() => repo.today())
    .thenAnswer((_) async => throw Exception('offline'));

final sub = container.listen(quoteProvider, (_, _) {}); // keep alive
await expectLater(container.read(quoteProvider.future), throwsException);

expect(container.read(quoteProvider), isA<AsyncError<String>>());
sub.close();
```

`container.invalidate(provider)` drops the cached value.

---

## Automatic retry

Riverpod 3 **retries a failing provider** with increasing delays.

- In the app: a short network problem recovers on its own
- In a test: a failing mock is retried again and again — the test never finishes

```dart
ProviderContainer.test(retry: (retryCount, error) => null)
ProviderScope(retry: (retryCount, error) => null, child: …)
```

Turn it off in tests.

---

<!-- _class: pause -->

## Which test level?

1. `Note.preview` cuts at 80 characters
2. Tapping *Pin* changes the icon
3. Sorted notes put pinned first
4. Sign in, create a note, restart, note still there

---

<!-- _class: lead -->

# 6 · TDD, faulty versions and coverage

---

## Test-driven development

1. **Red** — write the test; it fails (here: does not compile)
2. **Green** — the smallest code that passes
3. **Refactor** — improve the code; the test protects you

```dart
// lab/starter/lib/exercises/lecture_archive.dart — written after its tests
bool archive(String id, {DateTime? now}) {
  if (!state.any((m) => m.id == id)) return false;
  _replace(
    id,
    (m) => m.copyWith(isPinned: false, archivedAt: now ?? DateTime.now()),
  );
  return true;
}
```

Decide what "correct" means **before** writing the code.

---

## Do your tests find mistakes?

A test that checks nothing also passes.

1. Make a copy of the code with **one deliberate fault** (`<` for `<=`)
2. Run the tests
3. At least one must **fail** — otherwise the fault survives: add a test

This is **mutation testing**. In the lab: `tool/check_faults.sh`.

Use the same check on tests from **an assistant**: passing tests and a confident explanation are not evidence.

---

<!-- _class: pause -->

## Which fault survives?

```dart
// The badgeText tests, but only these three:
expect(badgeText(0), '');
expect(badgeText(7), '7');
expect(badgeText(250), '99+');
```

Fault: `if (count < max)` instead of `if (count <= max)`.

Which test fails? What test is missing?

---

## Coverage

```bash
flutter test --coverage        # → coverage/lcov.info
tool/coverage.sh               # filters generated files, prints a summary
```

- Coverage = which lines **ran**, not which lines were **checked**
- 100 % coverage with weak assertions can still miss faults
- Use it to find untested branches: an `else` that never ran, an error state no test reached
- The course figure: line coverage of **at least 60 % in the project** (final rubric)

---

## Lab topics

1. Tests for `Note` from a rule; check them against faulty versions
2. Test first: `Notes.duplicate`
3. Check an assistant's tests (saved answer)
4. Provider tests with a `mocktail` mock, including errors and caching
5. Widget tests for `EventDetailScreen`: loading, data, not found, error, snackbar
6. Coverage report; find and test an untested branch
7. Extra task: the drawer shows the overridden profile name

Checkpoint A after task 2 (with a new requirement, test first), Checkpoint B after task 6, then an exit task on paper. **Milestone 1 is due at the end of the week.**

---

## Before the next lecture

- Read *Gestures* and *Forms* in the Flutter cookbook
  (docs.flutter.dev/cookbook/gestures · docs.flutter.dev/cookbook/forms)
- Tag `m1` in your project repository

---

<!-- _class: lead -->
<!-- _paginate: false -->

# Questions?

Notes, lab and quiz: github.com/betsegawlemma/mobile-application-development-course
