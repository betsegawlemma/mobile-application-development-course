// Lab 3, Task 5 — the test that shows the assistant's ScheduleRow
// overflows on a narrow screen. It passes with the corrected widget.
import 'package:campus_companion/exercises/schedule_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a long course name does not overflow at 320 px', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: ScheduleRow(
              time: '08:30',
              course: 'Mobile Applications Development',
              room: 'Lab 3, Technology faculty',
            ),
          ),
        ),
      ),
    );

    // With the assistant's version: "A RenderFlex overflowed by ...
    // pixels on the right."
    expect(tester.takeException(), isNull);
    expect(find.text('Join'), findsOneWidget);
  });
}
