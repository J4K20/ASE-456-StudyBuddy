import 'package:flutter/material.dart';

import '../study_item.dart';
import '../widgets/set_list.dart';
import 'set_editor.dart';
import 'upload_screen.dart';

class SetPage extends StatefulWidget {
  final StudyItemType? type;

  const SetPage({super.key, this.type});

  @override
  State<SetPage> createState() => _SetPageState();
}

class _SetPageState extends State<SetPage> {
  late Future<List<StudyItem>> _items;

  @override
  void initState() {
    super.initState();
    _items = _load();
    StudyLibrary.changes.addListener(_reloadSets);
  }

  @override
  void dispose() {
    StudyLibrary.changes.removeListener(_reloadSets);
    super.dispose();
  }

  Future<List<StudyItem>> _load() async {
    final items = await StudyLibrary.load();
    if (widget.type == null) return items;
    return items.where((item) => item.type == widget.type).toList();
  }

  void _reloadSets() {
    setState(() {
      _items = _load();
    });
  }

  void _open(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }

  void _showCreateOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'New Flashcard Set',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(
                  Icons.auto_awesome,
                  color: Colors.deepPurple,
                ),
                title: const Text('AI PDF Converter'),
                subtitle: const Text('Turn a PDF into flashcards'),
                onTap: () {
                  Navigator.pop(context);
                  _open(const UploadScreen());
                },
              ),
              ListTile(
                leading: const Icon(Icons.style, color: Colors.orange),
                title: const Text('Manual Creation'),
                subtitle: const Text('Write your own cards'),
                onTap: () {
                  Navigator.pop(context);
                  _open(const SetEditorPage());
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.type == StudyItemType.set
              ? 'Flashcard Sets'
              : 'Your Study Material',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SetList(
          items: _items,
          emptyText: widget.type == StudyItemType.set
              ? 'No flashcard sets yet'
              : null,
        ),
      ),
      floatingActionButton: widget.type == StudyItemType.set
          ? FloatingActionButton.extended(
              onPressed: _showCreateOptions,
              icon: const Icon(Icons.add),
              label: const Text('New Set'),
            )
          : null,
    );
  }
}
