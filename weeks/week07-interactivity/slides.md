---
marp: true
theme: course
title: "Week 7 — Interactivity"
paginate: true
footer: "Mobile Applications Development · Week 7 · Betsegaw Lemma · AAU"
---

<!-- _class: lead -->
<!-- _paginate: false -->

# Interactivity

Gestures, drag and drop, forms, animations

Week 7 · Mobile Applications Development
B.Sc. Computer Science · Addis Ababa University

---

## Lecture topics

1. From pointer events to gestures
2. GestureDetector; moving and scaling; InkWell and InkResponse
3. Swipe to dismiss
4. Drag and drop
5. Forms and validation
6. Implicit animations
7. Testing interactions

---

<!-- _class: lead -->

# 1 · From pointer events to gestures

---

## The gesture arena

```
pointer down → move → move → up          (raw events)
        │
        ▼
 recognisers compete:  tap?  double tap?  long press?  drag?  scale?
        │
        ▼
 one wins → callback fires
```

- A `ListView` (vertical drag) and a swipe-to-delete tile (horizontal drag) compete for the same finger
- Two gestures on one area sometimes need a **delay** to be told apart

---

## GestureDetector

```dart
// lab/solution/lib/features/playground/presentation/gesture_playground_screen.dart
GestureDetector(
  onTap: () => setState(() => _taps++),
  onDoubleTap: () => setState(() => _doubleTaps++),
  onLongPress: () => setState(() => _longPresses++),
  child: Container(…),
)
```

- No appearance of its own — it listens on its child
- `onTap` + `onDoubleTap` together ⇒ single tap is confirmed after the double-tap window
- `behavior: HitTestBehavior.opaque` ⇒ also react on transparent parts

---

## Moving and scaling

```dart
// lab/solution/lib/exercises/lecture_interactions.dart
GestureDetector(
  behavior: HitTestBehavior.opaque,
  onTap: () => setState(() => _bold = !_bold),
  onDoubleTap: () => setState(() => _size = 20),
  onScaleStart: (_) => _sizeAtStart = _size,         // remember the start
  onScaleUpdate: (details) => setState(() {
    _size = (_sizeAtStart * details.scale)           // 1 with one finger
        .clamp(PinchText.minSize, PinchText.maxSize); // ratio with two
  }),
  child: /* the text */,
)
```

One recogniser for one and two fingers. Do **not** add `onPanUpdate` next to it.

---

## InkWell and InkResponse

```dart
// lab/solution/lib/features/playground/presentation/gesture_playground_screen.dart
Material(
  color: colors.surfaceContainerHighest,
  borderRadius: BorderRadius.circular(12),
  child: InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () => setState(() => _last = 'InkWell'),
    child: const SizedBox(height: 72, child: Center(child: Text('InkWell'))),
  ),
)
```

| | `InkWell` | `InkResponse` |
|---|---|---|
| ripple shape | rectangle (rounded) | circle from the touch point |
| use | list items, cards, custom buttons | icons, avatars |

Both need a **Material** ancestor. Prefer them over `GestureDetector` for anything button-like: ripple, focus, keyboard.

---

## A label for a screen reader

```dart
// lab/solution/lib/exercises/lecture_interactions.dart
Card(
  clipBehavior: Clip.antiAlias,          // the Card is a Material
  child: Semantics(
    button: true,
    label: 'Open the campus map',        // read by TalkBack / VoiceOver
    excludeSemantics: true,
    child: InkWell(
      onTap: () => setState(() => _opened++),
      child: /* an icon and a count */,
    ),
  ),
)
```

An icon-only button has no text to read. Give it a label (or a `tooltip`).

---

## Gestures on an emulator and in Chrome

| | Phone | Android emulator | Chrome |
|---|---|---|---|
| tap, long press, drag | yes | mouse | mouse |
| pinch (two fingers) | yes | hold **Ctrl** (**Cmd** on macOS) and drag | no |

- The emulator's pinch is not the same as two real fingers: check multi-touch on a **real phone**
- A widget test can send two pointers (section 6)
- **From week 8 the app runs on Android or iOS only** (drift uses `dart:ffi`)

---

<!-- _class: pause -->

## What happens?

```dart
GestureDetector(
  onTap: () => print('tap'),
  child: Container(width: 200, height: 200),   // no colour
)
```

The user taps the middle of the container.

---

<!-- _class: lead -->

# 2 · Swipe to dismiss

---

## Keys, then Dismissible

A list item that can move or disappear needs a **key that names the item** — not its position.

