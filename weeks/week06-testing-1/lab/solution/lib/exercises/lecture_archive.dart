// Week 6 live coding — test-driven development of Memos.archive.
//
// This file is the END state of the live coding. The instructor deletes
// `archive` and its tests before the lecture and writes them again, test
// first (the script is in the speaker notes of slides.md). The lab task
// (Notes.duplicate) is similar, but not the same.
//
// The tests are in test/exercises/lecture_archive_test.dart.

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lecture_archive.freezed.dart';
part 'lecture_archive.g.dart';

@freezed
abstract class Memo with _$Memo {
  const factory Memo({
    required String id,
    required String text,
    @Default(false) bool isPinned,
    DateTime? archivedAt,
  }) = _Memo;

  const Memo._();

  bool get isArchived => archivedAt != null;
}

@riverpod
class Memos extends _$Memos {
  int _nextId = 1;

  @override
  List<Memo> build() => const [];

  Memo add(String text) {
    final memo = Memo(id: 'm${_nextId++}', text: text);
    state = List.unmodifiable([...state, memo]);
    return memo;
  }

  void togglePinned(String id) =>
      _replace(id, (m) => m.copyWith(isPinned: !m.isPinned));

  /// Archives a memo: it is unpinned and [now] (or the current time) is
  /// stored as `archivedAt`. Returns false, and changes nothing, when
  /// [id] does not exist.
  bool archive(String id, {DateTime? now}) {
    if (!state.any((m) => m.id == id)) return false;
    _replace(
      id,
      (m) => m.copyWith(isPinned: false, archivedAt: now ?? DateTime.now()),
    );
    return true;
  }

  // Written in the refactor step: togglePinned and archive both replace
  // one memo by a changed copy.
  void _replace(String id, Memo Function(Memo) change) {
    state = List.unmodifiable([
      for (final m in state)
        if (m.id == id) change(m) else m,
    ]);
  }
}
