# Week 4 — answers to the lecture pause questions

For the instructor. These answers are not in the speaker notes of
`slides.md`, because students can read the speaker notes before the
lecture. Ask students to write their prediction on paper (or vote by show
of hands) before you reveal the answer.

1. **What does `name` hold?** (the user presses the Android back button
   instead of *Save*) — `null`. The route is popped without a result,
   which is why `push<String>` returns a `Future<String?>`. Check for
   `null` (and `mounted`) before using it.
2. **What does the user see?** (`named_routes_demo.dart`, the list calls
   `Navigator.pushNamed(context, '/events/42')`) — `/events/42` is not a
   key of `routes`, so `MaterialApp` calls `onGenerateRoute`, which is
   `generateDemoRoute`. It splits the name into `['events', '42']`,
   `int.tryParse` gives 42, the event is found, and it returns a
   `MaterialPageRoute` for `DemoEventPage` (*Event 42*, *Career fair*).
   For `/events/5` the id parses, but no event has it, so the function
   returns `null`; `onUnknownRoute` then builds *No screen for
   /events/5*. Verified in `test/exercises/named_routes_demo_test.dart`.
   Do not reveal what happens when the app *starts* at `/events/42`: that
   is lab Task 1.
3. **Which screen is shown?** (on *Books*, open *Oromay*, tap *Loans*,
   tap *Books*, tap *Books* again) — a trick question: the book page is
   on the **root** navigator (`parentNavigatorKey: libraryRootKey`), so
   it covers the whole screen, the bottom bar is not visible, and the user
   cannot tap *Loans* until they go back. If the book route were inside
   the Books branch (no `parentNavigatorKey`), the bar would stay visible:
   step 3 would show the book page again (the branch keeps its stack), and
   step 4 would return to the list (`goBranch(initialLocation: true)`).
