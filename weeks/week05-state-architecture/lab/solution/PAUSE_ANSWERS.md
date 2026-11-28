# Week 5 — answers to the lecture pause questions

For the instructor. These answers are not in the speaker notes of
`slides.md`, because students can read the speaker notes before the
lecture. Ask students to write their prediction on paper (or vote by show
of hands) before you reveal the answer.

1. **What goes wrong?** (`ref.read(openRemindersProvider)` in `build`,
   then the user adds a reminder) — the list is drawn once and does not
   change: the new reminder does not appear. `ref.read` gets the value
   once and creates no subscription, so the widget is not rebuilt when
   the reminders change. There is no error message, which is why this
   mistake is hard to find. Use `ref.watch` in `build`. (Verified in a
   widget test with Flutter 3.47.7 and flutter_riverpod 3.3.1.) Do not
   connect it to `NotesScreen`: lab Task 2 asks students to predict the
   same change there.
2. **Which widgets rebuild?** (`markDone('r2')`, with A watching
   `remindersProvider`, B `openRemindersProvider`, C
   `reminderByIdProvider('r1')`) — **A** rebuilds: the notifier assigned
   a new list. **B** rebuilds: `openReminders` watches `reminders`, is
   computed again, and its result changed (r2 is no longer open). **C**
   does **not** rebuild: `reminderById('r1')` is computed again, but it
   returns a `Reminder` that is equal (`==`) to the previous one, because
   `freezed` gives value equality, and Riverpod notifies only when the
   new value is not equal to the old one. (Verified: build counts A 1,
   B 1, C 0.) This is a good moment to explain why value equality
   matters. The quiz has the same question for notes.
