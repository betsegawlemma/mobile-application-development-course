# Lab 7 — Gestures, drag and drop, forms

**Starter:** `lab/starter/` · **Solution:** `lab/solution/` appears in the repository after the lab week

## Goal

The notes feature becomes touch-friendly: swipe to delete with Undo,
drag notes onto pin and delete zones, a validated editor, and animated
state changes. You write the drop-zone test before the code. In the
gesture playground you make a box move and scale and add a reset button
with a ripple, a label for screen readers and a fade. Last, you design a
star rating yourself and defend one decision.

## How this lab works

- **AI-use level.** Under each task heading you find its level (see
  `syllabus/policies.md`): **0** No AI, **1** Explain only, **2** Review,
  **3** Draft and verify. Tasks 1, 2 and 6 are level 1: you may ask an
  assistant what an error or a widget means, but you write the code and
  the test. Tasks 3 to 5 are level 2: you write the code first, then you
  may ask an assistant to review it.
- **One checkpoint.** The TAs hold the Milestone 1 oral checks in this
  lab, so there is only one checkpoint signed by a TA (**Checkpoint A**,
  after Task 6). Steps called **Self-check** are for you and your
  neighbour. At Checkpoint A the TA points at one line of your code and
  asks what happens if you remove it or change it. Predict first, then
  try it.
- **Minimum for the checkpoint.** If you are short of time, finish the
  steps marked *Minimum* first.
- **Worked examples.** `lib/exercises/lecture_interactions.dart` is the
  lecture example: a list of errands (swipe right to complete with Undo,
  a long-press drag onto a zone that marks an errand urgent, a border
  that animates), a card with a ripple and a label for screen readers, a
  room booking form, and a text that grows with a pinch. Its tests are in
  `test/exercises/lecture_interactions_test.dart`. Each task is similar
  to one example, but not the same. Read the example, close it, then
  write your code. Run it on its own with
  `flutter run -t lib/exercises/lecture_interactions.dart`.
- **Interface and tests, not code.** The `TODO(lab)` comments say *what*
  must be true, not *how*. The tests are the specification. If you do
  not know where to start, open the "Step-by-step help" under the task.
  Try without it first.
- **Exit task.** The lab ends with a short task on paper, with your laptop
  closed.
- **Stuck?** Read "If you are stuck" near the end of this file before you
  open anything else.

## Setup

```bash
dart tool/start_lab.dart 07 ../mad-labs-UGR-XXXX-YY   # once: copies the starter into your lab repository
cd ../mad-labs-UGR-XXXX-YY/week07
flutter pub get                 # or: flutter pub get --offline
flutter analyze --fatal-infos   # clean before you start
flutter test                    # some tests fail until the lab is done
flutter run                     # an Android emulator or a phone
```

**No network?** If `flutter pub get` fails, copy the `pub-cache` folder
from the TA's USB drive and set `PUB_CACHE` to it, as in lab 1, then run
`flutter pub get --offline`.

**Use an emulator or a phone.** Swipes, long presses and pinches are
touch gestures. Chrome with a mouse can do most of this lab, but not a
pinch (Task 5b). **From week 8 the app runs on Android or iOS only**:
the database package uses `dart:ffi`, which does not work on the web.
Check in this lab that your emulator or your phone runs the app. If it
does not, ask a TA now, not in the week 8 lab.

Already in the starter: the `NotesScreen` layout with the Undo snackbar,
the `NoteDropZones` widget without drag targets, the gesture playground
in the drawer, and the tests for every task except the ones you write.

Copy the prediction tables of this lab into one file, `predictions.md`.

## Tasks

### Task 1 — Swipe to delete with Undo

**AI-use level:** 1 — Explain only.

**1a (Minimum).** In `lib/features/notes/presentation/widgets/note_tile.dart`,
make a swipe to the left delete the note. Use a `Dismissible` that calls
`onDismissed`. While the user swipes, a red background with a delete icon
shows behind the tile.

