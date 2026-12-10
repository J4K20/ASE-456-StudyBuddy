import 'package:flutter/material.dart';

import '../study_item.dart';
import '../widgets/new_set_sheet.dart';
import '../widgets/set_list.dart';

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
              onPressed: () => showNewSetOptions(context),
              icon: const Icon(Icons.add),
              label: const Text('New Set'),
            )
          : null,
    );
  }
}
