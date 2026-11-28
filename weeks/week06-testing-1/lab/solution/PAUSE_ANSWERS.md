# Week 6 — answers to the lecture pause questions

For the instructor. These answers are not in the speaker notes of
`slides.md`, because students can read the speaker notes before the
lecture. Ask students to write their prediction on paper (or vote by show
of hands) before you reveal the answer.

1. **Why does this fail?** (`tester.tap(find.byTooltip('Save'))`, then
   `expect(find.text('Quote saved'), findsOneWidget)`) — there is no
   `pump` after the tap. The tap schedules a new frame, but nothing has
   been built yet, so the snackbar is not in the tree when `expect` runs.
   Add `await tester.pump();` after the tap. (Verified: without `pump`
   the test fails with *Found 0 widgets with text "Quote saved"*.)
2. **Which test level?** (1) `Note.preview` cuts at 80 characters —
   unit test (domain, plain Dart). (2) Tapping *Pin* changes the icon —
   widget test. (3) Sorted notes put pinned first — unit test of a
   provider with a `ProviderContainer`. (4) Sign in, create a note,
   restart, the note is still there — integration test (week 12): a
   restart needs a real device and real storage.
3. **Which fault survives?** (the `badgeText` tests with only `0`, `7` and
   `250`; the fault `count < max` instead of `count <= max`) — the fault
   is not caught. None of the three counts is exactly `max` (99), so
   every test gives the same result on both versions. The test
   `badgeText(99)` is `'99'` catches it (the faulty version gives
   `'99+'`). This is why a rule with a limit needs a test at the exact
   limit. Do not connect it to `preview`: lab Task 1 asks students to
   find the same kind of case there.
