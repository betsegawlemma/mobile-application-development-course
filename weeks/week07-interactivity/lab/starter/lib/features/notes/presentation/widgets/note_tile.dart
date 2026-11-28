import 'package:flutter/material.dart';

import '../../domain/note.dart';

/// One note in the list.
// TODO(lab):
//  Task 1a — a swipe to the left deletes the note and calls onDismissed.
//    The key you give must identify the note.
//  Task 2 — a long press starts a drag that carries this note to the drop
//    zones (drop_zones.dart). While dragging, a copy of the tile follows
//    the finger and the tile in the list is faded.
//  Task 4 — the pinned background colour changes smoothly, not at once.
//  Tests: test/features/notes/notes_gestures_test.dart.
class NoteTile extends StatelessWidget {
  const NoteTile({
    required this.note,
    required this.onTap,
    required this.onTogglePinned,
    required this.onDismissed,
    super.key,
  });

  final Note note;
  final VoidCallback onTap;
  final VoidCallback onTogglePinned;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      color: note.isPinned
          ? colors.primaryContainer.withValues(alpha: 0.4)
          : null,
      // ListTile paints its ink splash on the nearest Material. A transparent
      // Material between the coloured box and the tile keeps the splash
      // visible on top of the colour.
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          leading: Icon(
            note.isPinned ? Icons.push_pin : Icons.notes,
            color: note.isPinned ? colors.primary : null,
          ),
          title: Text(
            note.title.isEmpty ? '(untitled)' : note.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            note.preview(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: IconButton(
            tooltip: note.isPinned ? 'Unpin' : 'Pin',
            icon: Icon(
              note.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
            ),
            onPressed: onTogglePinned,
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