First try a key made from the position. Pass the index from
`NotesScreen` into `NoteTile` and use `ValueKey(index)`. Add three notes,
then fill in the first column of the table before you swipe:

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| Swipe away the **top** note of three. What do you see? | | | |
| Swipe away the **bottom** note. What do you see? | | | |

Then use a key that identifies the note (its id), and remove the index
again.

**1b (Minimum).** In `notes_notifier.dart`, implement `restore(Note note)`:
it adds the note back unless a note with that id already exists. The
Undo action in `NotesScreen` already calls it.

Run `flutter test test/features/notes/notes_gestures_test.dart`. The
swipe test passes.

**Self-check 1:** explain to your neighbour why the key must be the id,
using what you saw in the table.

### Task 2 — Drop zones, test first

**AI-use level:** 1 — Explain only. Writing the test before the code is
the skill this task trains.

Two zones are shown above the notes list: *Drop to pin / unpin* and
*Drop to delete*. The requirement: a long press on a note starts a drag;
dropping the note on a zone pins (or unpins) it or deletes it; deleting
by drop shows the same Undo snackbar as a swipe.

**2a — Red (Minimum).** In `test/features/notes/notes_gestures_test.dart`,
write the test *long-press drag onto the delete zone deletes the note*
**before** you change any code. It adds one note, presses on it, waits
longer than the long-press time, moves over *Drop to delete*, releases,
and checks that the note is no longer shown and that the snackbar
offers *Undo*. The worked example is the test *long-press drag onto the
zone marks the errand urgent* in
`test/exercises/lecture_interactions_test.dart`.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| Run your test now. Which `expect` fails, and why? | | | |

Keep the failing output on screen or take a screenshot: you show it at
Checkpoint A.

**2b (Minimum).** In `note_tile.dart`, a long press on the tile starts a
drag that carries the note (`LongPressDraggable<Note>`). A copy of the
tile follows the finger (give the copy its own `Material` and a fixed
width), and the tile in the list is faded while it is dragged.

**2c — Green (Minimum).** In `drop_zones.dart`, each zone accepts a
`Note`, calls its `onAccept` with it, and is highlighted while a note is
over it (an `AnimatedContainer` makes the highlight change smoothly).
Run your test again until it passes.

**2d — Does your test find the mistake? (Minimum).** In `drop_zones.dart`,
make the zone's accept callback do nothing (comment out the call to
`onAccept`). Predict, run your test, then put the line back.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| `onAccept` is not called. Does your test fail? Which line? | | | |

**2e.** Write a second test: *long-press drag onto the pin zone pins the
note*.

**2f.** Try the drag in the app. Then change `LongPressDraggable` to
`Draggable` and try to scroll the list. Fill in the table first, then
change it back.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| With `Draggable`, you put a finger on a note and move it up. Does the list scroll? | | | |

<details><summary>Step-by-step help</summary>

- `LongPressDraggable<Note>` has `data` (the note), `feedback` (what
  follows the finger), `childWhenDragging` (what stays in the list) and
  `child` (the tile).
- `feedback` is shown in an overlay, above the app and outside the
  `Scaffold`. Give it its own `Material` (for the elevation and the
  shape) and a `SizedBox` with a width: a `ListTile` needs a width, and
  the overlay does not give one.
- `DragTarget<Note>` has `onAcceptWithDetails`, which receives
  `details.data`, and a `builder(context, candidates, rejected)`.
  `candidates` is not empty while a note is over the zone.
- Keep the `Dismissible` outside and the `LongPressDraggable` inside it.

</details>

### Task 3 — A validated editor

**AI-use level:** 2 — Review. Write the test and the form yourself
first; then you may ask an assistant to review the form.

`lib/features/notes/presentation/note_editor_screen.dart` uses plain
`TextField`s. The requirement (Minimum):

- The title is required and has at most `maxTitleLength` characters. The
  messages are *A title is required* and *Keep the title under 60
  characters*.
- Messages appear only after the user has typed in the form, not when
  the editor opens.
- Save is disabled until the title is valid.
- The keyboard's *Next* key in the title moves the cursor to the body.

