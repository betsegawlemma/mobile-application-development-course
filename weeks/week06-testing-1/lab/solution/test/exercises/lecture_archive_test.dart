// Week 6 live coding — the tests for Memos.archive, written before the
// method, one at a time (see the speaker notes in slides.md). The code is
// lib/exercises/lecture_archive.dart.

import 'package:campus_companion/exercises/lecture_archive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProviderContainer container;
  late Memos memos;

  setUp(() {
    container = ProviderContainer.test();
    memos = container.read(memosProvider.notifier);
  });

  test('archive stores the given time as archivedAt', () {
    final memo = memos.add('Buy a notebook');

    memos.archive(memo.id, now: DateTime(2026, 3, 1));

    final archived = container.read(memosProvider).single;
    expect(archived.archivedAt, DateTime(2026, 3, 1));
    expect(archived.isArchived, isTrue);
  });

  test('archive unpins a pinned memo', () {
    final memo = memos.add('Buy a notebook');
    memos.togglePinned(memo.id);

    memos.archive(memo.id);

    expect(container.read(memosProvider).single.isPinned, isFalse);
  });

  test('archive leaves the other memos unchanged', () {
    final first = memos.add('First');
    final second = memos.add('Second');

    memos.archive(first.id);

    expect(container.read(memosProvider).last, second);
  });

  test('archive returns false and changes nothing for an unknown id', () {
    memos.add('Buy a notebook');
    final before = container.read(memosProvider);

    expect(memos.archive('missing'), isFalse);
    expect(container.read(memosProvider), same(before));
  });
}
