// Lab Task 6 — Your own design: a star rating.
//
// The requirement:
//
//   StarRating shows five stars. Star N is filled (Icons.star) when N is
//   at most `value`, and empty (Icons.star_border) otherwise. Touching
//   star N reports N through `onChanged`. The user can also clear the
//   rating, which reports 0. A screen reader reads each star as
//   "Rate N of 5" and can activate it, and each star is a touch target
//   of at least 48 x 48 logical pixels.
//
// Decide (1) which widget detects the touch and (2) how the user clears
// the rating. Write both decisions with a reason in DECISIONS.md, then
// implement them.
//
// Run it:  flutter run -t lib/exercises/star_rating.dart
// Test it: flutter test test/exercises/star_rating_test.dart

import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: RatingDemo()));

class StarRating extends StatelessWidget {
  const StarRating({required this.value, required this.onChanged, super.key});

  /// The current rating, from 0 (no rating) to 5.
  final int value;

  /// Called with the new rating, from 0 to 5.
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    // TODO(lab): Task 6 — replace these placeholder stars with your design.
    // The requirement is at the top of this file; the given tests are in
    // test/exercises/star_rating_test.dart.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.filled(5, const Icon(Icons.star_border)),
    );
  }
}

/// A page to try the widget: it keeps the rating in its own state.
class RatingDemo extends StatefulWidget {
  const RatingDemo({super.key});

  @override
  State<RatingDemo> createState() => _RatingDemoState();
}

class _RatingDemoState extends State<RatingDemo> {
  int _rating = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rate the event')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StarRating(
              value: _rating,
              onChanged: (v) => setState(() => _rating = v),
            ),
            Text('Rating: $_rating'),
          ],
        ),
      ),
    );
  }
}
