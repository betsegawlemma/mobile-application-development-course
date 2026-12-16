# Week 6 quiz — self-check

Answer on paper, without running code and before you open the answers or
any tool. Then open each answer to check. Item 11 is marked as an
exam-style question: it has the form of Part E of the final exam
(`syllabus/exams.md`).

**1.** For each behaviour, which test level fits best: (a) a date
formatter, (b) a button that opens a dialog, (c) sign-in then create a
note then restart the app?

<details><summary>Answer</summary>
(a) unit, (b) widget, (c) integration.
</details>

**2.** What is the difference between `pump()` and `pumpAndSettle()`, and
when does the second one throw?

<details><summary>Answer</summary>
`pump()` renders one frame (optionally after advancing fake time);
`pumpAndSettle()` keeps rendering until no frames are scheduled. It throws
when animations never stop, for example an endless progress indicator.
</details>

**3.** Find the error:
```dart
await tester.enterText(find.byType(TextField), 'Hana');
await tester.tap(find.text('Save'));
expect(find.text('Hana'), findsOneWidget);
```

<details><summary>Answer</summary>
No `pump()` (or `pumpAndSettle()`) after the tap, so the result of saving
has not been rendered when the expectation runs.
</details>

**4.** What is the difference between a fake and a mock?

<details><summary>Answer</summary>
A fake is a working, simplified implementation (returns canned data
instantly). A mock records calls and returns what the test configures, and
can verify that calls happened.
</details>

**5.** How do you make a mocktail mock's asynchronous method fail in the
same way real network code fails?

<details><summary>Answer</summary>
`when(() => repo.fetchAll()).thenAnswer((_) async => throw
Exception('offline'));` — a failed future, not a synchronous throw.
</details>

**6.** Why does a test of a failing provider never finish unless you
pass `retry: (retryCount, error) => null`?

<details><summary>Answer</summary>
Riverpod 3 automatically retries failing providers with increasing
delays; with a mock that always fails, the provider keeps retrying and
stays in the loading state, so its future does not complete and the test
stops only at its timeout.
</details>

**7.** Find the weak test. It is meant to check `Memos.archive` from the
lecture.

```dart
test('archive works', () {
  final memo = memos.add('Buy a notebook');
  memos.archive(memo.id);
  expect(container.read(memosProvider), isNotEmpty);
});
```

Name two wrong versions of `archive` that this test would not detect, and
write the `expect` lines that would detect them.

<details><summary>Answer</summary>
The test only checks that the list is not empty, which is true before
`archive` runs. It passes when `archive` does nothing at all, when it
archives every memo, or when it forgets to unpin. Lines that detect them
(with `now: DateTime(2026, 3, 1)` passed to `archive`):

```dart
final archived = container.read(memosProvider).single;
expect(archived.archivedAt, DateTime(2026, 3, 1));   // does nothing
expect(archived.isPinned, isFalse);                  // forgets to unpin
```

To detect "archives every memo", add a second memo and expect that it is
unchanged. One wrong version it *does* detect: an `archive` that removes
the memo.
</details>

**8.** In TDD, what does "red" mean, and why is a test that does not
compile still a valid red?

<details><summary>Answer</summary>
Red means the test fails before the code exists. A compile error is a
failure of the same kind: the behaviour is specified and not yet
implemented.
</details>

**9.** A file shows 100 % line coverage. Name one way its tests could
still be weak.

<details><summary>Answer</summary>
The tests execute every line but assert little or nothing (for example,
they only check that no exception was thrown), so wrong results would not
be detected.
</details>

**10.** Why is it a mistake to mock `Notes` (the notifier) when testing
`NotesScreen`?

<details><summary>Answer</summary>
The notifier is code you own and want tested together with the screen;
mocking it hides real bugs. Mock at boundaries (repositories, network,
platform plugins) and use real notifiers in a `ProviderContainer`.
</details>

**11.** *(Exam-style question.)* A cinema app has this function and rule:

> `ticketPrice(age)` is 0 for children under 6, 20 birr from age 6 to
> 17, and 50 birr from age 18.

```dart
int ticketPrice(int age) { /* ... */ }
```

Write **two** `test` cases with `expect`. Choose cases that would catch
two *different* mistakes, and say in one line which mistake each one
catches.

<details><summary>Answer</summary>
For example:

```dart
test('a 6-year-old pays the child price', () {
  expect(ticketPrice(6), 20);   // catches `age <= 6` as the price-0 rule
});

test('an 18-year-old pays the full price', () {
  expect(ticketPrice(18), 50);  // catches `age <= 18` for the child price
});
```

Good answers test at the boundaries (5/6 and 17/18) with exact values.
`ticketPrice(10)` is 20 and `ticketPrice(40)` is 50 are correct tests,
but they catch only bigger mistakes, such as wrong prices.
</details>

**12.** Trace. These four tests check `badgeText` from the lecture
(`max` is 99):

```dart
T1: expect(badgeText(0), '');
T2: expect(badgeText(7), '7');
T3: expect(badgeText(99), '99');
T4: expect(badgeText(100), '99+');
```

Each faulty version below has one change. For each one, which tests
fail?

- F1: `if (count < 0) return '';`
- F2: `if (count < max) return '$count';`
- F3: `return '$count+';` (last line)

<details><summary>Answer</summary>
F1: only T1 (0 now gives `'0'`). F2: only T3 (99 now gives `'99+'`). F3:
only T4 (100 now gives `'100+'`). T2 catches none of them: a case in the
middle of a range rarely finds a mistake at its edge.
</details>

**13.** Put these lines in order to make a widget test for the error
state of `QuotePage`. One line is not needed.

```dart
await tester.pumpAndSettle();
expect(find.textContaining('No quote today'), findsOneWidget);
});
testWidgets('shows a message when the repository fails', (tester) async {
await tester.pumpWidget(page());
when(() => repo.today()).thenAnswer((_) async => 'Test early.');
when(() => repo.today()).thenAnswer((_) async => throw Exception('offline'));
```

<details><summary>Answer</summary>

```dart
testWidgets('shows a message when the repository fails', (tester) async {
  when(() => repo.today()).thenAnswer((_) async => throw Exception('offline'));
  await tester.pumpWidget(page());
  await tester.pumpAndSettle();
  expect(find.textContaining('No quote today'), findsOneWidget);
});
```

The line that returns `'Test early.'` is not needed. The stub comes
before `pumpWidget`, because the page asks for the quote as soon as it is
built. The test is in `test/exercises/lecture_testing_test.dart`.
</details>

## Questions from earlier weeks

**14.** (From week 3) A widget test fails with *A RenderFlex overflowed
by 42 pixels on the right*. The screen has a `Row` with an icon and a
long `Text`. What does the message mean, and which widget would you wrap
the `Text` in to fix it?

<details><summary>Answer</summary>
The children of the `Row` together are 42 pixels wider than the space the
`Row` has. Wrap the `Text` in `Expanded` (or `Flexible`) so that it gets
only the remaining width, and give it `overflow: TextOverflow.ellipsis`
(or let it wrap onto more lines).
</details>

**15.** (From week 2) `fetchById` returns `Future<Event?>`. Find the
error, and write the corrected lines inside an `async` function:

```dart
final event = repo.fetchById('e1');
print(event.title);
```

<details><summary>Answer</summary>
`event` is a `Future<Event?>`, not an `Event`, so `event.title` does not
compile: `await` is missing. Also, the event may be `null`.

```dart
final event = await repo.fetchById('e1');
print(event?.title);
```
</details>