**3a — Test first (Minimum).** In
`test/features/notes/note_editor_form_test.dart`, in the place marked
`TODO(lab): Task 3a`, write a widget test for the second sentence of the
requirement: open a new note, type a title, delete it again, and expect
the message *A title is required*. Use the helper `openNewNote` at the
top of the file. The worked example is the test *a wrong room shows a
message after interaction* in `test/exercises/lecture_interactions_test.dart`.
Run the file and watch your test fail. Keep the failing output on screen
or take a screenshot: you show it at Checkpoint A.

**3b — The form (Minimum).** Build the form so that it meets the
requirement. Run `flutter test test/features/notes/note_editor_form_test.dart`
again: your test and the given tests must pass. The worked example is
`RoomBookingForm` in `lecture_interactions.dart`.

<details><summary>Step-by-step help</summary>

1. A `GlobalKey<FormState>` and a `Form` around the fields, with
   `autovalidateMode: AutovalidateMode.onUserInteraction`.
2. The title becomes a `TextFormField` with a `validator`, `maxLength`,
   `textInputAction: TextInputAction.next` and `onFieldSubmitted` that
   asks a `FocusNode` on the body field for focus. Dispose the focus
   node.
3. `_save` returns early unless `_formKey.currentState!.validate()`.
4. Keep a `bool _isValid` in the state, updated by a listener on the
   title controller. The Save button gets `onPressed: _isValid ? _save :
   null`.

</details>

**Self-check 2:** show your neighbour the message appearing while you
type, the disabled Save button, and *Next* moving to the body. Explain
`AutovalidateMode.onUserInteraction` against `always`.

### Task 4 — Implicit animations

**AI-use level:** 2 — Review.

1. **(Minimum)** In `note_tile.dart`, the pinned background colour
   changes smoothly over 300 ms instead of at once. Keep the transparent
   `Material` between the coloured box and the `ListTile`: the tile draws
   its ink splash on it. Pin and unpin a note to see it. The test *the
   pinned tile is highlighted* passes.
2. In `notes_screen.dart`, the `AnimatedSwitcher` is already there.
   Remove the `key:` from both children. Fill in the table, delete the
   last note, and compare. Put the keys back.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| Without keys, you delete the last note. Does the empty message fade in? | | | |

### Task 5 — Gesture playground

**AI-use level:** 2 — Review.

Open *Gesture playground* from the drawer.

**5a — Read and predict.** `TapCounter` has `onTap`, `onDoubleTap` and
`onLongPress` on one `GestureDetector`. Fill in the table first, then
try it.

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| Tap twice quickly. Which counters change? | | | |
| Tap once. Does *Taps* change at once or after a short delay? Why? | | | |
| Remove `onDoubleTap` and tap once. Is there still a delay? | | | |

Put `onDoubleTap` back.

**5b (Minimum).** `MovableScalableBox`: one finger moves the box, two
fingers scale it (between `minScale` and `maxScale`), and a double tap
calls `_reset`. Use the scale callbacks of the `GestureDetector`, and
remove the placeholder `onLongPress`. The worked example is `PinchText`.

How to pinch:

- **On a phone:** drag with one finger, pinch with two.
- **On the Android emulator:** hold **Ctrl** (**Command** on macOS) and
  drag with the mouse. The emulator shows two touch points that move
  towards or away from each other. Scroll the playground so that the box
  is in the middle of the screen, because both points must land inside
  the box's area.
- **In Chrome:** a mouse gives one pointer, so you can move the box but
  you cannot pinch.

The emulator's pinch does not behave exactly like two fingers. Check the
pinch on a real phone when you can (borrow one from a neighbour). If you
have neither a phone nor a working emulator, run the playground tests and
the `PinchText` tests in `test/exercises/lecture_interactions_test.dart`
and show the TA that the playground tests pass.

**5c (Minimum).** Add a reset button in the top-right corner of the box.
The requirement:

- it shows only an icon, and a screen reader reads it as *Reset the box*;
- it shows a ripple when touched (an `InkWell` on a `Material` with
  rounded corners);
