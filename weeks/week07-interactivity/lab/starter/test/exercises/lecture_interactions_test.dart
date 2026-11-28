import 'package:campus_companion/exercises/lecture_interactions.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  group('ErrandsPage', () {
    testWidgets('swipe right completes an errand and Undo puts it back', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ErrandsPage()));

      await tester.drag(find.text('Pay the lab fee'), const Offset(500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Pay the lab fee'), findsNothing);
      expect(find.text('Done: Pay the lab fee'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      // Back at its old place: between the first and the third errand.
      final ys = [
        'Return library books',
        'Pay the lab fee',
        'Print the lab report',
      ].map((t) => tester.getCenter(find.text(t)).dy).toList();
      expect(ys[0] < ys[1] && ys[1] < ys[2], isTrue);
    });

    testWidgets('long-press drag onto the zone marks the errand urgent', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ErrandsPage()));

      // Press, wait longer than the long-press time, move over the
      // target, release.
      final start = tester.getCenter(find.text('Print the lab report'));
      final target = tester.getCenter(find.text('Drop here to mark urgent'));
      final gesture = await tester.startGesture(start);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await gesture.moveTo(target);
      await tester.pump();
      expect(find.text('Release to mark urgent'), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text('urgent'), findsOneWidget);
      expect(find.text('Print the lab report'), findsOneWidget);
    });

    testWidgets('the zone refuses an errand that is already urgent', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const ErrandsPage()));

      Future<TestGesture> holdOverZone(String title) async {
        final gesture = await tester.startGesture(
          tester.getCenter(find.text(title)),
        );
        await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
        await gesture.moveTo(tester.getCenter(find.byType(UrgentZone)));
        await tester.pump();
        return gesture;
      }

      final first = await holdOverZone('Pay the lab fee');
      await first.up();
      await tester.pumpAndSettle();
      expect(find.text('urgent'), findsOneWidget);

      final second = await holdOverZone('Pay the lab fee');
      expect(find.text('Already urgent'), findsOneWidget);
      await second.up();
      await tester.pumpAndSettle();
      expect(find.text('urgent'), findsOneWidget);
    });
  });

  group('CampusMapCard', () {
    testWidgets('has a label for screen readers and reacts to a tap', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(wrap(const CampusMapCard()));

      await tester.tap(find.bySemanticsLabel('Open the campus map'));
      await tester.pump();
      expect(find.text('1'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('RoomBookingForm', () {
    test('validateRoom', () {
      expect(RoomBookingForm.validateRoom(''), 'Enter a room');
      expect(RoomBookingForm.validateRoom('B12'), isNull);
      expect(
        RoomBookingForm.validateRoom('12B'),
        'Use a letter and a number, such as B12',
      );
    });

    test('validatePeople at the limits', () {
      expect(RoomBookingForm.validatePeople('0'), 'From 1 to 20');
      expect(RoomBookingForm.validatePeople('1'), isNull);
      expect(RoomBookingForm.validatePeople('20'), isNull);
      expect(RoomBookingForm.validatePeople('21'), 'From 1 to 20');
      expect(RoomBookingForm.validatePeople('x'), 'Enter a number');
    });

    FilledButton book(WidgetTester tester) =>
        tester.widget<FilledButton>(find.byType(FilledButton));
    double bookedOpacity(WidgetTester tester) => tester
        .widget<AnimatedOpacity>(
          find.ancestor(
            of: find.text('Booked'),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    testWidgets('Book is enabled only when both fields are valid', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const RoomBookingForm()));
      expect(book(tester).onPressed, isNull);
      // No message before the user has touched a field.
      expect(find.text('Enter a room'), findsNothing);

      await tester.enterText(find.widgetWithText(TextField, 'Room'), 'B12');
      await tester.pump();
      expect(book(tester).onPressed, isNull);

      await tester.enterText(find.widgetWithText(TextField, 'People'), '4');
      await tester.pump();
      expect(book(tester).onPressed, isNotNull);
    });

    testWidgets('a wrong room shows a message after interaction', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const RoomBookingForm()));

      await tester.enterText(find.widgetWithText(TextField, 'Room'), '12B');
      await tester.pump();

      expect(
        find.text('Use a letter and a number, such as B12'),
        findsOneWidget,
      );
    });

    testWidgets('Next moves focus to People', (tester) async {
      await tester.pumpWidget(wrap(const RoomBookingForm()));
      await tester.enterText(find.widgetWithText(TextField, 'Room'), 'B12');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();

      final people = tester.widget<TextField>(
        find.widgetWithText(TextField, 'People'),
      );
      expect(people.focusNode!.hasFocus, isTrue);
    });

    testWidgets('Booked fades in after booking', (tester) async {
      await tester.pumpWidget(wrap(const RoomBookingForm()));
      expect(bookedOpacity(tester), 0);

      await tester.enterText(find.widgetWithText(TextField, 'Room'), 'B12');
      await tester.enterText(find.widgetWithText(TextField, 'People'), '4');
      await tester.pump();
      await tester.tap(find.text('Book'));
      await tester.pumpAndSettle();
      expect(bookedOpacity(tester), 1);
    });
  });

  group('PinchText', () {
    int size(WidgetTester tester) {
      final text = tester.widget<Text>(find.textContaining('Size')).data!;
      return int.parse(text.split(' ').last);
    }

    /// Two fingers on the text, [gap] pixels apart; each moves [step]
    /// pixels away from the other, [steps] times (a negative [step] moves
    /// them together).
    Future<void> pinch(
      WidgetTester tester, {
      required double gap,
      required double step,
      int steps = 10,
    }) async {
      final centre = tester.getCenter(find.byType(PinchText));
      final a = await tester.startGesture(
        centre - Offset(gap / 2, 0),
        pointer: 1,
      );
      final b = await tester.startGesture(
        centre + Offset(gap / 2, 0),
        pointer: 2,
      );
      for (var i = 0; i < steps; i++) {
        await a.moveBy(Offset(-step, 0));
        await b.moveBy(Offset(step, 0));
        await tester.pump();
      }
      await a.up();
      await b.up();
      // Let the double-tap timer that the first finger started run out.
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('two fingers moving apart make the text larger', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const Center(child: PinchText())));
      expect(size(tester), 20);

      await pinch(tester, gap: 40, step: 5);
      expect(size(tester), greaterThan(20));
    });

    testWidgets('the size stays between the limits', (tester) async {
      await tester.pumpWidget(wrap(const Center(child: PinchText())));

      await pinch(tester, gap: 20, step: 20); // fingers far apart
      expect(size(tester), PinchText.maxSize.round());

      await pinch(tester, gap: 280, step: -13); // fingers close together
      expect(size(tester), PinchText.minSize.round());
    });

    testWidgets('a double tap resets the size', (tester) async {
      await tester.pumpWidget(wrap(const Center(child: PinchText())));
      await pinch(tester, gap: 40, step: 5);

      await tester.tap(find.byType(PinchText));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byType(PinchText));
      await tester.pump(const Duration(milliseconds: 400));
      expect(size(tester), 20);
    });
  });
}
