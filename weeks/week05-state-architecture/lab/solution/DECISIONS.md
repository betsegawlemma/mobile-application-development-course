# Bookmarks: three decisions (example answer for lab 5, Task 4)

This is one good answer, not the only one. See `EXIT_TASK.md`, "Task 4".

1. **The state is a `Set<String>` of bookmarked talk ids.** The talks
   themselves never change, so storing the ids is enough, and a set
   cannot hold the same id twice. It is app state, not ephemeral state:
   three widgets on two pages need it, so it lives in a provider
   (`bookmarksProvider`, a `Notifier` with one method, `toggle`).
2. **`BookmarkButton`, `BookmarkCount` and `SavedPage` watch it; only the
   button changes it.** Each widget that shows a bookmark calls
   `ref.watch` in `build`, so it rebuilds when the set changes. The
   button calls `ref.read(bookmarksProvider.notifier).toggle(id)` in
   `onPressed`, because a callback needs the value once, not a
   subscription.
3. **In Campus Companion it would be a feature folder
   `lib/features/bookmarks/`:** `Talk` in `domain/talk.dart` (a model,
   pure Dart); the notifier in `data/bookmarks_notifier.dart` (state and
   the methods that change it); `BookmarkButton` and `BookmarkCount` in
   `presentation/widgets/`, and `SavedPage` in
   `presentation/saved_screen.dart`.
