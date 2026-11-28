// Lab 6, Task 3 — tests for seatsLabel that check each part of the rule,
// including both boundaries (0/1 and 5/6). They replace the assistant's
// tests in lab/ai_answers/seats_label_tests.md.
// tool/check_faults.sh seats runs this file against faulty versions.

import 'package:campus_companion/exercises/seats_label.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('seatsLabel', () {
    test('is Full when no seats are left', () {
      expect(seatsLabel(0), 'Full');
    });

    test('is Full for a negative number', () {
      expect(seatsLabel(-2), 'Full');
    });

    test('says almost full from 1 seat', () {
      expect(seatsLabel(1), 'Almost full (1 left)');
    });

    test('says almost full up to and including 5 seats', () {
      expect(seatsLabel(5), 'Almost full (5 left)');
    });

    test('gives the number of seats from 6 seats', () {
      expect(seatsLabel(6), '6 seats');
    });

    test('gives the number of seats for large numbers', () {
      expect(seatsLabel(250), '250 seats');
    });
  });
}
