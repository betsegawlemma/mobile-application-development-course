// Week 6 lecture example — the tests that the notes and slides show.
// The code under test is lib/exercises/lecture_testing.dart.

import 'package:campus_companion/exercises/lecture_testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockQuoteRepository extends Mock implements QuoteRepository {}

/// A hand-written fake: a working, in-memory QuoteRepository. It gives its
/// quotes in turn and counts how often it was asked.
class FakeQuoteRepository implements QuoteRepository {
  FakeQuoteRepository(this.quotes);

  final List<String> quotes;
  int calls = 0;

  @override
  Future<String> today() async {
    final quote = quotes[calls % quotes.length];
    calls++;
    return quote;
  }
}

void main() {
  // -------------------------------------------------------------------------
  // Unit tests: cases chosen from the rule, including the boundary.
  // -------------------------------------------------------------------------
  group('badgeText', () {
    test('is empty when there is nothing to show', () {
      expect(badgeText(0), '');
    });

    test('is the count for a small count', () {
      expect(badgeText(7), '7');
    });

    test('is the count when the count is exactly max', () {
      expect(badgeText(99), '99');
    });

    test('is max followed by + when the count is one more than max', () {
      expect(badgeText(100), '99+');
    });

    test('uses the max that the caller gives', () {
      expect(badgeText(10, max: 9), '9+');
    });
  });

  // -------------------------------------------------------------------------
  // Provider tests with a mock repository.
  // -------------------------------------------------------------------------
  group('quoteProvider', () {
    late MockQuoteRepository repo;
    late ProviderContainer container;

    setUp(() {
      repo = MockQuoteRepository();
      container = ProviderContainer.test(
        overrides: [quoteRepositoryProvider.overrideWithValue(repo)],
        retry: (retryCount, error) => null, // no automatic retries in tests
      );
    });

    test('gives the quote from the repository and asks once', () async {
      when(() => repo.today()).thenAnswer((_) async => 'Test early.');

      final quote = await container.read(quoteProvider.future);

      expect(quote, 'Test early.');
      verify(() => repo.today()).called(1);
    });

    test('a failing repository makes the provider an AsyncError', () async {
      when(() => repo.today())
          .thenAnswer((_) async => throw Exception('offline'));

      final sub = container.listen(quoteProvider, (_, _) {}); // keep alive
      await expectLater(container.read(quoteProvider.future), throwsException);

      expect(container.read(quoteProvider), isA<AsyncError<String>>());
      sub.close();
    });
  });

  // -------------------------------------------------------------------------
  // Provider tests with a hand-written fake instead of a mock.
  // -------------------------------------------------------------------------
  group('quoteProvider with a fake', () {
    test('gives the next quote after invalidate', () async {
      final fake = FakeQuoteRepository(['First.', 'Second.']);
      final container = ProviderContainer.test(
        overrides: [quoteRepositoryProvider.overrideWithValue(fake)],
      );

      expect(await container.read(quoteProvider.future), 'First.');
      container.invalidate(quoteProvider);
      expect(await container.read(quoteProvider.future), 'Second.');
      expect(fake.calls, 2);
    });
  });

  // -------------------------------------------------------------------------
  // Widget tests: loading, data, error and a snackbar.
  // -------------------------------------------------------------------------
  group('QuotePage', () {
    late MockQuoteRepository repo;

    setUp(() => repo = MockQuoteRepository());

    Widget page() => ProviderScope(
          overrides: [quoteRepositoryProvider.overrideWithValue(repo)],
          retry: (retryCount, error) => null,
          child: const MaterialApp(home: QuotePage()),
        );

    testWidgets('shows a spinner, then the quote', (tester) async {
      when(() => repo.today()).thenAnswer((_) async => 'Test early.');

      await tester.pumpWidget(page());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.text('Test early.'), findsOneWidget);
    });

    testWidgets('shows a message when the repository fails', (tester) async {
      when(() => repo.today())
          .thenAnswer((_) async => throw Exception('offline'));

      await tester.pumpWidget(page());
      await tester.pumpAndSettle();

      expect(find.textContaining('No quote today'), findsOneWidget);
    });

    testWidgets('Save shows a snackbar', (tester) async {
      when(() => repo.today()).thenAnswer((_) async => 'Test early.');
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Save'));
      await tester.pump(); // one frame: the snackbar starts to appear

      expect(find.text('Quote saved'), findsOneWidget);
    });
  });
}
