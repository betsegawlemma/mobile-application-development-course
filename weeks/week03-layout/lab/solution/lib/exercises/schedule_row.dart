// Lab 3, Task 5 — the assistant's ScheduleRow from
// lab/ai_answers/schedule_row.md, corrected. Each change is marked FIX.

import 'package:flutter/material.dart';

/// One class in a day's timetable: the time, the course and room, and a
/// Join button.
class ScheduleRow extends StatelessWidget {
  const ScheduleRow({
    required this.time,
    required this.course,
    required this.room,
    super.key,
  });

  final String time;
  final String course;
  final String room;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(time, style: theme.textTheme.labelLarge),
          ),
          // FIX 2: Expanded gives the column the width that is left, so the
          // course name has a bounded width and the ellipsis can work. It
          // also replaces the Spacer, which would otherwise take half of
          // the free space.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course,
                  style: theme.textTheme.titleMedium,
                  // FIX 3: one line, ending in "...".
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  room,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () {},
            // FIX 1: FilledButton has no minWidth parameter; a minimum size
            // is part of its style.
            style: FilledButton.styleFrom(minimumSize: const Size(72, 40)),
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }
}