- it is invisible while the box is at its start position, and fades in
  (an `AnimatedOpacity`) when the box has moved or scaled;
- a tap on it resets the box.

The test is *the reset button fades in after a move and resets the box*.
The worked examples are `CampusMapCard` (the label and the ripple) and
the *Booked* text of `RoomBookingForm` (the fade).

| Step | Prediction | What you saw | Same? |
|---|---|---|---|
| The button is at opacity 0, and its `onTap` is always `_reset`. Can you tap it? | | | |

Run `flutter test test/features/playground`.

**Self-check 3:** with your neighbour, turn on the screen reader (TalkBack
on Android) for a moment and move to the reset button. What does it say?
Turn the screen reader off again.

### Task 6 — Your own design: a star rating

**AI-use level:** 1 — Explain only. The decisions are the skill this
task trains.

`lib/exercises/star_rating.dart` contains the requirement at the top of
the file: five stars, touching star N reports N, the user can clear the
rating, a screen reader reads each star as *Rate N of 5*, and each star
is a touch target of at least 48 × 48 logical pixels. The given tests are
in `test/exercises/star_rating_test.dart`.

Decide:

1. which widget detects the touch on a star (`GestureDetector`,
   `InkWell` or `InkResponse`, `IconButton`, or another), and
2. how the user clears the rating.

Write both decisions, each with a reason, in `DECISIONS.md` (Minimum).
Then write a test for your way of clearing the rating **first** and see
it fail (the `TODO(lab)` slot at the end of the test file), and then
implement the widget until every test in the file passes (Minimum). This
widget stays in `lib/exercises/`: it is not part of Campus Companion.

**Checkpoint A (TA, Minimum: Tasks 1–3, 5c and 6):**

1. Show swipe, Undo and both drop zones in the app (an emulator is
   fine). Explain why the `Dismissible` key must be the id, using your
   Task 1 table.
2. Show your failing output from Task 2a, then your passing test, and
   what happened in Task 2d.
3. Show the failing output of your Task 3a test, then the passing form
   tests, and the form: the message, the disabled Save button, *Next*.
4. **Defend one decision.** The TA chooses one of your two Task 6
   decisions. Give your reason, and say what would change with the other
   choice. The TA may ask: *would your stars pass the test with a
   `GestureDetector` around an `Icon`? Why not?*
5. The TA reads your AI note and one row of your `predictions.md` where
   your prediction was wrong, and asks what you understand now.

### Task 7 — Extra task: reorder

**AI-use level:** 2 — Review.

Add a "Manual order" switch to the notes screen. When it is on, show a
`ReorderableListView` instead of the `ListView.builder` and store the
order in the notifier (a `List<String>` of ids). Keep the pinned-first
sorting when it is off.

## If you are stuck

Try each level in order, and stop as soon as you can continue.

**Task 2a — the test that comes first**
1. *Question:* what does a user do with the finger, step by step, to
   delete a note by dropping it? Write the steps as words first.
2. *Steps:* (1) `pumpApp` on the notes route and add one note; (2) find
   the centre of the note and of *Drop to delete*; (3) start a gesture on
   the note; (4) wait longer than `kLongPressTimeout`; (5) move to the
   zone and pump; (6) release and `pumpAndSettle`; (7) expect the note
   gone and *Undo* shown.
3. *Completion:* fill in the two blanks.
   ```dart
   final gesture = await tester.startGesture(start);
   await tester.pump(________________);
   await gesture.moveTo(target);
   await tester.pump();
   await gesture.up();
   await tester.pumpAndSettle();
   expect(________________, findsOneWidget);
   ```

**Task 2c — the drop zone**
1. *Question:* which widget must be in the tree so that a dropped `Note`
   is accepted, and where does it get the note from?
2. *Steps:* (1) return a `DragTarget<Note>` from `_DropZone.build`;
   (2) in `onAcceptWithDetails` call `onAccept` with the note; (3) move
   the existing `Container` into the `builder`; (4) change its colour
   when `candidates` is not empty; (5) make it an `AnimatedContainer`.
