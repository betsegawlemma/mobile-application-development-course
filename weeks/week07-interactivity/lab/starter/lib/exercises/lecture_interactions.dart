// Week 7 lecture example — a list of errands, a room booking form, a card
// with a ripple and a text that grows with a pinch. The notes and slides
// show this code. Each lab task is similar to one part, but not the same:
//
//   ErrandsPage: swipe right to complete,   <->  NoteTile: swipe left to
//   Undo puts the errand back                    delete, Undo   (lab Task 1)
//   LongPressDraggable<Errand> and           <->  LongPressDraggable<Note>
//   UrgentZone, a DragTarget<Errand>             and the drop zones (Task 2)
//   ErrandTile: AnimatedContainer border     <->  pinned colour  (Task 4)
//   RoomBookingForm: Form, validators,       <->  the note editor (Task 3)
//   focus, a button enabled only when valid
//   RoomBookingForm: AnimatedOpacity         <->  the reset button (Task 5c)
//   CampusMapCard: InkWell with a label      <->  the reset button (Task 5c)
//   PinchText: tap, double tap and scale     <->  the playground (Task 5)
//
// Run it on its own:
//   flutter run -t lib/exercises/lecture_interactions.dart
// The tests are in test/exercises/lecture_interactions_test.dart.

import 'package:flutter/material.dart';

void main() => runApp(const InteractionsApp());

class InteractionsApp extends StatelessWidget {
  const InteractionsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Interactions',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Week 7 examples'),
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Errands'),
                Tab(text: 'Booking'),
                Tab(text: 'Pinch'),
              ],
            ),
          ),
          body: const TabBarView(
            children: [
              ErrandsPage(),
              SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    CampusMapCard(),
                    SizedBox(height: 16),
                    RoomBookingForm(),
                  ],
                ),
              ),
              Center(child: PinchText()),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Errands: swipe, Undo, long-press drag onto a target, implicit animation.
// ---------------------------------------------------------------------------

/// One errand. Immutable: a change makes a new object with [copyWith].
class Errand {
  const Errand({required this.id, required this.title, this.urgent = false});

  final String id;
  final String title;
  final bool urgent;

  Errand copyWith({bool? urgent}) =>
      Errand(id: id, title: title, urgent: urgent ?? this.urgent);
}

const sampleErrands = [
  Errand(id: 'e1', title: 'Return library books'),
  Errand(id: 'e2', title: 'Pay the lab fee'),
  Errand(id: 'e3', title: 'Print the lab report'),
];

class ErrandsPage extends StatefulWidget {
  const ErrandsPage({super.key});

  @override
  State<ErrandsPage> createState() => _ErrandsPageState();
}

class _ErrandsPageState extends State<ErrandsPage> {
  List<Errand> _errands = sampleErrands;

