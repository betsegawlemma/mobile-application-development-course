# Week 7 — Interactivity: gestures, drag and drop, forms, animations

**Outline chapter:** 6 (Applying interactivity: GestureDetector basics,
Draggable and DragTarget, GestureDetector for moving and scaling, InkWell
and InkResponse). Added: forms and validation, implicit animations.
**Slides:** https://betsegawlemma.github.io/mobile-application-development-course/week07/
**Lab:** [lab/README.md](lab/README.md) · **Quiz:** [quiz.md](quiz.md)

## Learning outcomes

By the end of this week you can:

1. **Explain** how Flutter turns pointer events into gestures and why two
   gestures on the same area need disambiguation.
2. **Use** `GestureDetector`, `InkWell`/`InkResponse`, `Dismissible`,
   `Draggable`/`DragTarget` and the scale gesture for moving and resizing,
   and **explain** why an item in a list that can change needs a key that
   identifies the item, not its position.
3. **Build** a validated `Form` with `TextFormField`, validators, focus
   control and a submit button that is enabled only when valid.
4. **Animate** state changes with implicit animation widgets
   (`AnimatedContainer`, `AnimatedSwitcher`, `AnimatedOpacity`).
5. **Write** a widget test for a gesture before the code that makes it
   pass, and **test** forms with `WidgetTester`.

## Before the lecture

- Read *Taps, drags and other gestures*:
  https://docs.flutter.dev/ui/interactivity/gestures
- Read *Build a form with validation*:
  https://docs.flutter.dev/cookbook/forms/validation
- Read *Implicit animations*:
  https://docs.flutter.dev/ui/animations/implicit-animations

The lecture example for this week is one small app,
`lab/solution/lib/exercises/lecture_interactions.dart` (also in the
starter): a list of errands, a room booking form, a card with a ripple
and a text that grows with a pinch. The lab asks for similar things in
Campus Companion, but not the same ones.

---

## 1. From pointer events to gestures

### Why this matters
A phone has no mouse: everything is a touch. Flutter receives raw
pointer events (down, move, up) and a layer of **gesture recognisers**
turns them into taps, double taps, long presses, drags and scales. When
several recognisers want the same pointer — a `ListView` that scrolls and
a tile that can be swiped — they compete in the **gesture arena** and one
wins. Knowing this explains most "my gesture does not fire" problems.

### GestureDetector
`GestureDetector` has no appearance of its own; it attaches recognisers to
its child.

```dart
// weeks/week07-interactivity/lab/solution/lib/features/playground/presentation/gesture_playground_screen.dart
return GestureDetector(
  onTap: () => setState(() => _taps++),
  onDoubleTap: () => setState(() => _doubleTaps++),
  onLongPress: () => setState(() => _longPresses++),
  child: Container(/* ... */),
);
```

- With both `onTap` and `onDoubleTap` set, a single tap is reported only
  after the double-tap window has passed — the detector has to wait to
  know which one it was.
- `behavior: HitTestBehavior.opaque` makes the detector respond to touches
  on transparent parts of its child (by default only painted pixels
  count).
- Callbacks: `onTap`, `onDoubleTap`, `onLongPress`, `onPanUpdate`
  (one-finger drag), `onScaleStart/Update/End` (drag and pinch), and the
  `Down`/`Up`/`Cancel` variants.

### Moving and scaling
The scale gesture covers one and two fingers. With one pointer, `scale`
stays `1` and `focalPointDelta` is the drag; with two, `scale` is the
ratio between the fingers' current and starting distance. `scale` is
measured from the start of the gesture, so remember the value at the
start.

```dart
// weeks/week07-interactivity/lab/solution/lib/exercises/lecture_interactions.dart
GestureDetector(
  behavior: HitTestBehavior.opaque,
  onTap: () => setState(() => _bold = !_bold),
  onDoubleTap: () => setState(() => _size = 20),
  onScaleStart: (_) => _sizeAtStart = _size,
  onScaleUpdate: (details) => setState(() {
    _size = (_sizeAtStart * details.scale).clamp(
      PinchText.minSize,
      PinchText.maxSize,
    );
  }),
  child: /* the text */,
)
```

