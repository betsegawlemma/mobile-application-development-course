import 'package:campus_companion/core/router/router.dart';
import 'package:campus_companion/features/notes/data/notes_notifier.dart';
import 'package:campus_companion/features/notes/presentation/widgets/note_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

void main() {
  /// Adds notes through the notifier so the tests do not depend on the
  /// editor. Reads the container from the running app.
  Future<void> addNotes(WidgetTester tester, List<String> titles) async {
    final container = readContainer(tester);
    final notifier = container.read(notesProvider.notifier);
    for (final t in titles) {
      notifier.add(title: t, body: 'body of $t');
    }
    await tester.pumpAndSettle();
  }

  testWidgets('swipe left deletes a note and Undo restores it', (tester) async {
    await pumpApp(tester, initialLocation: Routes.notes);
    await addNotes(tester, ['Alpha', 'Beta']);
    expect(find.text('Alpha'), findsOneWidget);

    // Dismissible: drag most of the tile width to the left.
    await tester.drag(find.text('Alpha'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('Alpha'), findsNothing);
    expect(find.text('Deleted "Alpha"'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Alpha'), findsOneWidget);
  });

  // TODO(lab): Task 2a — write the test 'long-press drag onto the delete
  // zone deletes the note' here, before you change note_tile.dart and
  // drop_zones.dart, and see it fail. It checks that the note is no longer
  // shown and that the snackbar offers Undo. The worked example is the
  // urgent-zone test in test/exercises/lecture_interactions_test.dart.
  //
  // TODO(lab): Task 2e — then 'long-press drag onto the pin zone pins the
  // note'.

  testWidgets('the pinned tile is highlighted', (tester) async {
    await pumpApp(tester, initialLocation: Routes.notes);
    await addNotes(tester, ['Alpha']);

    await tester.tap(find.byTooltip('Pin'));
    await tester.pumpAndSettle(); // let the AnimatedContainer finish

    final container = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byType(NoteTile),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(container.decoration, isNotNull);
  });
}
