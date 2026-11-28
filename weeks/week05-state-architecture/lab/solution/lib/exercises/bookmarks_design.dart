// Lab Task 4 — Your own design: bookmarks.
//
// A small app with a list of talks. The requirement:
//
//   The bookmark count in the app bar, the icon on each talk and the
//   Saved page always agree. A bookmark stays when the user opens Saved
//   and comes back.
//
// Decide what the state is, where it lives and which widgets watch it.
// Write your decisions in DECISIONS.md, then implement them.
//
// Run it:  flutter run -d chrome -t lib/exercises/bookmarks_design.dart
// Test it: flutter test test/exercises/bookmarks_design_test.dart
//
// This file is one possible answer. The decisions are explained in
// lab/solution/DECISIONS.md.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bookmarks_design.g.dart';

void main() => runApp(const ProviderScope(child: BookmarksApp()));

class Talk {
  const Talk({required this.id, required this.title});

  final String id;
  final String title;
}

const talks = [
  Talk(id: 't1', title: 'Flutter on low-cost phones'),
  Talk(id: 't2', title: 'Amharic text input'),
  Talk(id: 't3', title: 'Testing with fakes'),
  Talk(id: 't4', title: 'Offline-first apps'),
];

// Decision 1: the state is the set of bookmarked talk ids. A set cannot
// hold an id twice, and the talks themselves do not change.
// Decision 2: it is app state, so it lives in a provider, not in a widget.
@riverpod
class Bookmarks extends _$Bookmarks {
  @override
  Set<String> build() => const {};

  void toggle(String talkId) {
    state = state.contains(talkId)
        ? {for (final id in state) if (id != talkId) id}
        : {...state, talkId};
  }
}

class BookmarksApp extends StatelessWidget {
  const BookmarksApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'Talks', home: TalksPage());
  }
}

class TalksPage extends StatelessWidget {
  const TalksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Talks'),
        actions: [
          const BookmarkCount(),
          IconButton(
            tooltip: 'Saved',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SavedPage()),
            ),
          ),
        ],
      ),
      body: ListView(
        children: [
          for (final talk in talks)
            ListTile(
              title: Text(talk.title),
              trailing: BookmarkButton(talk: talk),
            ),
        ],
      ),
    );
  }
}

// Decision 3: every widget that shows a bookmark watches the provider;
// the button changes it with ref.read in its callback.
class BookmarkButton extends ConsumerWidget {
  const BookmarkButton({required this.talk, super.key});

  final Talk talk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(bookmarksProvider).contains(talk.id);
    return IconButton(
      tooltip: saved ? 'Remove bookmark' : 'Bookmark',
      icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
      onPressed: () => ref.read(bookmarksProvider.notifier).toggle(talk.id),
    );
  }
}

class BookmarkCount extends ConsumerWidget {
  const BookmarkCount({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(bookmarksProvider).length;
    return Center(child: Text('Bookmarks: $count'));
  }
}

class SavedPage extends ConsumerWidget {
  const SavedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(bookmarksProvider);
    final saved = talks.where((t) => ids.contains(t.id)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: saved.isEmpty
          ? const Center(child: Text('No bookmarks yet.'))
          : ListView(
              children: [
                for (final talk in saved)
                  ListTile(
                    title: Text(talk.title),
                    trailing: BookmarkButton(talk: talk),
                  ),
              ],
            ),
    );
  }
}