3. *Look at:* `UrgentZone` in `lecture_interactions.dart` has the same
   parts.

**Task 3a — the form test**
1. *Question:* which `WidgetTester` method types text into a field, and
   what must you call after it before you look for the message?
2. *Steps:* (1) `openNewNote`; (2) type one letter into the field with
   the label *Title*; (3) `pump`; (4) type an empty text; (5) `pump`;
   (6) `expect` the message with `find.text` and `findsOneWidget`.
3. *Completion:* fill in the two blanks.
   ```dart
   await tester.enterText(find.widgetWithText(TextField, 'Title'), '');
   ________________;
   expect(________________, findsOneWidget);
   ```

**Task 3b — the form**
1. *Question:* which object can run every validator at once, and how do
   you reach it from `_save`?
2. *Steps:* see "Step-by-step help" in Task 3. Run the form tests after
   each step.
3. *Look at:* `RoomBookingForm` has the same parts, with two fields.

**Task 5b — move and scale**
1. *Question:* `details.scale` is the ratio to the start of the gesture,
   not to the last update. What do you need to remember when the gesture
   starts?
2. *Steps:* (1) in `onScaleStart` remember the scale; (2) in
   `onScaleUpdate` add `details.focalPointDelta` to the offset; (3) set
   the scale from the remembered value and `details.scale`, limited with
   `clamp`; (4) `onDoubleTap: _reset`.
3. *Look at:* `PinchText` does the same for a font size.

**Task 6 — the design**
1. *Question:* which widgets give a 48 × 48 touch target and a label for
   screen readers without extra code?
2. *Steps:* (1) write the decisions; (2) write your clearing test and
   see it fail; (3) build five stars in a `Row` with a loop; (4) choose
   the icon from `value`; (5) call `onChanged`; (6) run the tests,
   including the tap-target test.
3. *Look at:* `CampusMapCard` shows a label for screen readers on a
   widget with only an icon.

## Exit task

At the end of the lab, close your laptop. The TA gives you one short
question on paper. It is like the tasks in this lab but not the same. You
have until the TA collects the papers. It is worth 2 of the 10 points and
shows you, and the instructor, what you can do without help.

## Rubric (10 points)

The TA records a level for the checkpoint and writes one "Next step"
line for you.

| What is checked | Not yet | Working | Can explain and change it |
|---|---|---|---|
| **Checkpoint A** — swipe, Undo and both drop zones work; the validated editor; the reset button; the star rating passes its tests; two decisions with reasons in `DECISIONS.md`, and one defended; correct explanation of the id key and of a wrong prediction; AI note | 0 | 3 | 6 |
| **Test written first and seen failing (show the TA)** — the drop-zone test of Task 2a (and it fails in Task 2d), the form-validation test of Task 3a, and your clearing test of Task 6 | 0 | 1 | 2 |
| **Exit task** (marked 0–2 by the TA from the key) | | | |

*Next step (written by the TA):* ______________________________

## AI note

Add a file `AI_NOTE.md` with three lines. The TA reads it at Checkpoint A.

1. Which task did you use an assistant for (or "none")?
2. What did it get wrong, or what did you not understand?
3. What did you check yourself, and how?

## Submit

Lab work is individual. Push your lab work (with your tests),
`predictions.md`, `DECISIONS.md` and `AI_NOTE.md` to `week07/` of your
lab repository by the start of the next lab.

Make at least one commit for each required task, with the week and the
task in the message, for example `feat(week07): task 2 <what changed>`,
and push. Before the deadline, run `dart tool/check_lab_commits.dart
../mad-labs-UGR-XXXX-YY 07` from the root of the course repository. Your
work is collected from GitHub at the start of the next lab. A required
task without a commit costs 1 of the 10 rubric points (see
`guides/lab-repository.md`).

## Before the next lab

- The **mid exam** is in week 8. It covers weeks 1–7 (see
  `syllabus/exams.md`).
- The week 8 lab needs an **Android emulator or a phone**. The app no
  longer runs in Chrome from week 8. Make sure that `flutter run` works on
  your emulator or phone before the lab.