```dart
// lab/solution/lib/exercises/lecture_interactions.dart
Dismissible(
  key: ValueKey(errand.id),                 // the ITEM, not the index
  direction: DismissDirection.startToEnd,
  background: Container(color: colors.tertiaryContainer,
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.only(left: 24),
    child: const Icon(Icons.check)),
  onDismissed: (_) => _complete(errand),    // must remove the item
  child: tile,
)
```

---

## Every destructive swipe needs Undo

```dart
// lab/solution/lib/exercises/lecture_interactions.dart
void _complete(Errand errand) {
  final index = _errands.indexWhere((e) => e.id == errand.id);
  setState(() => _errands = [..._errands]..removeAt(index));
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text('Done: ${errand.title}'),
      action: SnackBarAction(label: 'Undo',
        onPressed: () => _restore(errand, index)),
    ));
}
```

`_restore` puts the same errand back — possible because an errand is an immutable value.

---

<!-- _class: lead -->

# 3 · Drag and drop

---

## Draggable carries a value

```dart
// lab/solution/lib/exercises/lecture_interactions.dart
LongPressDraggable<Errand>(
  data: errand,
  feedback: Material(elevation: 4, shape: const StadiumBorder(),
    child: Padding(/* … */ child: Text(errand.title))),
  childWhenDragging: const SizedBox(height: 56),
  child: tile,
)
```

- `feedback` follows the finger (in an overlay, outside the `Scaffold` ⇒ its own `Material`)
- `childWhenDragging` stays in the list
- **LongPress**Draggable inside a `ListView` — a plain `Draggable` competes with the scroll

---

## DragTarget accepts — or refuses

```dart
// lab/solution/lib/exercises/lecture_interactions.dart
DragTarget<Errand>(
  onWillAcceptWithDetails: (details) => !details.data.urgent,  // refuse some
  onAcceptWithDetails: (details) => onUrgent(details.data),
  builder: (context, candidates, rejected) {
    final text = candidates.isNotEmpty ? 'Release to mark urgent'
        : rejected.isNotEmpty ? 'Already urgent'
        : 'Drop here to mark urgent';
    return Container(/* coloured while candidates is not empty */);
  },
)
```

Typed: a `DragTarget<Errand>` ignores a `Draggable<String>`.

---

<!-- _class: pause -->

## Which text does the zone show?

The user long-presses *Pay the lab fee*, drags it over the urgent zone and releases it.

Then the user drags the same errand over the zone **again** and holds it there.

What does the zone show the first time, and the second time? What happens on the second release?

---

<!-- _class: lead -->

# 4 · Forms and validation

---

## Form + TextFormField

```dart
// lab/solution/lib/exercises/lecture_interactions.dart
Form(
  key: _formKey,
  autovalidateMode: AutovalidateMode.onUserInteraction,
  child: Column(children: [
    TextFormField(
      controller: _room,
      decoration: const InputDecoration(labelText: 'Room'),
      textInputAction: TextInputAction.next,
      validator: RoomBookingForm.validateRoom,
      onFieldSubmitted: (_) => _peopleFocus.requestFocus(),
    ),
    TextFormField(controller: _people, focusNode: _peopleFocus,
      decoration: const InputDecoration(labelText: 'People'),
      validator: RoomBookingForm.validatePeople),
    …
  ]),
)
```

---

## Validators

```dart
// lab/solution/lib/exercises/lecture_interactions.dart
static String? validatePeople(String? value) {
  final people = int.tryParse(value?.trim() ?? '');
  if (people == null) return 'Enter a number';
  if (people < 1 || people > maxPeople) return 'From 1 to $maxPeople';
  return null;                                    // null = valid
}

void _book() {
  if (!_formKey.currentState!.validate()) return; // runs every validator
  setState(() => _booked = true);
}
```

`onUserInteraction` on the `Form`: no messages on first open; after the user changes **any** field, **every** field is validated.

---

## Disable Book until valid; move focus

```dart
// lab/solution/lib/exercises/lecture_interactions.dart
_room.addListener(_check);                // in initState
_people.addListener(_check);

void _check() {
  final ok = RoomBookingForm.validateRoom(_room.text) == null &&
      RoomBookingForm.validatePeople(_people.text) == null;
  if (ok != _canBook || _booked) setState(() { _canBook = ok; _booked = false; });
}

FilledButton(onPressed: _canBook ? _book : null, child: const Text('Book'))
```

Dispose `FocusNode`s like controllers.

---

<!-- _class: pause -->

## What does the form show?

