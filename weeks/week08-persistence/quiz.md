# Week 8 quiz — self-check

Answer on paper, without running code and before you open the answers or
any tool. Then open each answer to check. Week 8 is examined in the mid
exam and in the final exam. Item 13 is marked as an exam-style question: it
has the form of the writing part of the final exam (`syllabus/exams.md`).

**1.** Which storage would you choose for: (a) whether the user has seen
the onboarding screens, (b) 5 000 chat messages, (c) an exported PDF,
(d) an authentication token?

<details><summary>Answer</summary>
(a) shared_preferences, (b) SQLite via drift, (c) a file in the documents
directory, (d) secure storage.
</details>

**2.** JSON has no date type. How does `json_serializable` store a
`DateTime`, and why is that format a good choice?

<details><summary>Answer</summary>
As an ISO-8601 string (for example `2026-01-02T03:04:00.000Z`). It is
unambiguous, sorts correctly as text when every value uses the same time
zone, can include the time zone, and every platform can read it.
</details>

**3.** Find the error:
```dart
await prefs.setInt('themeMode', settings.themeMode.index);
```

<details><summary>Answer</summary>
Storing an enum by index breaks when the enum is reordered or a value is
inserted: the stored number then means a different value. Store the name
(`settings.themeMode.name`).
</details>

**4.** A user updates the app. Opening the notes now fails with "no such
column: is_pinned". On the developer's phone, with a new install,
everything works. What was forgotten, and why does the developer not see
the error?

<details><summary>Answer</summary>
A migration: the table gained a column (and the schema version went up)
without an `onUpgrade` step that adds the column to existing databases.
A new install runs `onCreate`, which creates the table with every column,
so only users with an old database see the error.
</details>

**5.** What is an *upsert*, and why does `NotesRepository.upsert` need
one instead of a plain insert?

<details><summary>Answer</summary>
An upsert inserts a row, or, if a row with the same primary key exists,
updates (replaces) it. The notifier calls `upsert` both for a new note
and for an edited note with an existing id; a plain insert would fail
with a unique-constraint error for the edited note.
</details>

**6.** Why does `DriftNotesRepository` convert between `NoteRow` and
`Note` instead of using `NoteRow` everywhere?

<details><summary>Answer</summary>
So that only the repository depends on drift. The domain model does not
depend on the storage; the notifier, screens and tests would not change
if the database were replaced.
</details>

**7.** Find the error:
```dart
@override
Widget build(BuildContext context) {
  return FutureBuilder(
    future: loadAbout(),
    builder: ...,
  );
}
```

<details><summary>Answer</summary>
The future is created inside `build`, so every rebuild starts a new load.
Create it once in `initState` (or use a provider).
</details>

**8.** Give one reason to use a Riverpod provider instead of a
`FutureBuilder` for the events list.

<details><summary>Answer</summary>
The data is shared and cached across screens, can be reloaded with
`ref.invalidate`, and can be unit-tested without widgets. (Week 9
compares the two in detail.)
</details>

**9.** Write the sort call that orders a `List<Event>` with the most
recent `start` first.

<details><summary>Answer</summary>
`events.sort((a, b) => b.start.compareTo(a.start));`
</details>

**10.** Why is the `Notes` notifier now an `AsyncNotifier`, and what type
is its `state`?

<details><summary>Answer</summary>
Its first value comes from storage, which is asynchronous, so `build`
returns a `Future<List<Note>>`; `state` is an `AsyncValue<List<Note>>`.
</details>

**11.** *(Tracing.)* This function reads a list of tags:

```dart
List<String> decodeTags(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Expected an object');
  }
  if (decoded['version'] != 1) {
    throw FormatException('Version ${decoded['version']}');
  }
  final tags = decoded['tags'];
  if (tags is! List) throw const FormatException('No tag list');
  return [for (final t in tags) t as String];
}
```

For each input, write what the function returns or which exception it
throws, with the message:
(a) `{"version": 1, "tags": ["exam", "lab"]}`
(b) `["exam"]`
(c) `{"version": "1", "tags": []}`
(d) `{"version": 1, "tags": "exam"}`
(e) `{"version": 1, "tags": [1, 2]}`

<details><summary>Answer</summary>

