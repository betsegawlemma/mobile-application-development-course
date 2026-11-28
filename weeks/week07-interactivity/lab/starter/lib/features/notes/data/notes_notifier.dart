import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/note.dart';

part 'notes_notifier.g.dart';

/// The list of notes and the operations on it.
///
/// A Notifier owns mutable state and exposes methods that replace it. The
/// state is an *unmodifiable* list: every change builds a new list and
/// assigns it to `state`, which is how Riverpod knows to notify listeners.
/// Mutating the list in place (`state.add(...)`) would change nothing on
/// screen — and here it throws, so the mistake is caught immediately.
@riverpod
class Notes extends _$Notes {
  int _nextId = 1;

  @override
  List<Note> build() => const [];

  /// Adds a note and returns it (so callers can navigate to it).
  Note add({required String title, required String body, DateTime? now}) {
    final note = Note(
      id: 'n${_nextId++}',
      title: title,
      body: body,
      updatedAt: now ?? DateTime.now(),
    );
    state = List.unmodifiable([...state, note]);
    return note;
  }

  void update(Note updated, {DateTime? now}) {
    state = List.unmodifiable([
      for (final note in state)
        if (note.id == updated.id)
          updated.copyWith(updatedAt: now ?? DateTime.now())
        else
          note,
    ]);
  }

  void remove(String id) {
    state = List.unmodifiable(state.where((n) => n.id != id));
  }

  /// Puts a previously removed note back (used by "Undo" after a swipe).
  // TODO(lab): Task 1b — add the note back unless a note with that id
  // already exists.
  void restore(Note note) {}

  /// Copies a note as a new, unpinned note titled '<title> (copy)'.
  /// Returns null when [id] does not exist.
  Note? duplicate(String id, {DateTime? now}) {
    final original = state.where((n) => n.id == id).firstOrNull;
    if (original == null) return null;
    return add(
      title: '${original.title} (copy)',
      body: original.body,
      now: now,
    );
  }

  void togglePinned(String id) {
    state = List.unmodifiable([
      for (final note in state)
        if (note.id == id) note.copyWith(isPinned: !note.isPinned) else note,
    ]);
  }
}

/// Derived state: pinned first, then most recently updated. Recomputed
/// only when [notesProvider] changes.
@riverpod
List<Note> sortedNotes(Ref ref) {
  final notes = [...ref.watch(notesProvider)];
  notes.sort((a, b) {
    if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
    return b.updatedAt.compareTo(a.updatedAt);
  });
  return notes;
}

/// One note by id, or null. A family provider.
@riverpod
Note? noteById(Ref ref, String id) {
  return ref.watch(notesProvider).where((n) => n.id == id).firstOrNull;
}