Do not combine `onPanUpdate` with `onScaleUpdate` on one detector — they
compete for the same pointer and the scale recogniser handles both cases.

### InkWell and InkResponse
Material widgets show a ripple when touched. `InkWell` clips the ripple
to a rectangle (rounded with `borderRadius`); `InkResponse` grows a
circle from the touch point. Both need a `Material` ancestor to paint
on — inside a `Card`, `ListTile` or `Scaffold` body that is already true.

```dart
// weeks/week07-interactivity/lab/solution/lib/features/playground/presentation/gesture_playground_screen.dart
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

Prefer `InkWell` over `GestureDetector` for anything that looks like a
button: users expect the ripple, and it handles focus and keyboard
activation for accessibility.

A screen reader (TalkBack on Android, VoiceOver on iOS) reads the text
inside a button. A button that shows only an icon has no text, so give
it a label with `Semantics`:

```dart
// weeks/week07-interactivity/lab/solution/lib/exercises/lecture_interactions.dart
Card(
  clipBehavior: Clip.antiAlias, // the Card is a Material
  child: Semantics(
    button: true,
    label: 'Open the campus map',
    excludeSemantics: true,
    child: InkWell(
      onTap: () => setState(() => _opened++),
      child: /* an icon and a count */,
    ),
  ),
)
```

### Gestures on an emulator and in Chrome
- **Phone:** all gestures work as the user will do them.
- **Android emulator:** a mouse click is a tap and a mouse drag is a
  one-finger drag. For a pinch, hold **Ctrl** (**Command** on macOS)
  and drag: the emulator shows two touch points that move towards or
  away from each other.
- **Chrome:** a mouse is one pointer, so there is no pinch.

The emulator's pinch is not the same as two real fingers. Check
multi-touch gestures on a real phone before you trust them. A widget test
can send two pointers (section 6).

### Try it
In the lecture example, open the *Pinch* tab. A tap makes the text bold
and a double tap resets its size. Tap the text twice quickly. Does it
turn bold? Write your answer first, then try it.

---

## 2. Swipe to dismiss

### Keys
You need keys as soon as items in a list can move or disappear. Week 2
showed the rule: when the parent rebuilds, an element keeps its `State`
if the new widget has the same type at the same position. When a list
of stateful widgets is reordered or an item is removed, the positions
change, so Flutter matches each `State` to the wrong item unless you give
each widget a `Key`. `ValueKey(item.id)` tells the element tree which
state belongs to which item. A key must identify the item, not its
position in the list.

Keys appear three times this week: `Dismissible` requires one,
`ReorderableListView` requires one on every item, and `AnimatedSwitcher`
uses them to tell two children of the same type apart (section 5).

### Dismissible

```dart
// weeks/week07-interactivity/lab/solution/lib/exercises/lecture_interactions.dart
Dismissible(
  key: ValueKey(errand.id),             // the errand, not its position
  direction: DismissDirection.startToEnd,
  background: Container(
    color: colors.tertiaryContainer,
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.only(left: 24),
    child: const Icon(Icons.check),
  ),
  onDismissed: (_) => _complete(errand), // removes it from the list
  child: /* the tile */,
)
```

- The **key must identify the item**, not its position — the rule from
  "Keys" above. Lab Task 1 shows you what goes wrong with a position.
- In `onDismissed` you must remove the item from the data, or Flutter
  throws ("A dismissed Dismissible widget is still part of the tree").
- Destructive swipes need an **Undo**: show a `SnackBar` with an action
  that puts the item back.

```dart
// weeks/week07-interactivity/lab/solution/lib/exercises/lecture_interactions.dart
void _complete(Errand errand) {
  final index = _errands.indexWhere((e) => e.id == errand.id);
  setState(() => _errands = [..._errands]..removeAt(index));
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('Done: ${errand.title}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => _restore(errand, index),
        ),
      ),
    );
}
```

`_restore` puts the same errand back at its old place, unless it is
already there. This is possible because an errand is an immutable value.

---

## 3. Drag and drop

Two widgets: a **`Draggable<T>`** carries a value of type `T`; a
**`DragTarget<T>`** accepts it.

```dart
// weeks/week07-interactivity/lab/solution/lib/exercises/lecture_interactions.dart
LongPressDraggable<Errand>(
  data: errand,
  feedback: Material(
    elevation: 4,
    shape: const StadiumBorder(),
    child: Padding(/* ... */ child: Text(errand.title)),
  ),
  childWhenDragging: const SizedBox(height: 56),
  child: tile,
)
```

- `feedback` follows the finger; `childWhenDragging` stays in the list.
  `feedback` is shown in an overlay above the app, outside the
  `Scaffold`, so give it its own `Material` for the elevation and the
  shape.
- `LongPressDraggable` starts after a long press, which is what you want
  inside a scrolling list. A plain `Draggable` starts at once and
  competes with the `ListView` for the same finger.

```dart
// weeks/week07-interactivity/lab/solution/lib/exercises/lecture_interactions.dart
DragTarget<Errand>(
  onWillAcceptWithDetails: (details) => !details.data.urgent,
  onAcceptWithDetails: (details) => onUrgent(details.data),
  builder: (context, candidates, rejected) {
    final text = candidates.isNotEmpty
        ? 'Release to mark urgent'
        : rejected.isNotEmpty
        ? 'Already urgent'
        : 'Drop here to mark urgent';
    return Container(/* coloured while candidates is not empty */);
  },
)
```

`builder` runs with the values currently over the target: `candidates`
will be accepted, `rejected` were refused by `onWillAcceptWithDetails`.
Use them to show the user what a drop will do. The target is typed: a
`DragTarget<Errand>` ignores a `Draggable<String>`.

### Try it
Run the lecture example and drag an errand onto the zone twice. What
does the zone show the second time, and why?

---

## 4. Forms and validation

### Why this matters
Every app collects input, and every input can be wrong. A `Form`
groups `TextFormField`s so that one call validates all of them and
shows messages under the fields that failed.

```dart
// weeks/week07-interactivity/lab/solution/lib/exercises/lecture_interactions.dart
Form(
  key: _formKey,
  autovalidateMode: AutovalidateMode.onUserInteraction,
  child: Column(
    children: [
      TextFormField(
        controller: _room,
        decoration: const InputDecoration(labelText: 'Room'),
        textInputAction: TextInputAction.next,
        validator: RoomBookingForm.validateRoom,
        onFieldSubmitted: (_) => _peopleFocus.requestFocus(),
      ),
      TextFormField(
        controller: _people,
        focusNode: _peopleFocus,
        decoration: const InputDecoration(labelText: 'People'),
        keyboardType: TextInputType.number,
        validator: RoomBookingForm.validatePeople,
      ),
      FilledButton(
        onPressed: _canBook ? _book : null, // null: disabled
        child: const Text('Book'),
      ),
      // ...
    ],
  ),
)
```

- A **validator** returns an error message, or `null` when the value is
  valid:
  ```dart
  // weeks/week07-interactivity/lab/solution/lib/exercises/lecture_interactions.dart
  static String? validatePeople(String? value) {
    final people = int.tryParse(value?.trim() ?? '');
    if (people == null) return 'Enter a number';
    if (people < 1 || people > maxPeople) return 'From 1 to $maxPeople';
    return null;
  }
  ```
- `_formKey.currentState!.validate()` runs every validator, shows the
  messages and returns whether all passed. Call it in the submit handler.
- `AutovalidateMode.onUserInteraction` on the `Form` shows no messages
  when the form opens. As soon as the user changes **any** field, the
  form validates **every** field. To validate each field on its own, set
  `autovalidateMode` on the `TextFormField` instead.
- **Focus**: `textInputAction: TextInputAction.next` changes the
  keyboard's Enter key; `onFieldSubmitted` moves focus with a `FocusNode`.
  Dispose focus nodes like controllers.
- **Disable the submit button until valid.** Listen to the controllers,
  run the validators, `setState` when the result changes; pass `null` to
  `onPressed` while the form is not valid.

> **Optional / Advanced.** For large forms consider keeping form state
> in a Riverpod notifier (a `FormState`-like model with `freezed`) so it
> survives navigation and can be unit-tested; or the `reactive_forms`
> package.

---

## 5. Implicit animations

An implicitly animated widget animates on its own whenever one of its
properties changes. You give it the new value and a duration.

```dart
// weeks/week07-interactivity/lab/solution/lib/exercises/lecture_interactions.dart
AnimatedContainer(
  duration: const Duration(milliseconds: 400),
  curve: Curves.easeOut,
  decoration: BoxDecoration(
    border: Border(
      left: BorderSide(color: colors.error, width: errand.urgent ? 8 : 0),
    ),
  ),
  child: ListTile(/* ... */),
)
```

`AnimatedOpacity` fades its child in or out. At opacity 0 the child is
invisible, but it still takes its space in the layout.

```dart
// weeks/week07-interactivity/lab/solution/lib/exercises/lecture_interactions.dart
AnimatedOpacity(
  opacity: _booked ? 1 : 0,
  duration: const Duration(milliseconds: 300),
  child: const Text('Booked', textAlign: TextAlign.center),
)
```

A `ListTile` draws its ink splash on the nearest `Material` above it in
the tree. If a box with a background colour sits between that
`Material` and the tile, the colour hides the splash, and Flutter reports
this in debug mode. This is why `NoteTile` in Campus Companion puts a
transparent `Material` (`type: MaterialType.transparency`) between its
coloured box and the `ListTile`. The errand tile above has only a
border, so it does not need one.

| Widget | Animates |
|---|---|
| `AnimatedContainer` | size, colour, padding, decoration, alignment |
| `AnimatedOpacity` | opacity |
| `AnimatedPadding`, `AnimatedAlign`, `AnimatedPositioned` | one property each |
| `AnimatedSwitcher` | cross-fade when the child's type or key changes |
| `AnimatedSize` | size of a child that changes |
| `TweenAnimationBuilder` | any value, with a builder |

`AnimatedSwitcher` needs **keys** on children of the same type: two
`Center`s with different text are "the same widget" without a key, and
nothing animates.

```dart
// weeks/week07-interactivity/lab/solution/lib/features/notes/presentation/notes_screen.dart
AnimatedSwitcher(
  duration: const Duration(milliseconds: 250),
  child: notes.isEmpty
      ? const Center(key: ValueKey('empty'), child: Text('No notes yet. Tap + to add one.'))
      : ListView.builder(key: const ValueKey('list'), /* ... */),
)
```

Explicit animations (`AnimationController`, `Tween`, `AnimatedBuilder`)
give full control and are covered in week 14's polish section; implicit
ones cover most UI needs.

---

## 6. Testing interactions

A gesture is a sequence of pointer events. A widget test sends the same
sequence and checks the result. You can write the test **before** the
code: describe what the user does with the finger, run the test, see it
fail, then build the widget until it passes (test first, as in week 6).

```dart
// weeks/week07-interactivity/lab/solution/test/exercises/lecture_interactions_test.dart
// A long-press drag: press, wait past the long-press time, move, release.
final start = tester.getCenter(find.text('Print the lab report'));
final target = tester.getCenter(find.text('Drop here to mark urgent'));
final gesture = await tester.startGesture(start);
await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
await gesture.moveTo(target);
await tester.pump();
expect(find.text('Release to mark urgent'), findsOneWidget);
await gesture.up();
await tester.pumpAndSettle();

