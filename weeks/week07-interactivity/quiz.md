# Week 7 quiz — self-check

Answer on paper, without running code and before you open the answers or
any tool. Then open each answer to check. Item 13 is marked as an
exam-style question: it has the form of the writing part of the final exam
(`syllabus/exams.md`).

**1.** Why is a single tap on a `GestureDetector` that also has
`onDoubleTap` reported with a short delay?

<details><summary>Answer</summary>
The detector must wait for the double-tap window to pass before it can
know the first tap was not the start of a double tap.
</details>

**2.** A `GestureDetector` wraps a `Container` with no colour. Taps on the
empty area do nothing. Name two fixes.

<details><summary>Answer</summary>
Give the container a colour or decoration so it paints pixels, or set
`behavior: HitTestBehavior.opaque` on the detector.
</details>

**3.** Find the error:
```dart
ListView.builder(
  itemBuilder: (context, index) => Dismissible(
    key: ValueKey(index),
    onDismissed: (_) => notes.remove(items[index].id),
    child: NoteTile(note: items[index]),
  ),
)
```

<details><summary>Answer</summary>
The key is the position, not the item. After the first item is swiped
away, the next item moves up into its position and gets the same key,
`ValueKey(0)`. Flutter matches it to the dismissed element, and in debug
mode stops with *A dismissed Dismissible widget is still part of the
tree*. Use `ValueKey(items[index].id)`.
</details>

**4.** Why use `LongPressDraggable` rather than `Draggable` inside a
scrolling list?

<details><summary>Answer</summary>
A plain `Draggable` starts a drag as soon as the finger moves, so the
list cannot scroll when the finger starts on an item (and a swipe on a
`Dismissible` around it stops working too). A `LongPressDraggable` starts
the drag only after the user holds the item, so a quick move still
scrolls the list.
</details>

**5.** What does a `TextFormField` validator return for a valid value?

<details><summary>Answer</summary>
`null`. A non-null string is the error message to display.
</details>

**6.** What is the difference between `AutovalidateMode.always` and
`AutovalidateMode.onUserInteraction`?

<details><summary>Answer</summary>
`always` validates (and shows errors) at once, also on an empty form
the user has not touched. `onUserInteraction` shows nothing until the
user changes a field. Set on a `Form`, it then validates **every** field
of the form, also the ones the user has not touched yet; set on one
`TextFormField`, it validates only that field.
</details>

**7.** An `AnimatedSwitcher` switches between two `Text` widgets but no
cross-fade is visible. Why?

<details><summary>Answer</summary>
Both children have the same type and no key, so the switcher treats them
as the same widget and only updates it. Give each a distinct `Key`.
</details>

**8.** In the scale gesture, what do `focalPointDelta` and `scale`
represent with one finger and with two?

<details><summary>Answer</summary>
One finger: `focalPointDelta` is the drag movement and `scale` stays 1.
Two fingers: `focalPointDelta` is the movement of the midpoint and
`scale` is the ratio of the current finger distance to the starting
distance.
</details>

**9.** Why does `InkWell` need a `Material` ancestor?

<details><summary>Answer</summary>
The ripple is painted on the nearest `Material` widget; without one there
is nothing to paint on and Flutter throws "No Material widget found".
</details>

**10.** How do you simulate the keyboard's "Next" action in a widget test?

<details><summary>Answer</summary>
`await tester.testTextInput.receiveAction(TextInputAction.next);`
</details>

**11.** *(Tracing.)* `PinchText` starts at size 20, with `minSize` 12 and
`maxSize` 48:

```dart
onScaleStart: (_) => _sizeAtStart = _size,
onScaleUpdate: (details) => setState(() {
  _size = (_sizeAtStart * details.scale).clamp(12.0, 48.0);
}),
```

The user pinches. The updates report `details.scale` 1.5, then 3.0. The
user lifts both fingers and starts a second pinch; its update reports
0.5. Write `_sizeAtStart` and `_size` after each of the three updates.

<details><summary>Answer</summary>

| Update | `_sizeAtStart` | `_size` |
|---|---|---|
| first pinch, scale 1.5 | 20 | 30 |
| first pinch, scale 3.0 | 20 | 48 (60 is limited to 48) |
| second pinch, scale 0.5 | 48 | 24 |

