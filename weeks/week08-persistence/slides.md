---
marp: true
theme: course
title: "Week 8 — Local persistence"
paginate: true
footer: "Mobile Applications Development · Week 8 · Betsegaw Lemma · AAU"
---

<!-- _class: lead -->
<!-- _paginate: false -->

# Local persistence

JSON · shared_preferences · drift · dates · FutureBuilder

Week 8 · Mobile Applications Development
B.Sc. Computer Science · Addis Ababa University

---

## Lecture topics

1. Where data lives on a phone
2. JSON and generated serialisation
3. Preferences with `shared_preferences`
4. A database with `drift`; migrations
5. Dates: formatting and sorting
6. `FutureBuilder`

---

<!-- _class: lead -->

# 1 · Where data lives on a phone

---

## Pick the storage for the data

| Storage | Package | Suited to |
|---|---|---|
| Key–value | `shared_preferences` | small settings and flags |
| Files | `dart:io` + `path_provider` | documents, images, exports |
| SQLite | `drift` | structured, growing, queryable data |
| Secure storage | `flutter_secure_storage` | tokens and secrets |

- The documents directory stays and is backed up; the temporary directory can be cleared
- Campus Companion in week 8: settings → preferences · About → bundled JSON · notes → SQLite

---

<!-- _class: lead -->

# 2 · JSON

---

## The format, and Dart's view of it

```json
{ "id": "b1", "title": "JSON and serialization", "savedAt": "2026-10-02T14:05:00.000", "isRead": false }
```

- Objects, arrays, strings, numbers, booleans, null
- **No date type**: the convention is an ISO-8601 string
- `jsonDecode` gives `Map<String, dynamic>` / `List<dynamic>`: every access is a cast

---

## What a conversion does (written by hand)

```dart
// lab/solution/lib/exercises/lecture_persistence.dart
Map<String, dynamic> toJson() => {
  'id': id, 'title': title, 'url': url,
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

One entry per field · dates become strings · every read is a cast

---

## Generated: freezed + json_serializable

```dart
// lab/solution/lib/features/notes/domain/note.dart
part 'note.freezed.dart';
part 'note.g.dart';

@freezed
abstract class Note with _$Note {
  const factory Note({ … }) = _Note;
  const Note._();

