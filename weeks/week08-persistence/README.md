# Week 8 — Local persistence

**Outline chapter:** 7 (Saving data with local persistence: the JSON
format; database classes to write, read and serialise JSON; formatting
dates; sorting a list of dates; retrieving data with `FutureBuilder`).
Added: `shared_preferences`, and `drift` (SQLite) with migrations.
**Slides:** https://betsegawlemma.github.io/mobile-application-development-course/week08/
**Lab:** [lab/README.md](lab/README.md) · **Quiz:** [quiz.md](quiz.md)

This is the **mid-exam week**; the lab is shorter than usual. The mid
exam covers weeks 1–8, so this week's material is examined in the mid
exam and in the final exam (see [`syllabus/exams.md`](../../syllabus/exams.md)).

## Learning outcomes

By the end of this week you can:

1. **Serialise** model classes to and from JSON with `json_serializable`
   and **explain** what the generated code does.
2. **Choose** between key–value storage, files and a relational database
   for a given kind of data, and **justify** the choice.
3. **Store** preferences with `shared_preferences` and structured data with
   `drift`, and **explain** why a schema change needs a migration by
   **reading** a drift migration step.
4. **Format** and **sort** dates with `intl` and `DateTime.compareTo`.
5. **Render** a `Future` with `FutureBuilder`, creating the future only
   once. (Week 9 compares `FutureBuilder` with Riverpod's `AsyncValue`.)

## Before the lecture

- Read *Store key-value data on disk*:
  https://docs.flutter.dev/cookbook/persistence/key-value
- Read *JSON and serialization*:
  https://docs.flutter.dev/data-and-backend/serialization/json
- Skim drift *Getting started*: https://drift.simonbinder.eu/setup/

---

## 1. Where data lives on a phone

### Why this matters
Until now every note disappeared when the app restarted. Users expect
the opposite. A phone offers several kinds of local storage, each suited
to a kind of data, and choosing the wrong one produces slow apps
(everything in one JSON file), fragile apps (structured data in
key–value pairs) or lost data (files in the cache directory).

| Storage | Package | Suited to | Not suited to |
|---|---|---|---|
| **Key–value preferences** | `shared_preferences` | small flags and settings: theme, "seen onboarding", last tab, a short list of ids | long lists, anything that keeps growing |
| **Files** | `dart:io` + `path_provider` | documents, images, exports, caches | querying, partial updates |
| **Relational database (SQLite)** | `drift` (or `sqflite`) | structured, growing, queryable data: notes, messages, cached API rows | a single flag |
| **Secure storage** | `flutter_secure_storage` | tokens and secrets | anything large |

Where files go matters: `getApplicationDocumentsDirectory()` persists and
is backed up; `getTemporaryDirectory()` can be cleared by the system.

In week 8 the capstone uses all three main kinds: settings in
preferences, the About page from a bundled JSON file, notes in SQLite.

---

## 2. JSON

### The format
JSON has objects (`{}`), arrays (`[]`), strings, numbers, booleans and
`null`. Dates are not a JSON type; the convention is an ISO-8601 string
(`"2026-10-02T14:05:00.000"`, with a `Z` at the end for a UTC time).
Dart's `dart:convert` gives `jsonEncode`/`jsonDecode`, which produce
`Map<String, dynamic>` and `List<dynamic>` — untyped, so every access
needs a cast.

### What the conversion does
The lecture example is a reading list of bookmarks. Its `toJson` and
`fromJson` are written by hand, so that you can see every step:

```dart
// weeks/week08-persistence/lab/solution/lib/exercises/lecture_persistence.dart
Map<String, dynamic> toJson() => {
  'id': id,
  'title': title,
  'url': url,
  'savedAt': savedAt.toIso8601String(),
  'isRead': isRead,
};

factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
  id: json['id'] as String,
  title: json['title'] as String,
  url: json['url'] as String,
  savedAt: DateTime.parse(json['savedAt'] as String),
  isRead: json['isRead'] as bool? ?? false,
);
```

One map entry per field; a `DateTime` becomes a string and is parsed
back; every value read from the map is cast, and a wrong type throws a
`TypeError`.

### Generated serialisation
Writing these two functions by hand for every model is repetitive and
easy to get wrong. `json_serializable` generates them, and `freezed`
works with it: add a `part` directive and one factory.

```dart
// weeks/week08-persistence/lab/solution/lib/features/notes/domain/note.dart
part 'note.freezed.dart';
part 'note.g.dart';

@freezed
abstract class Note with _$Note {
  const factory Note({ /* ... */ }) = _Note;
  const Note._();

  factory Note.fromJson(Map<String, dynamic> json) => _$NoteFromJson(json);
  // toJson is generated as well
}
```

`dart run build_runner build -d` writes `note.g.dart` with
`_$NoteFromJson` and `_$NoteToJson`. They contain the same kind of code
as `Bookmark` above: `DateTime` fields become ISO-8601 strings, enums
become their names, and nested freezed classes call their own `toJson`.
The generated files are already in the course projects; you run the
generator only after you change an annotated class.

Annotations for the unusual cases: `@JsonKey(name: 'created_at')` when
the API uses a different key, `@JsonKey(defaultValue: ...)`,
`includeIfNull: false`.

### A document with a version
A file that leaves the app (an export, a backup) is read again later,
perhaps by a newer version of the app. Wrap the list in an object that
says what it is and which version wrote it:

```dart
// weeks/week08-persistence/lab/solution/lib/exercises/lecture_persistence.dart
static List<Bookmark> decode(String source) {
  final decoded = jsonDecode(source); // throws FormatException for bad JSON
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('A reading list is a JSON object');
  }
  if (decoded['format'] != format) {
    throw FormatException('Not a reading list: ${decoded['format']}');
  }
  if (decoded['version'] != version) {
    throw FormatException('Unknown version: ${decoded['version']}');
  }
  final items = decoded['bookmarks'];
  if (items is! List) {
    throw const FormatException('"bookmarks" must be a list');
  }
  return [
    for (final item in items) Bookmark.fromJson(item as Map<String, dynamic>),
  ];
}
```

Never trust input from a clipboard, a file or a network: check the
shape, and throw a `FormatException` with a message that says what is
wrong. The caller catches it and shows the message.

### Try it
In the lab app, export your notes from Settings, paste the JSON into a
text editor, change a date to `"yesterday"`, copy, and import. Before you
import, write down what you expect to see. Then read the error message.

---

## 3. Preferences with shared_preferences

```dart
// weeks/week08-persistence/lab/solution/lib/exercises/lecture_persistence.dart
ReadingPrefs load() {
  // The enum is stored by its name. An unknown name (from an older or
  // newer version of the app) falls back to the default.
  final name = _prefs.getString(_densityKey);
  final density = ListDensity.values.asNameMap()[name];
  return ReadingPrefs(
    density: density ?? ListDensity.comfortable,
    hideRead: _prefs.getBool(_hideReadKey) ?? false,
  );
}

Future<void> save(ReadingPrefs prefs) async {
  await _prefs.setString(_densityKey, prefs.density.name);
  await _prefs.setBool(_hideReadKey, prefs.hideRead);
}
```

- Values are `String`, `int`, `double`, `bool` or `List<String>`.
- Store an enum's **name**, not its index. If a later version of the
  enum changes the order, an index points at a different value, and every
  user's setting changes without any error.
- Every read has a default; a missing key is normal on first launch.
- `SharedPreferences.getInstance()` is asynchronous once, then reads are
  cached in memory. In Campus Companion the repository is therefore
  provided by a `Future` provider, and the settings notifier `await`s it
  in `build`.
- In tests, `SharedPreferences.setMockInitialValues({})` replaces the
  platform store with a map.

### The domain stays plain Dart
The settings model needs a theme choice. Flutter has an enum for it,
`ThemeMode`, but the domain layer does not import Flutter (week 5). So
the domain has its own enum, and `app.dart`, which is presentation code,
turns it into Flutter's type:

```dart
// weeks/week08-persistence/lab/solution/lib/features/settings/domain/settings.dart
enum AppThemeMode { system, light, dark }

// weeks/week08-persistence/lab/solution/lib/app.dart
ThemeMode toThemeMode(AppThemeMode mode) => switch (mode) {
  AppThemeMode.system => ThemeMode.system,
  AppThemeMode.light => ThemeMode.light,
  AppThemeMode.dark => ThemeMode.dark,
};
```

The `switch` has no `default`: if someone adds a value to `AppThemeMode`,
the analyser reports this function until it handles the new value.

The settings live behind a `SettingsRepository` interface, like events
and notes. The screen and the notifier do not know that the storage is
shared_preferences.

---

## 4. A database with drift

### Why a database
Notes grow, are edited one at a time, and will be searched and sorted.
Rewriting one JSON file on every change becomes slow as the file grows;
a relational database updates one row and can query by any column.
SQLite is built into Android and iOS; `drift` is a typed Dart layer over
it with a query builder, generated row classes, migrations and streams.

### Defining the schema
```dart
// weeks/week08-persistence/lab/solution/lib/exercises/lecture_persistence.dart
@DataClassName('BookmarkRow')
class Bookmarks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get url => text()();
  DateTimeColumn get savedAt => dateTime()();
  // Added in schema version 2 — see the migration below.
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Bookmarks])
class BookmarksDatabase extends _$BookmarksDatabase {
  BookmarksDatabase(super.executor);

  @override
  int get schemaVersion => 2;
  // the migration is shown below
}
```

drift generates `BookmarkRow` (a row as a Dart object),
`BookmarksCompanion` (for inserts and updates, where every field is
optional) and typed column accessors. `@DataClassName` chooses the name
of the row class. The notes table in the lab needs it, because drift
would otherwise name the row class `Note` and clash with the domain
model.

### Queries
```dart
// weeks/week08-persistence/lab/solution/lib/exercises/lecture_persistence.dart
Future<List<Bookmark>> all() async {
  final query = _db.select(_db.bookmarks)
    ..orderBy([(t) => OrderingTerm.desc(t.savedAt)]);
  final rows = await query.get();
  return [for (final r in rows) _toDomain(r)];
}

Future<void> add(Bookmark b) {
  return _db.into(_db.bookmarks).insert(_toRow(b));
}

Future<int> markRead(String id) {
  return (_db.update(_db.bookmarks)..where((t) => t.id.equals(id))).write(
    const BookmarksCompanion(isRead: Value(true)),
  );
}

Future<int> removeRead() {
  return (_db.delete(
    _db.bookmarks,
  )..where((t) => t.isRead.equals(true))).go();
}
```

Each statement starts from the database (`select`, `into`, `update`,
`delete`) and the table. `where` takes a function that builds the
condition from the table's columns; the `..` (cascade) adds it to the
statement and returns the statement. `insert` fails when the primary key
exists. An *upsert* — insert, or replace the row when the key exists —
is a separate call; you find it in the drift documentation in the lab.

The repository converts rows to domain objects (`_toDomain`, `_toRow`).
The rest of the app keeps using `Bookmark`; only this class knows about
`BookmarkRow`.

### Testing with real SQLite
The notifier tests in the lab use `InMemoryNotesRepository`, a map: they
are fast and test the notifier's logic. The repository itself is tested
against `NativeDatabase.memory()`: real SQLite, in memory, no files. Such
a test runs SQLite on your computer, not on the phone; see
"Database" in `guides/troubleshooting.md` if the library is not found.

| Layer | How it is tested |
|---|---|
| Notifier | `notesRepositoryProvider.overrideWithValue(InMemoryNotesRepository())` |
| drift repository | `NotesDatabase(NativeDatabase.memory())` |
| Preferences | `SharedPreferences.setMockInitialValues({})` |
| "Stays after a restart" | two `ProviderContainer`s sharing one repository |

### Migrations
Users update the app; their database stays on the phone. SQLite keeps a
number in the file, `user_version`. When drift opens the database it
compares that number with `schemaVersion`:

- no database yet: `onCreate` runs and creates every table with every
  column;
- the stored number is lower: `onUpgrade` runs once, with `from` (the
  stored number) and `to` (`schemaVersion`);
- afterwards drift stores the new number.

```dart
// weeks/week08-persistence/lab/solution/lib/exercises/lecture_persistence.dart
@override
MigrationStrategy get migration => MigrationStrategy(
  onCreate: (m) => m.createAll(),
  onUpgrade: (m, from, to) async {
    // A phone that still has a version-1 database gets the new column;
    // its rows stay, and each one gets the default (false).
    if (from < 2) {
      await m.addColumn(bookmarks, bookmarks.isRead);
    }
  },
);
```

Each schema change gets a new version number and one more `if (from <
N)` step. A user who skipped several releases runs every step in order.

Without the step, the table on an old phone has no `is_read` column, but
the Dart code expects one. The first query that reads or writes the
column fails, for every user who updates — and not on the developer's
phone, which was created with the new schema. A test can build the old
database on purpose:

```dart
// weeks/week08-persistence/lab/solution/test/exercises/lecture_persistence_test.dart
final db = BookmarksDatabase(
  NativeDatabase.memory(
    setup: (raw) {
      raw.execute(
        'CREATE TABLE bookmarks (id TEXT NOT NULL PRIMARY KEY, '
        'title TEXT NOT NULL, url TEXT NOT NULL, '
        'saved_at INTEGER NOT NULL)',
      );
      raw.execute(
        "INSERT INTO bookmarks VALUES ('b1', 'Old', 'https://x', 0)",
      );
      raw.userVersion = 1;
    },
  ),
);
```

### The notifier becomes asynchronous
Loading from storage takes time, so the lab's `Notes` notifier is now an
`AsyncNotifier`: `build` returns a `Future<List<Note>>`, `state` is an
`AsyncValue<List<Note>>`, and each change writes to the repository first
and then assigns `AsyncData(newList)`. Widgets watching
`sortedNotesProvider` see an empty list while loading. (`update` had to be
renamed `updateNote`, because `AsyncNotifier` already has an `update`
method.)

> **Optional / Advanced.** drift can return a `Stream` of query results
> (`.watch()` instead of `.get()`) so the UI updates whenever the table
> changes, from any code path. Also: indexes, joins, `drift`'s SQL files,
> and running the database on a background isolate
> (`NativeDatabase.createInBackground`, which the capstone uses).

---

## 5. Dates: formatting and sorting

`DateTime.toString()` is for developers. Users need text in their own
language, which `intl` provides:

```dart
// weeks/week08-persistence/lab/solution/lib/exercises/lecture_persistence.dart
String formatSaved(DateTime savedAt) {
  final day = DateFormat.yMMMd().format(savedAt);
  final time = DateFormat.Hm().format(savedAt);
  return 'Saved $day, $time';
}
```

`formatSaved(DateTime(2026, 10, 2, 14, 5))` gives
`Saved Oct 2, 2026, 14:05` in US English, the default locale. Other
skeleton constructors, for the same date:

| Constructor | Output (US English) |
|---|---|
| `DateFormat.yMMMMd()` | October 2, 2026 |
| `DateFormat.MMMEd()` | Fri, Oct 2 |
| `DateFormat.Hm()` | 14:05 |
| `DateFormat.jm()` | 2:05 PM |
| `DateFormat('dd/MM/yyyy')` | 02/10/2026 (an explicit pattern) |

The skeletons (`yMMMd`, `jm`, …) follow the locale; week 14 adds Amharic,
and they change with it. Formats that end in AM or PM put a narrow
no-break space (U+202F) before `AM`, so a widget test that looks for
`'2:05 PM'` with an ordinary space finds nothing. Parsing goes the other
way: `DateFormat('yyyy-MM-dd').parse(text)`, or `DateTime.parse` for
ISO-8601.

Sorting a list by date uses `compareTo`, which returns a negative number,
zero or a positive number:

```dart
// weeks/week08-persistence/lab/solution/lib/exercises/lecture_persistence.dart
List<Bookmark> newestFirst(List<Bookmark> bookmarks) =>
    [...bookmarks]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
```

`a.compareTo(b)` sorts oldest first; `b.compareTo(a)` sorts newest first.

A `DateTime` is a moment. drift stores it as a number of seconds and
gives it back in the phone's time zone; `toIso8601String` keeps the time
zone (`Z` for UTC). Convert to local time only for display, so that a
note written in Addis Ababa and read in Nairobi keeps its moment, not its
wall-clock digits.

---

## 6. FutureBuilder

`FutureBuilder` is Flutter's own way to render a `Future`: it rebuilds
with a *snapshot* each time the future makes progress.

```dart
// weeks/week08-persistence/lab/solution/lib/exercises/lecture_reading_tip.dart
class _ReadingTipScreenState extends State<ReadingTipScreen> {
  late final Future<String> _tip;
  int _likes = 0;

  @override
  void initState() {
    super.initState();
    _tip = widget.loadTip(); // ONCE, not in build
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FutureBuilder<String>(
          future: _tip,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Could not load the tip');
            }
            if (!snapshot.hasData) {
              return const CircularProgressIndicator();
            }
            return Text(snapshot.data!);
          },
        ),
        // ... a button that calls setState
      ],
    );
  }
}
```

The one rule: **create the future outside `build`.** `build` runs again
whenever anything changes (a `setState`, a new theme, a hot reload). A
future created in `build` starts a new load each time: the file is read
again, or the server is asked again, for every rebuild.
`ReloadingTipScreen` in `lecture_reading_tip.dart` has this error; its
test counts the loads.

Check `hasError` before `hasData`: a failed future has no data, so the
other order shows the progress indicator for ever.

`FutureBuilder` keeps the future inside one widget. For data that several
screens need, or that must be reloaded on request, use a provider
(week 5). Week 9 compares the two in detail.

---

## Common mistakes

1. **Creating the `Future` inside `build`** — the load starts again on
   every rebuild.
2. **Storing an enum by index** in preferences — change the order of the
   enum, and every user's setting changes.
3. **No default on a preferences read** — `null` on first launch.
4. **Changing a drift table without a migration** — the first query on
   the new column fails for every existing user, but not on a new
   install.
5. **Using the temporary directory for user data** — the system deletes
   it.
6. **Blocking the UI thread with database work** — use
   `createInBackground` (drift) or keep queries small.
7. **`DateTime.now()` inside code under test** — pass the time in.
8. **Comparing dates in different time zones** — compare moments, and
   convert to local time only for display.
9. **Trusting imported JSON** — validate shape and version; catch
   `FormatException`.
10. **A Flutter type in the domain model** — `ThemeMode` in a domain
    class makes the domain depend on Flutter; use a plain-Dart enum and
    convert it in the presentation layer.

## Industry note

Offline-first is the usual design for apps in markets with unreliable
networks: the local database is the source of truth for the UI, and the
network synchronises in the background. Week 9's REST layer writes into
the same kind of repository you built in this lab, and week 10's
Firestore keeps its own local cache. Migration errors are among the most
common problems after a release, because the developer's phone has a new
database and the users' phones have old ones. Write the migration, and a
test that starts from the old schema, before you ship a schema change.

## Before the next lecture

- Read *Fetch data from the internet*:
  https://docs.flutter.dev/cookbook/networking/fetch-data
- Install Docker Desktop or Podman if you can. Week 9 runs a REST server
  on your computer.

## Further reading

- JSON and serialisation: https://docs.flutter.dev/data-and-backend/serialization/json
- `json_serializable`: https://pub.dev/packages/json_serializable
- `shared_preferences`: https://pub.dev/packages/shared_preferences
- drift documentation: https://drift.simonbinder.eu — writes (insert,
  update, delete, upsert): https://drift.simonbinder.eu/dart_api/writes/
  — migrations: https://drift.simonbinder.eu/migrations/