  void _complete(Errand errand) {
    final index = _errands.indexWhere((e) => e.id == errand.id);
    setState(() => _errands = [..._errands]..removeAt(index));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Done: ${errand.title}'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => _restore(errand, index),
          ),
        ),
      );
  }

  /// Puts the errand back at its old place, unless it is already there.
  void _restore(Errand errand, int index) {
    if (_errands.any((e) => e.id == errand.id)) return;
    setState(() {
      _errands = [..._errands]..insert(index.clamp(0, _errands.length), errand);
    });
  }

  void _markUrgent(Errand errand) {
    setState(() {
      _errands = [
        for (final e in _errands)
          if (e.id == errand.id) e.copyWith(urgent: true) else e,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        UrgentZone(onUrgent: _markUrgent),
        Expanded(
          child: ListView.builder(
            itemCount: _errands.length,
            itemBuilder: (context, index) {
              final errand = _errands[index];
              final tile = ErrandTile(errand: errand);
              return Dismissible(
                // The key names the errand, not its place in the list.
                key: ValueKey(errand.id),
                direction: DismissDirection.startToEnd,
                background: Container(
                  color: colors.tertiaryContainer,
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 24),
                  child: const Icon(Icons.check),
                ),
                // onDismissed must remove the errand from the list.
                onDismissed: (_) => _complete(errand),
                child: LongPressDraggable<Errand>(
                  data: errand,
                  // Shown in the overlay, outside the Scaffold: its own
                  // Material gives the elevation and the shape.
                  feedback: Material(
                    elevation: 4,
                    shape: const StadiumBorder(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Text(errand.title),
                    ),
                  ),
                  // An empty space of the same height stays in the list.
                  childWhenDragging: const SizedBox(height: 56),
                  child: tile,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A drop target that accepts only errands that are not urgent yet.
class UrgentZone extends StatelessWidget {
  const UrgentZone({required this.onUrgent, super.key});

  final ValueChanged<Errand> onUrgent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DragTarget<Errand>(
      // Return false to refuse a value: an urgent errand is refused.
      onWillAcceptWithDetails: (details) => !details.data.urgent,
      onAcceptWithDetails: (details) => onUrgent(details.data),
      builder: (context, candidates, rejected) {
        // candidates: accepted values over the target; rejected: refused.
        final text = candidates.isNotEmpty
            ? 'Release to mark urgent'
            : rejected.isNotEmpty
            ? 'Already urgent'
            : 'Drop here to mark urgent';
        return Container(
          height: 48,
          margin: const EdgeInsets.all(8),
          alignment: Alignment.center,
          color: candidates.isNotEmpty
              ? colors.errorContainer
              : colors.surfaceContainerHighest,
          child: Text(text),
        );
      },
    );
  }
}

/// An errand in the list. The left border grows when it becomes urgent.
class ErrandTile extends StatelessWidget {
  const ErrandTile({required this.errand, super.key});

  final Errand errand;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: colors.error, width: errand.urgent ? 8 : 0),
        ),
      ),
      child: ListTile(
        title: Text(errand.title),
        trailing: errand.urgent ? const Text('urgent') : null,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// A card with a ripple and a label for screen readers.
// ---------------------------------------------------------------------------

class CampusMapCard extends StatefulWidget {
  const CampusMapCard({super.key});

  @override
  State<CampusMapCard> createState() => _CampusMapCardState();
}

class _CampusMapCardState extends State<CampusMapCard> {
  int _opened = 0;

  @override
  Widget build(BuildContext context) {
    return Card(
      // The Card is a Material: the InkWell paints its ripple on it.
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        // The card shows only an icon, so a screen reader needs a label.
        button: true,
        label: 'Open the campus map',
        excludeSemantics: true,
        child: InkWell(
          onTap: () => setState(() => _opened++),
          child: SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.map_outlined),
                const SizedBox(width: 8),
                Text('$_opened'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// A validated form.
// ---------------------------------------------------------------------------

class RoomBookingForm extends StatefulWidget {
  const RoomBookingForm({super.key});

  static const maxPeople = 20;

  /// Validators return an error message, or null when the value is valid.
  static String? validateRoom(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a room';
    if (!RegExp(r'^[A-Z]\d{1,3}$').hasMatch(text)) {
      return 'Use a letter and a number, such as B12';
    }
    return null;
  }

  static String? validatePeople(String? value) {
    final people = int.tryParse(value?.trim() ?? '');
    if (people == null) return 'Enter a number';
    if (people < 1 || people > maxPeople) return 'From 1 to $maxPeople';
    return null;
  }

  @override
  State<RoomBookingForm> createState() => _RoomBookingFormState();
}

class _RoomBookingFormState extends State<RoomBookingForm> {
  final _formKey = GlobalKey<FormState>();
  final _room = TextEditingController();
  final _people = TextEditingController();
  final _peopleFocus = FocusNode();
  bool _canBook = false;
  bool _booked = false;

  @override
  void initState() {
    super.initState();
    _room.addListener(_check);
    _people.addListener(_check);
  }

  @override
  void dispose() {
    _room.dispose();
    _people.dispose();
    _peopleFocus.dispose(); // focus nodes are disposed like controllers
    super.dispose();
  }

  void _check() {
    final ok =
        RoomBookingForm.validateRoom(_room.text) == null &&
        RoomBookingForm.validatePeople(_people.text) == null;
    if (ok != _canBook || _booked) {
      setState(() {
        _canBook = ok;
        _booked = false; // a change hides the old confirmation
      });
    }
  }

  void _book() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _booked = true);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _room,
            decoration: const InputDecoration(labelText: 'Room'),
            textInputAction: TextInputAction.next,
            validator: RoomBookingForm.validateRoom,
            onFieldSubmitted: (_) => _peopleFocus.requestFocus(),
          ),
          TextFormField(
            controller: _people,
            focusNode: _peopleFocus,
            decoration: const InputDecoration(labelText: 'People'),
            keyboardType: TextInputType.number,
            validator: RoomBookingForm.validatePeople,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _canBook ? _book : null, // null: disabled
            child: const Text('Book'),
          ),
          const SizedBox(height: 8),
          // Fades in after booking. At opacity 0 it still takes its space.
          AnimatedOpacity(
            opacity: _booked ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            child: const Text('Booked', textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tap, double tap and pinch on one GestureDetector.
// ---------------------------------------------------------------------------

class PinchText extends StatefulWidget {
  const PinchText({super.key});

  static const minSize = 12.0;
  static const maxSize = 48.0;

  @override
  State<PinchText> createState() => _PinchTextState();
}

class _PinchTextState extends State<PinchText> {
  double _size = 20;
  double _sizeAtStart = 20;
  bool _bold = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _bold = !_bold),
      onDoubleTap: () => setState(() => _size = 20),
      onScaleStart: (_) => _sizeAtStart = _size,
      onScaleUpdate: (details) => setState(() {
        // details.scale is 1 with one finger; with two it is the ratio of
        // the finger distance now to the distance at the start.
        _size = (_sizeAtStart * details.scale).clamp(
          PinchText.minSize,
          PinchText.maxSize,
        );
      }),
      child: SizedBox(
        width: 300,
        height: 200,
        child: Center(
          child: Text(
            'Size ${_size.round()}',
            style: TextStyle(
              fontSize: _size,
              fontWeight: _bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}
