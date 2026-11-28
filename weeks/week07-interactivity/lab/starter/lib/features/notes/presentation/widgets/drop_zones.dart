import 'package:flutter/material.dart';

import '../../domain/note.dart';

/// Two drop zones shown above the notes list: "Pin / unpin" and "Delete".
// TODO(lab): Task 2 — each zone accepts a dragged Note and calls its
// onAccept with that note. While a note is over a zone, the zone is
// highlighted. Your test (Task 2a) goes in
// test/features/notes/notes_gestures_test.dart.
class NoteDropZones extends StatelessWidget {
  const NoteDropZones({required this.onPin, required this.onDelete, super.key});

  final ValueChanged<Note> onPin;
  final ValueChanged<Note> onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: _DropZone(
              label: 'Drop to pin / unpin',
              icon: Icons.push_pin_outlined,
              onAccept: onPin,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _DropZone(
              label: 'Drop to delete',
              icon: Icons.delete_outline,
              onAccept: onDelete,
              destructive: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _DropZone extends StatelessWidget {
  const _DropZone({
    required this.label,
    required this.icon,
    required this.onAccept,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final ValueChanged<Note> onAccept;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final base = destructive ? colors.error : colors.primary;

    // TODO(lab): Task 2 — see the comment above NoteDropZones.
    return Container(
      height: 56,
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: base),
          const SizedBox(width: 8),
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}