The booking form has just opened. The user types `b12` in *Room* and has not touched *People*.

Which messages appear, and under which fields? Is *Book* enabled?

---

<!-- _class: lead -->

# 5 · Implicit animations

---

## Give it the new value; it animates

```dart
// lab/solution/lib/exercises/lecture_interactions.dart
AnimatedContainer(
  duration: const Duration(milliseconds: 400),
  curve: Curves.easeOut,
  decoration: BoxDecoration(border: Border(
    left: BorderSide(color: colors.error, width: errand.urgent ? 8 : 0))),
  child: ListTile(…),
)

AnimatedOpacity(                      // invisible at 0, but still takes space
  opacity: _booked ? 1 : 0,
  duration: const Duration(milliseconds: 300),
  child: const Text('Booked'),
)
```

| Widget | Animates |
|---|---|
| `AnimatedContainer` | size, colour, padding, decoration |
| `AnimatedOpacity` / `AnimatedPadding` / `AnimatedPositioned` | one property |
| `AnimatedSwitcher` | cross-fade when the child's **type or key** changes |
| `AnimatedSize` | a child that changes size |
| `TweenAnimationBuilder` | any value |

---

## A coloured box hides the ink

- A `ListTile` paints its splash on the nearest **`Material`** above it
- A coloured box between them hides the splash — Flutter reports it in debug mode
- Fix: a transparent `Material` between the box and the tile (`NoteTile` in Campus Companion already has one)

---

## AnimatedSwitcher needs keys

```dart
// lab/solution/lib/features/notes/presentation/notes_screen.dart
AnimatedSwitcher(
  duration: const Duration(milliseconds: 250),
  child: notes.isEmpty
      ? const Center(key: ValueKey('empty'), child: Text('No notes yet. Tap + to add one.'))
      : ListView.builder(key: const ValueKey('list'), …),
)
```

Without keys, two `Center`s with different text are "the same widget" ⇒ no animation.

Explicit animations (`AnimationController`) — week 14.

---

<!-- _class: lead -->

# 6 · Testing interactions

---

## Test first: describe the finger

```dart
// lab/solution/test/exercises/lecture_interactions_test.dart
final start = tester.getCenter(find.text('Print the lab report'));
final target = tester.getCenter(find.text('Drop here to mark urgent'));
final gesture = await tester.startGesture(start);                // press
await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
await gesture.moveTo(target);                                    // move
await tester.pump();
await gesture.up();                                              // release
await tester.pumpAndSettle();
expect(find.text('urgent'), findsOneWidget);
```

- Write it **before** the code; run it; read which `expect` fails
- Break the code on purpose (no `onAccept…`): the test must fail again
- `tester.drag` for a swipe; a pinch = two `startGesture`s with different `pointer:` numbers

---

## Forms in tests

```dart
// lab/solution/test/features/notes/note_editor_form_test.dart
IconButton saveButton(WidgetTester tester) => tester.widget<IconButton>(
  find.ancestor(of: find.byIcon(Icons.check), matching: find.byType(IconButton)));

expect(saveButton(tester).onPressed, isNull);          // disabled
await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Plan');
await tester.pump();
expect(saveButton(tester).onPressed, isNotNull);       // enabled

await tester.testTextInput.receiveAction(TextInputAction.next);   // keyboard "Next"
```

---

## Lab topics

1. `Dismissible` swipe-to-delete with an Undo snackbar (`restore`); predict what a position key does
2. Drop zones, **test first**: your test fails, then `LongPressDraggable` and two `DragTarget`s
3. Validated note editor: `Form`, validators, disabled Save, focus
4. `AnimatedContainer` on pinned tiles; `AnimatedSwitcher` for the empty state
5. Gesture playground: move and scale; a reset button with `InkWell`, a label and `AnimatedOpacity`
6. Your own design: a star rating
7. Extra task: reorder with `ReorderableListView`

One TA checkpoint (Checkpoint A, after Task 6): the TAs also hold the Milestone 1 oral checks.

---

## Before the next lecture

- **Mid exam** next week — covers weeks 1–8, multiple choice, on paper
  (blueprint and sample questions: `syllabus/exams.md`)
- From week 8 the app runs on **Android or iOS only** — check that your emulator or phone works now
- Read *Store key-value data on disk* and the `drift` *Getting started* page
  (docs.flutter.dev/cookbook/persistence · drift.simonbinder.eu)

---

<!-- _class: lead -->
<!-- _paginate: false -->

# Questions?

Notes, lab and quiz: github.com/betsegawlemma/mobile-application-development-course
