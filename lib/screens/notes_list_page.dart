import 'package:flutter/material.dart';

import '../note_service.dart';
import '../widgets/swipe_to_delete.dart';
import 'note_editor.dart';

class NotesListPage extends StatefulWidget {
  const NotesListPage({super.key});

  @override
  State<NotesListPage> createState() => _NotesListPageState();
}

class _NotesListPageState extends State<NotesListPage> {
  late Future<List<Note>> _notes;

  @override
  void initState() {
    super.initState();
    _notes = NoteService.getNotes();
    NoteService.changes.addListener(_reload);
  }

  @override
  void dispose() {
    NoteService.changes.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    setState(() {
      _notes = NoteService.getNotes();
    });
  }

  void _openEditor([Note? note]) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => NoteEditorPage(note: note)),
    );
    if (result == true) {
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Markdown Notes')),
      body: FutureBuilder<List<Note>>(
        future: _notes,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final notes = snapshot.data ?? [];
          return notes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.note_alt_outlined,
                        size: 64,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      const Text('No notes yet'),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () => _openEditor(),
                        icon: const Icon(Icons.add),
                        label: const Text('Create Markdown Note'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    return SwipeToDelete(
                      itemKey: ValueKey(note.id),
                      kind: 'note',
                      title: note.title,
                      onDelete: () => NoteService.deleteNote(note.id),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.description),
                          ),
                          title: Text(
                            note.title,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            note.content
                                .split('\n')
                                .firstWhere(
                                  (line) => line.trim().isNotEmpty,
                                  orElse: () => 'Empty note',
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _openEditor(note),
                        ),
                      ),
                    );
                  },
                );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('New Note'),
      ),
    );
  }
}
