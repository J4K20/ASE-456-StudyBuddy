import 'package:flip_card/flip_card.dart';
import 'package:flutter/material.dart';

import '../auth_service.dart';
import '../set_service.dart';
import 'set_editor.dart';

class SetViewerPage extends StatefulWidget {
  final String setId;
  final String title;

  const SetViewerPage({super.key, required this.setId, required this.title});

  @override
  State<SetViewerPage> createState() => _SetViewerPageState();
}

class _SetViewerPageState extends State<SetViewerPage> {
  late Future<Map<String, dynamic>> _set;
  late String _title = widget.title;
  int _page = 0;
  bool? _isMine;
  bool _saved = false;

  Widget _side(String label, String text) {
    return Card(
      elevation: 4,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _set = SetService.getSet(widget.setId);
    _set.then((set) {
      if (mounted) setState(() => _isMine = AuthService.owns(set['userId']));
    });
    SetService.changes.addListener(_reload);
  }

  @override
  void dispose() {
    SetService.changes.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (_isMine == false) return;
    setState(() {
      _page = 0;
      _set = SetService.getSet(widget.setId);
    });
    _set.then((set) {
      if (mounted) setState(() => _title = set['title']);
    });
  }

  Future<void> _edit() async {
    final set = await _set;
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => SetEditorPage(set: set)),
    );
  }

  Future<void> _saveCopy() async {
    final set = await _set;
    final cards = [
      for (final c in set['cards'] as List)
        {'question': c['question'] as String, 'answer': c['answer'] as String},
    ];
    await SetService.createSet(set['title'], false, cards);
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Saved to your library')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          if (_isMine == true)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit set',
              onPressed: _edit,
            )
          else if (_isMine == false)
            IconButton(
              icon: Icon(
                _saved ? Icons.bookmark_added : Icons.bookmark_add_outlined,
              ),
              tooltip: _saved ? 'Saved' : 'Save to your library',
              onPressed: _saved ? null : _saveCopy,
            ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _set,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load set'));
          }

          final cards = snapshot.data!['cards'] as List<dynamic>;
          if (cards.isEmpty) {
            return const Center(child: Text('This set has no cards'));
          }

          return Column(
            children: [
              Expanded(
                child: PageView.builder(
                  key: ValueKey(_set),
                  itemCount: cards.length,
                  onPageChanged: (i) {
                    setState(() {
                      _page = i;
                    });
                  },
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: FlipCard(
                      front: _side('Question', cards[i]['question']),
                      back: _side('Answer', cards[i]['answer']),
                    ),
                  ),
                ),
              ),
              Text('${_page + 1} / ${cards.length}'),
              const SizedBox(height: 8),
              const Text(
                'Tap to flip · Swipe for next',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}
