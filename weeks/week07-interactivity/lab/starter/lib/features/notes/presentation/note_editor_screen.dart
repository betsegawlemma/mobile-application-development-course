import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/notes_notifier.dart';

/// Creates a note (no [noteId]) or edits an existing one.
///
// TODO(lab): Task 3 — the title is required and has at most
// NoteEditorScreen.maxTitleLength characters (messages: 'A title is
// required', 'Keep the title under 60 characters'). Messages appear only
// after the user has typed in the field. Save is disabled until the title
// is valid. The keyboard's Next key in the title moves to the body.
// Tests: test/features/notes/note_editor_form_test.dart.
//
/// ConsumerStatefulWidget: we need `ref` *and* local widget state (the
/// text controllers). Controllers are ephemeral UI state — they stay in
/// the widget, not in a provider.
class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({this.noteId, super.key});

  final String? noteId;

  bool get isNew => noteId == null;

  static const maxTitleLength = 60;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  late final TextEditingController _title;
  late final TextEditingController _body;

  @override
  void initState() {
    super.initState();
    // ref.read in initState: we want the value once, not a subscription.
    final existing = widget.isNew
        ? null
        : ref.read(noteByIdProvider(widget.noteId!));
    _title = TextEditingController(text: existing?.title ?? '');
    _body = TextEditingController(text: existing?.body ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _save() {
    final notes = ref.read(notesProvider.notifier);
    if (widget.isNew) {
      notes.add(title: _title.text.trim(), body: _body.text.trim());
    } else {
      final existing = ref.read(noteByIdProvider(widget.noteId!));
      if (existing != null) {
        notes.update(
          existing.copyWith(title: _title.text.trim(), body: _body.text.trim()),
        );
      }
    }
    context.pop();
  }

  void _delete() {
    ref.read(notesProvider.notifier).remove(widget.noteId!);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isNew ? 'New note' : 'Edit note'),
        actions: [
          if (!widget.isNew)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
          IconButton(
            tooltip: 'Save',
            icon: const Icon(Icons.check),
            onPressed: _save,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _title,
              autofocus: widget.isNew,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: _body,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Note',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