expect(find.text('urgent'), findsOneWidget);
```

- `tester.drag(finder, offset)` is a quick press and move; it handles
  touch slop for you, and it is the right call for a swipe
  (`Dismissible`). For exact movement with a scale recogniser, use
  `startGesture` and `moveBy`.
- A **pinch** is two pointers. Give each `startGesture` its own
  `pointer:` number and move them apart (see the `PinchText` tests in
  the same file).
- A double tap is two taps within the double-tap time; a single tap on a
  detector with `onDoubleTap` is confirmed only after `pump(300+ ms)`.
- Form tests: read the button widget and check that `onPressed` is
  `null` while the form is not valid;
  `tester.testTextInput.receiveAction(TextInputAction.next)` presses the
  keyboard's *Next* key.
- `tester.ensureSemantics()` turns on the semantics tree, so that
  `find.bySemanticsLabel('Open the campus map')` finds a widget the way
  a screen reader does.
- A test you write first should fail for the right reason: read which
  `expect` fails. Then check that it also fails when you break the code
  on purpose, for example when the target does not call its callback.

---

## Common mistakes

1. **`Dismissible` with a positional key** — after one deletion,
   another item takes the dismissed item's key. Use the item's id.
2. **Not removing the item in `onDismissed`** — "A dismissed Dismissible
   widget is still part of the tree".
3. **`Draggable` inside a scrolling list** — it steals the scroll.
   `LongPressDraggable`, or drag on a handle only.
4. **`InkWell` without a `Material` ancestor** — no ripple ("No Material
   widget found").
5. **`onPanUpdate` and `onScaleUpdate` together** — one never fires.
   Scale handles both.
6. **Validating on first open** — `AutovalidateMode.always` shows errors
   before the user typed anything.
7. **`AnimatedSwitcher` children without keys** — nothing animates.
8. **Forgetting to dispose `FocusNode`s** — same rule as controllers.
9. **Destructive gestures without undo** — a swipe is easy to trigger by
   accident.
10. **A test that does not wait for the long press** — `tester.drag` on
    a `LongPressDraggable` never starts the drag. Press, `pump` past
    `kLongPressTimeout`, then move.
11. **An icon-only button without a label** — a screen reader can only
    say "button". Add a `Semantics` label or a `tooltip`.
12. **Trusting the emulator's pinch** — check multi-touch gestures on a
    real phone, or test them with two pointers in a widget test.

## Industry note

Gestures and forms are where user complaints concentrate: "I deleted it
by accident", "the button did nothing", "it lost what I typed".
Production teams standardise on a few rules — every destructive swipe
has an undo, every form validates on interaction and disables submit
until valid, every tappable thing has a ripple — and enforce them in code
review. The lab implements all three.

## Before the next lecture

- The **mid exam** is in week 8. It covers weeks 1–7, on paper (see
  `syllabus/exams.md` for the blueprint and the sample paper). Week 8 is
  examined in the final exam.
- From week 8 the app runs on **Android or iOS only**: the database
  package (`drift`) uses `dart:ffi`, which does not work on the web.
  Check now that your emulator or phone runs the app.
- Read *Store key-value data on disk*
  (https://docs.flutter.dev/cookbook/persistence/key-value) and the
  `drift` *Getting started* page (https://drift.simonbinder.eu).

## Further reading

- Gestures: https://docs.flutter.dev/ui/interactivity/gestures
- `GestureDetector` API: https://api.flutter.dev/flutter/widgets/GestureDetector-class.html
- Drag and drop cookbook: https://docs.flutter.dev/cookbook/effects/drag-a-widget
- Forms: https://docs.flutter.dev/cookbook/forms/validation ·
  https://docs.flutter.dev/cookbook/forms/focus
- Implicit animations: https://docs.flutter.dev/ui/animations/implicit-animations
- Dismissible: https://docs.flutter.dev/cookbook/gestures/dismissible

## Key terms

All key terms of the course, in one list: [`guides/glossary.md`](../../guides/glossary.md).

- **pointer event** — one raw touch event: down, move or up, with a
  position.
- **gesture recogniser** — an object that turns pointer events into one
  gesture, such as a tap or a drag.
- **gesture arena** — the place where recognisers that want the same
  pointer compete until one wins.
- **hit test** — the search for the widgets under a touch; by default
  only painted pixels count.
- **ripple (ink splash)** — the spreading highlight that `InkWell` and
  `InkResponse` paint on a `Material` when touched.
- **semantics label** — the text a screen reader reads for a widget.
- **key** — an identity for a widget that tells Flutter which element
  and state belong to it when a list changes.
- **dismissible** — a widget the user can swipe away; the app must then
  remove the item from its data.
- **draggable** — a widget the user can pick up that carries a value.
- **drag target** — a widget that accepts or refuses the value of a
  draggable dropped on it.
- **feedback** — the widget that follows the finger during a drag.
- **validator** — a function that returns an error message for an
  invalid value, or `null` for a valid one.
- **focus node** — an object that holds and moves the keyboard focus
  between fields.
- **implicit animation** — a widget that animates by itself from the
  old value of a property to the new one.
- **touch target** — the area that reacts to a touch; at least 48 × 48
  logical pixels on Android.