| Input | Result |
|---|---|
| (a) | the list `['exam', 'lab']` |
| (b) | `FormatException`: *Expected an object* (a JSON array decodes to a `List`) |
| (c) | `FormatException`: *Version 1* (the string `"1"` is not the number `1`; the message shows the string) |
| (d) | `FormatException`: *No tag list* |
| (e) | a `TypeError`, not a `FormatException`: `1 as String` fails. A caller that catches only `FormatException` does not catch it. |

(Checked with Dart 3.13.5.)
</details>

**12.** *(Evaluate a test.)* A student wrote this test for
`ReadingPrefsStore` (week 8 lecture example):

```dart
test('save then load', () async {
  SharedPreferences.setMockInitialValues({});
  final store = ReadingPrefsStore(await SharedPreferences.getInstance());
  await store.save(const ReadingPrefs());
  expect(store.load(), const ReadingPrefs());
});
```

Name a wrong implementation of `save` that this test does not detect, and
change the test so that it detects it.

<details><summary>Answer</summary>
A `save` that does nothing passes: `load` returns the defaults, and the
test saved exactly the defaults. (So does a `save` that writes the wrong
key.) Save values that differ from the defaults, for example
`const ReadingPrefs(density: ListDensity.compact, hideRead: true)`, and
expect `load` to return them. A second check that the enum is stored by
name: `expect(prefs.getString('reading.density'), 'compact')`.
</details>

**13.** *(Exam-style question.)* `NewsScreen` receives a function
`Future<List<String>> Function() fetchHeadlines` in its constructor.
Write its `State` class. It loads the headlines once, shows a
`CircularProgressIndicator` while loading, the text *No news* on an
error, and one `ListTile` per headline when loaded. Then say in one
sentence why the future is not created in `build`.

<details><summary>Answer</summary>

```dart
class _NewsScreenState extends State<NewsScreen> {
  late final Future<List<String>> _headlines;

  @override
  void initState() {
    super.initState();
    _headlines = widget.fetchHeadlines();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: _headlines,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('No news'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          children: [
            for (final h in snapshot.data!) ListTile(title: Text(h)),
          ],
        );
      },
    );
  }
}
```

`build` runs again on every rebuild, and a future created there would
start a new load each time. Marking: the future in `initState` (or a
field set once), `super.initState()` first, the error checked before the
data, and a widget per headline. (Checked with Flutter 3.47.7 in a widget
test.)
</details>

**14.** *(Put the lines in order.)* These lines are a test of a drift
repository, mixed up. Write them in the right order.

```dart
(a) await repo.delete('n1');
(b) final db = NotesDatabase(NativeDatabase.memory());
(c) expect(await repo.getAll(), [other]);
(d) addTearDown(db.close);
(e) await repo.upsert(note);
(f) final repo = DriftNotesRepository(db);
(g) await repo.upsert(other);
```

<details><summary>Answer</summary>
(b), (d), (f), (e), (g), (a), (c). Create the database (and register its
closing at once, so that it is closed even when the test fails); build
the repository on it; store both notes; delete one; check what is left.
(d) may also come after (f).
</details>

**15.** The app's schema is at version 3 with two steps in `onUpgrade`:
`if (from < 2)` and `if (from < 3)`. A user installs version 3 for the
first time. Which steps run?

<details><summary>Answer</summary>
Neither. There is no database yet, so `onCreate` runs and creates every
table with every column of version 3. `onUpgrade` runs only when an older
database exists.
</details>

## Questions from earlier weeks

**16.** (From week 2) `NotesRepository.getAll` returns
`Future<List<Note>>`. Write the line that gets the notes inside an
`async` function, and say what you get if you forget `await`.

<details><summary>Answer</summary>
`final notes = await repo.getAll();` Without `await`, `notes` is a
`Future<List<Note>>`, not a list: code that uses it as a list does not
compile (`notes.length` is not defined on `Future`), and the function
continues before the notes are loaded.
</details>

**17.** (From week 5) In `SettingsScreen`, `build` calls
`ref.watch(settingsProvider)` to show the settings, and
`ref.read(settingsProvider.notifier)` to get the notifier that the radio
buttons call. Why `watch` in one place and `read` in the other?

<details><summary>Answer</summary>
`watch` makes the screen rebuild when the settings change, which the
radio buttons must show. The notifier is the same object for the life
of the provider, so the screen does not need to rebuild for it; `read`
gets it once, and the callbacks call its methods when the user taps.
</details>