- `intl` `DateFormat`: https://pub.dev/documentation/intl/latest/intl/DateFormat-class.html
- `FutureBuilder`: https://api.flutter.dev/flutter/widgets/FutureBuilder-class.html

## Key terms

All key terms of the course, in one list: [`guides/glossary.md`](../../guides/glossary.md).

- **serialisation** — turning an object into text or bytes that can be
  stored or sent, and back.
- **JSON** — a text format with objects, arrays, strings, numbers,
  booleans and `null`.
- **ISO-8601** — the standard text form of a date and time, such as
  `2026-10-02T14:05:00.000Z`.
- **generated code** — code that a tool such as `build_runner` writes
  from your annotations; you read it but do not edit it.
- **key–value storage** — storage that keeps one value under one name,
  such as `shared_preferences`.
- **default value** — the value a read returns when nothing is stored
  yet.
- **relational database** — data in tables with rows and columns,
  queried with SQL; SQLite on a phone.
- **primary key** — the column whose value is different in every row,
  such as a note's id.
- **query** — a statement that reads or changes rows: select, insert,
  update or delete.
- **upsert** — insert a row, or replace it when a row with the same
  primary key exists.
- **companion** — the class drift generates for inserts and updates, in
  which every field is optional.
- **schema** — the tables and columns of a database.
- **schema version** — the number of the schema; the app compares it
  with the number stored in the database file.
- **migration** — the code that changes an existing database from an old
  schema to the new one without losing its data.
- **locale** — the language and region that decide how dates and numbers
  are written.
- **snapshot** — the state of a future that `FutureBuilder` passes to its
  builder: waiting, with data, or with an error.
