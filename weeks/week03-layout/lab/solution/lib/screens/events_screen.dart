import 'package:flutter/material.dart';

import '../data/sample_events.dart';
import '../widgets/event_card.dart';

/// The events feed. Adaptive: a single-column ListView on phones, a
/// two-column GridView when the available width is at least 600 dp
/// (tablets, landscape, desktop). LayoutBuilder gives us the constraints
/// of *this* widget, which is more reliable than the whole screen size.
class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  static const wideBreakpoint = 600.0;

  @override
  Widget build(BuildContext context) {
    final events = sampleEvents;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= wideBreakpoint) {
          return GridView.builder(
            padding: const EdgeInsets.all(8),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 480,
              mainAxisExtent: 200,
            ),
            itemCount: events.length,
            itemBuilder: (context, index) => EventCard(event: events[index]),
          );
        }
        // ListView.builder creates only the items that are visible — use
        // it (not ListView(children: [...])) for anything that can grow.
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: events.length,
          itemBuilder: (context, index) => EventCard(event: events[index]),
        );
      },
    );
  }
}
