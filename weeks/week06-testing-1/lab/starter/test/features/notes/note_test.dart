// Unit tests for the Note model (lab 6, Task 1). No widgets and no
// providers: Note is plain Dart.

import 'package:campus_companion/features/notes/domain/note.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // A small helper that builds a Note. Pass only what the test is about.
  Note note({String title = 't', String body = 'b'}) =>
      Note(id: 'n1', title: title, body: body, updatedAt: DateTime(2026));

  group('Note.isEmpty', () {
    // A finished example: arrange, act and assert.
    test('is false when only the title has text', () {
      final n = note(title: 'Shopping', body: '');
      expect(n.isEmpty, isFalse);
    });

    // TODO(lab): Task 1, step 1a — the arrange step is not finished. Change
    // the line `final n = note();` so that it builds the note that the
    // test name describes. Do not change the expect line.
    test('is true when the title and body contain only spaces and line breaks',
        () {
      final n = note();
      expect(n.isEmpty, isTrue);
    });
  });

  group('Note.preview', () {
    // TODO(lab): Task 1, step 1b — the expected value is missing. Replace
    // the empty string '' with the value that the rule in the lab README
    // gives.
    test('returns the first line of a body with two lines', () {
      expect(note(body: 'Milk\nBread').preview(), '');
    });

    // TODO(lab): Task 1, step 2 — your own tests for the rule for
    // preview() in the lab README. Choose the cases yourself. Include at
    // least one case at the exact boundary. Then run
    // tool/check_faults.sh.
  });
}
