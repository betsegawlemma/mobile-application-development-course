// Week 6 lecture example — code to practise testing on. The notes and
// slides show its tests (test/exercises/lecture_testing_test.dart). Each
// lab task is similar to one part, but not the same:
//
//   badgeText(): a pure function with a rule   <->  Note.preview  (lab Task 1)
//   QuoteRepository: an interface to mock      <->  EventsRepository
//   quoteProvider: a Future provider           <->  eventsProvider (lab Task 4)
//   QuotePage: loading, data, error, snackbar  <->  EventDetailScreen
//                                                   (lab Task 5)
//
// Run it on its own:
//   flutter run -d chrome -t lib/exercises/lecture_testing.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lecture_testing.g.dart';

void main() => runApp(
      const ProviderScope(child: MaterialApp(home: QuotePage())),
    );

// ---------------------------------------------------------------------------
// A pure function, specified by a rule:
//
//   badgeText() gives the text of a notification badge. For a count of
//   0 or less it is empty (no badge). For a count from 1 to [max] it is
//   the count. For a count above [max] it is [max] followed by '+'.
// ---------------------------------------------------------------------------

String badgeText(int count, {int max = 99}) {
  if (count <= 0) return '';
  if (count <= max) return '$count';
  return '$max+';
}

// ---------------------------------------------------------------------------
// A dependency behind an interface, so that tests can replace it.
// ---------------------------------------------------------------------------

abstract interface class QuoteRepository {
  Future<String> today();
}

class LocalQuoteRepository implements QuoteRepository {
  @override
  Future<String> today() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return 'Read the error message first.';
  }
}

@riverpod
QuoteRepository quoteRepository(Ref ref) => LocalQuoteRepository();

/// The quote of the day. Cached until it is invalidated.
@riverpod
Future<String> quote(Ref ref) => ref.watch(quoteRepositoryProvider).today();

// ---------------------------------------------------------------------------
// A screen with three states and a button.
// ---------------------------------------------------------------------------

class QuotePage extends ConsumerWidget {
  const QuotePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quoteAsync = ref.watch(quoteProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Quote of the day')),
      body: Center(
        child: quoteAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (error, _) => Text('No quote today: $error'),
          data: (quote) => Padding(
            padding: const EdgeInsets.all(16),
            child: Text(quote, textAlign: TextAlign.center),
          ),
        ),
      ),
      floatingActionButton: quoteAsync.hasValue
          ? FloatingActionButton(
              tooltip: 'Save',
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Quote saved')),
              ),
              child: const Icon(Icons.bookmark_add),
            )
          : null,
    );
  }
}
