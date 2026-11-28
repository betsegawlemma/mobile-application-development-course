import 'package:campus_companion/exercises/star_rating.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Builds a StarRating with [value]; every reported rating is added to
  /// [reported].
  Future<void> pumpRating(
    WidgetTester tester,
    int value,
    List<int> reported,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StarRating(value: value, onChanged: reported.add),
          ),
        ),
      ),
    );
  }

  /// The semantics node that a screen reader reads as "Rate n of 5". The
  /// text may be a label (Semantics) or a tooltip (IconButton, Tooltip).
  SemanticsFinder star(int n) => find.semantics.byPredicate(
    (node) => node.label == 'Rate $n of 5' || node.tooltip == 'Rate $n of 5',
    describeMatch: (_) => 'a node read as "Rate $n of 5"',
  );

  testWidgets('shows the value as filled stars', (tester) async {
    await pumpRating(tester, 3, []);
    expect(find.byIcon(Icons.star), findsNWidgets(3));
    expect(find.byIcon(Icons.star_border), findsNWidgets(2));
  });

  testWidgets('a screen reader can find each star and activate star 4', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final reported = <int>[];
    await pumpRating(tester, 0, reported);

    for (var n = 1; n <= 5; n++) {
      expect(star(n), findsOne);
    }
    // The same action a screen reader performs on a double tap.
    tester.semantics.tap(star(4));
    await tester.pump();
    expect(reported, [4]);
    semantics.dispose();
  });

  testWidgets('touching star 2 reports 2', (tester) async {
    final reported = <int>[];
    await pumpRating(tester, 0, reported);

    // The second star from the left, whichever widget draws it.
    await tester.tap(find.byIcon(Icons.star_border).at(1));
    await tester.pump();
    expect(reported, [2]);
  });

  testWidgets('every star is a large enough, labelled touch target', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpRating(tester, 2, []);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  // TODO(lab): Task 6 — add a test for the way you chose to clear the
  // rating. Write it before you write the code, and see it fail.
}