  factory Note.fromJson(Map<String, dynamic> json) => _$NoteFromJson(json);
}
```

`note.g.dart` holds `_$NoteFromJson` and `_$NoteToJson`: the same kind of code as the bookmark
Generated files are committed; run `build_runner` only after changing an annotated class

---

## A document with a format and a version

```dart
// lab/solution/lib/exercises/lecture_persistence.dart
static List<Bookmark> decode(String source) {
  final decoded = jsonDecode(source); // throws FormatException for bad JSON
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('A reading list is a JSON object');
  }
  if (decoded['format'] != format) { throw FormatException(…); }
  if (decoded['version'] != version) { throw FormatException(…); }
  final items = decoded['bookmarks'];
  if (items is! List) { throw const FormatException(…); }
  return [for (final item in items) Bookmark.fromJson(item as Map<String, dynamic>)];
}
```

Never trust input from a clipboard, a file or the network: check the shape and the version.

---

<!-- _class: lead -->

# 3 · Preferences

---

## shared_preferences

```dart
// lab/solution/lib/exercises/lecture_persistence.dart
ReadingPrefs load() {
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

- `String`, `int`, `double`, `bool`, `List<String>` only
- Store the enum **name**, not the index
- Every read has a default: a missing key is normal on first launch

---

<!-- _class: pause -->

## What goes wrong?

```dart
enum ListDensity { comfortable, compact }

await prefs.setInt('density', ListDensity.compact.index);   // 1
// next release: enum ListDensity { comfortable, cosy, compact }
```

A user chose *compact*. What does the app show after the update?

---

## The domain stays plain Dart

```dart
// lab/solution/lib/features/settings/domain/settings.dart
enum AppThemeMode { system, light, dark }

// lab/solution/lib/app.dart
ThemeMode toThemeMode(AppThemeMode mode) => switch (mode) {
  AppThemeMode.system => ThemeMode.system,
  AppThemeMode.light => ThemeMode.light,
  AppThemeMode.dark => ThemeMode.dark,
};
```

`ThemeMode` is a Flutter type; the domain does not import Flutter (week 5)
No `default` in the `switch`: a new enum value is reported by the analyser

---

<!-- _class: lead -->

# 4 · A database with drift

---

## Why a database for notes

- Notes grow, are edited one at a time, will be searched and sorted
- Rewriting one JSON file on every change becomes slow as it grows
- SQLite is built into Android and iOS
- **drift**: a typed Dart layer: schema in Dart, generated row classes, query builder, migrations, streams

---

## The schema

```dart
// lab/solution/lib/exercises/lecture_persistence.dart
@DataClassName('BookmarkRow')
class Bookmarks extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get url => text()();
  DateTimeColumn get savedAt => dateTime()();
  // Added in schema version 2
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
```

Generated: `BookmarkRow` (a row), `BookmarksCompanion` (insert/update, every field optional).

---

## Queries

```dart
// lab/solution/lib/exercises/lecture_persistence.dart
final query = _db.select(_db.bookmarks)
  ..orderBy([(t) => OrderingTerm.desc(t.savedAt)]);
final rows = await query.get();

_db.into(_db.bookmarks).insert(_toRow(b));            // fails if the id exists

(_db.update(_db.bookmarks)..where((t) => t.id.equals(id)))
    .write(const BookmarksCompanion(isRead: Value(true)));

(_db.delete(_db.bookmarks)..where((t) => t.isRead.equals(true))).go();
```

Upsert (insert, or replace when the key exists): a separate call. You find it in the drift docs in the lab.

---

## Testing storage

| Layer | How |
|---|---|
| Notifier | `notesRepositoryProvider.overrideWithValue(InMemoryNotesRepository())`: fast |
| drift repository | `NativeDatabase.memory()`: real SQLite, no files |
| preferences | `SharedPreferences.setMockInitialValues({})` |
| "stays after a restart" | two `ProviderContainer`s sharing one repository |

drift tests run SQLite on **your computer**: Linux uses `test/sqlite_test_support.dart`; Windows and macOS use the system's SQLite (see `guides/troubleshooting.md`).

---

## Migrations: users keep their data

```dart
// lab/solution/lib/exercises/lecture_persistence.dart
@override
int get schemaVersion => 2;

@override
MigrationStrategy get migration => MigrationStrategy(
  onCreate: (m) => m.createAll(),
  onUpgrade: (m, from, to) async {
    if (from < 2) {
      await m.addColumn(bookmarks, bookmarks.isRead);
    }
  },
);
```

No database: `onCreate` · older `user_version`: `onUpgrade(from, to)` once · then the new number is stored

---

<!-- _class: pause -->

## Which lines run?

The app is at `schemaVersion` 3, with two steps: `if (from < 2)` adds `isRead`, `if (from < 3)` adds `tag`.

- Phone A has a version-1 database.
- Phone B has a version-2 database.
- Phone C installs the app for the first time.

Which `addColumn` lines run on each phone?

---

## The notifier becomes asynchronous

```dart
// lab/solution/lib/features/notes/data/notes_notifier.dart
@riverpod
class Notes extends _$Notes {
  @override
  Future<List<Note>> build() async => List.unmodifiable(await _repo.getAll());

  Future<Note> add({…}) async {
    final note = Note(…);
    await _repo.upsert(note);                                    // write first
    state = AsyncData(List.unmodifiable([..._current, note]));   // then publish
    return note;
  }
}
```

`state` is now `AsyncValue<List<Note>>` · `sortedNotes` reads `.value`
`update` renamed `updateNote`: `AsyncNotifier` already has `update`

---

<!-- _class: lead -->

# 5 · Dates

---

## Format with intl; sort with compareTo

```dart
// lab/solution/lib/exercises/lecture_persistence.dart
String formatSaved(DateTime savedAt) {
  final day = DateFormat.yMMMd().format(savedAt);   // Oct 2, 2026
  final time = DateFormat.Hm().format(savedAt);     // 14:05
  return 'Saved $day, $time';
}

List<Bookmark> newestFirst(List<Bookmark> bookmarks) =>
    [...bookmarks]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
```

Skeletons (`yMMMd`, `Hm`, `jm`, …) follow the locale (week 14: Amharic)
`jm` puts a narrow no-break space before AM/PM: careful in `find.text`
`a.compareTo(b)`: oldest first · `b.compareTo(a)`: newest first

---

<!-- _class: lead -->

# 6 · FutureBuilder

---

## FutureBuilder

```dart
// lab/solution/lib/exercises/lecture_reading_tip.dart
late final Future<String> _tip;

@override
void initState() {
  super.initState();
  _tip = widget.loadTip(); // ONCE, not in build
}

// in build:
FutureBuilder<String>(
  future: _tip,
  builder: (context, snapshot) {
    if (snapshot.hasError) return const Text('Could not load the tip');
    if (!snapshot.hasData) return const CircularProgressIndicator();
    return Text(snapshot.data!);
  },
)
```

---

<!-- _class: pause -->

## How many loads?

```dart
// lab/solution/lib/exercises/lecture_reading_tip.dart (ReloadingTipScreen)
FutureBuilder<String>(
  future: widget.loadTip(), // a new future on every build
  builder: …,
),
TextButton(
  onPressed: () => setState(() => _likes++),
  child: Text('Useful ($_likes)'),
),
```

The screen opens, the tip appears, and the user taps *Useful* three times. How many times is `loadTip` called?

---

## FutureBuilder or a provider?

- `FutureBuilder`: the future belongs to **one** widget; good for a one-off load (the About page)
- A provider (week 5): data that several screens need, or that must be reloaded (events, notes)
- Week 9 compares `FutureBuilder` and `AsyncValue` in detail

---

## Lab topics

1. `NotesJson.encode` / `decode`; read the generated `note.g.dart`
2. `SharedPrefsSettingsRepository.load` / `save`; your own design: where to store registrations
3. drift: `upsert` from the documentation; **test first** for `delete`; read the migration
4. `DateFormat` in the card and the detail; sort events by date
5. `FutureBuilder` on the About screen
6. Extra task: a migration that adds a `colour` column

Two TA checkpoints: after Task 3 and after Task 5. A shorter lab because of the mid exam.

---

## Before the next lecture

- Read *Fetch data from the internet* (docs.flutter.dev/cookbook/networking/fetch-data)
- Install Docker Desktop or Podman if you can: week 9 runs a local REST server

---

<!-- _class: lead -->
<!-- _paginate: false -->

# Questions?

Notes, lab and quiz: github.com/betsegawlemma/mobile-application-development-course
