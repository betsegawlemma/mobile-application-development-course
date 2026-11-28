import 'dart:convert'; // ignore: unused_import — used from Task 1

import '../domain/note.dart';

/// Export and import notes as a JSON document:
/// `{"version": 1, "notes": [ {...}, {...} ]}`.
// TODO(lab): Task 1b — encode writes the document above, indented so that
// a person can read it. decode reads it back and throws a FormatException
// with a clear message for text that is not a JSON object, a different
// version, or a "notes" value that is not a list.
// test/features/notes/notes_json_test.dart is the specification.
abstract final class NotesJson {
  static const version = 1;

  static String encode(List<Note> notes) {
    throw UnimplementedError();
  }

  static List<Note> decode(String source) {
    throw UnimplementedError();
  }
}