`scale` is measured from the start of each gesture, so every update
multiplies the size at the start, not the last size. Without
`_sizeAtStart` (`_size = _size * details.scale`), the size would grow
on every update while the fingers stay still.
</details>

**12.** *(Evaluate a test.)* A student wrote this test for the delete
zone of lab Task 2:

```dart
testWidgets('the delete zone works', (tester) async {
  await pumpApp(tester, initialLocation: Routes.notes);
  await addNotes(tester, ['Alpha']);
  final gesture = await tester.startGesture(
    tester.getCenter(find.text('Alpha')));
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
  await gesture.moveTo(tester.getCenter(find.text('Drop to delete')));
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
  expect(find.text('Drop to delete'), findsOneWidget);
});
```

Does it fail when the drop zone does not call `onAccept`? What would you
change?

<details><summary>Answer</summary>
No. The `expect` checks only that the zone is still on screen, which is
true whether or not the note was deleted. (With one note deleted, the
zones even disappear, because the screen shows them only while there are
notes — so the test would *fail* on correct code.) Check the result of
the drop instead: `expect(find.byType(NoteTile), findsNothing)` and
`expect(find.widgetWithText(SnackBarAction, 'Undo'), findsOneWidget)`.
Then make the zone not call `onAccept` and check that the test fails.
</details>

**13.** *(Exam-style question.)* A sign-up form has an *Age* field. The
rule: the field is required (message *Enter your age*); it must be a
whole number (message *Use digits only*); it must be from 16 to 99
(message *From 16 to 99*). Write the validator
`String? validateAge(String? value)`, and say what it returns for
`'15'`, `'16'` and `'abc'`.

<details><summary>Answer</summary>

```dart
String? validateAge(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return 'Enter your age';
  final age = int.tryParse(text);
  if (age == null) return 'Use digits only';
  if (age < 16 || age > 99) return 'From 16 to 99';
  return null;
}
```

`'15'` gives *From 16 to 99*, `'16'` gives `null` (valid), `'abc'` gives
*Use digits only*. Marking: the empty case first, `int.tryParse` (not
`int.parse`, which throws), both limits included, and `null` for a valid
value.
</details>

**14.** *(Put the lines in order.)* These lines are a widget test of a
long-press drag, mixed up. Write them in the right order.

```dart
(a) await gesture.up();
(b) await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
(c) expect(find.text('urgent'), findsOneWidget);
(d) final gesture = await tester.startGesture(start);
(e) await gesture.moveTo(target);
(f) await tester.pumpAndSettle();
(g) await tester.pump();
```

<details><summary>Answer</summary>
(d), (b), (e), (g), (a), (f), (c). Press; wait past the long-press time
so that the drag starts; move over the target; build a frame so the
target sees the dragged value; release; let the animations finish; then
check.
</details>

**15.** Why does `Dismissible` need a key, but a `Text` in a `Column`
usually does not?

<details><summary>Answer</summary>
A `Dismissible` has state (how far it has moved, whether it was
dismissed), and the items of a list can disappear, so their positions
change. A key that names the item lets Flutter keep each state with its
item. A `Text` has no state, and the children of a fixed `Column` do not
move, so matching by type and position is enough.
</details>

## Questions from earlier weeks

**16.** (From week 4) `NotesScreen` opens a note with
`context.push(Routes.noteFor(note.id))`. What does `push` return, and how
can the editor send a value back to the notes screen?

<details><summary>Answer</summary>
`push` returns a `Future` that completes when the pushed page is popped.
The editor calls `context.pop(value)`; the `Future` then completes with
that value (or with `null` when the user goes back without a value). The
notes screen gets it with `final result = await context.push<...>(...)`
and must check `context.mounted` before it uses `context` again.
</details>

**17.** (From week 2) `RoomBookingForm` creates a `FocusNode` and two
`TextEditingController`s. In which lifecycle method are they created
(fields with an initial value count as the same moment), in which are
they released, and what goes wrong if you forget to release them?

<details><summary>Answer</summary>
They are created when the `State` object is created (field
initialisers), before `initState`, which adds the listeners. They are
released in `dispose`, before `super.dispose()`. If you forget, they keep
their listeners and their memory after the screen is gone (a memory
leak).
</details>
