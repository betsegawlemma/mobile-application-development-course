// Written test-first (TDD): these tests existed before
// NotesNotifier.duplicate did. Each describes one behaviour.

import 'package:campus_companion/features/notes/data/notes_notifier.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProviderContainer container;
  late Notes notifier;

  setUp(() {
    container = ProviderContainer.test();
    notifier = container.read(notesProvider.notifier);
  });

  test('duplicate creates a new note with "(copy)" appended to the title',
      () {
    final original = notifier.add(title: 'Plan', body: 'Body');

    final copy = notifier.duplicate(original.id);

    expect(copy, isNotNull);
    expect(copy!.title, 'Plan (copy)');
    expect(copy.body, 'Body');
    expect(copy.id, isNot(original.id));
  });

  test('the copy is unpinned even when the original is pinned', () {
    final original = notifier.add(title: 'Plan', body: '');
    notifier.togglePinned(original.id);

    final copy = notifier.duplicate(original.id)!;

    expect(copy.isPinned, isFalse);
  });

  test('duplicate uses the given time for updatedAt', () {
    final original = notifier.add(title: 'Plan', body: '', now: DateTime(2026, 1, 1));

    final copy = notifier.duplicate(original.id, now: DateTime(2026, 2, 2))!;

    expect(copy.updatedAt, DateTime(2026, 2, 2));
  });

  test('returns null and changes nothing for an unknown id', () {
    notifier.add(title: 'Plan', body: '');

    expect(notifier.duplicate('missing'), isNull);
    expect(container.read(notesProvider).length, 1);
  });
}
