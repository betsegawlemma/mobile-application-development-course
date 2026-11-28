import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/note.dart';
import 'db/notes_database.dart';

part 'notes_repository.g.dart';

/// What the notes feature needs from storage. The notifier depends on this
/// interface; tests use [InMemoryNotesRepository], the app uses drift.
abstract interface class NotesRepository {
  Future<List<Note>> getAll();
  Future<void> upsert(Note note);
  Future<void> delete(String id);
}

class InMemoryNotesRepository implements NotesRepository {
  InMemoryNotesRepository([List<Note>? initial])
    : _notes = {for (final n in initial ?? const <Note>[]) n.id: n};

  final Map<String, Note> _notes;

  @override
  Future<List<Note>> getAll() async => _notes.values.toList();

  @override
  Future<void> upsert(Note note) async => _notes[note.id] = note;

  @override
  Future<void> delete(String id) async => _notes.remove(id);
}

/// Stores notes in SQLite through drift. Converts between the domain
/// [Note] and drift's generated [NoteRow] here, so nothing else in the app
/// knows the database exists.
class DriftNotesRepository implements NotesRepository {
  DriftNotesRepository(this._db);

  final NotesDatabase _db;

  // getAll is done for you: it is the worked example of a drift query.
  @override
  Future<List<Note>> getAll() async {
    final rows = await _db.select(_db.notes).get();
    return [for (final r in rows) _toDomain(r)];
  }

  // TODO(lab): Task 3a — implement upsert. It inserts a note whose id is
  // not in the table, and replaces the row of a note whose id is there.
  // Find the call in the drift documentation, "Writes (update, insert,
  // delete)": https://drift.simonbinder.eu/dart_api/writes/
  // test/features/notes/drift_notes_repository_test.dart is the
  // specification.
  @override
  Future<void> upsert(Note note) async {
    // Placeholder that uses _toRow so the analyser is quiet; replace it.
    _toRow(note);
  }

  // TODO(lab): Task 3b — write the test for delete first and see it fail.
  // Then implement delete: it removes the row with this id and leaves the
  // other rows.
  @override
  Future<void> delete(String id) async {}

  static Note _toDomain(NoteRow r) => Note(
    id: r.id,
    title: r.title,
    body: r.body,
    updatedAt: r.updatedAt,
    isPinned: r.isPinned,
  );

  static NotesCompanion _toRow(Note n) => NotesCompanion(
    id: Value(n.id),
    title: Value(n.title),
    body: Value(n.body),
    updatedAt: Value(n.updatedAt),
    isPinned: Value(n.isPinned),
  );
}

@riverpod
NotesDatabase notesDatabase(Ref ref) {
  final db = NotesDatabase.open();
  ref.onDispose(db.close);
  return db;
}

// TODO(lab): Task 3c — the app must keep notes after a restart: return the
// drift repository, built on notesDatabaseProvider.
@riverpod
NotesRepository notesRepository(Ref ref) {
  return InMemoryNotesRepository();
}
