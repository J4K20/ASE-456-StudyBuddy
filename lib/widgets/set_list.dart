import 'package:flutter/material.dart';

import '../screens/set_viewer.dart';
import '../set_service.dart';

class SetList extends StatelessWidget {
  final Future<List<dynamic>> sets;

  const SetList({super.key, required this.sets});

  Future<bool> _confirmDelete(BuildContext context, dynamic set) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete set?'),
        content: Text('"${set['title']}" will be deleted for good.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;

    try {
      await SetService.deleteSet(set['id']);
      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not delete set: $e')));
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: sets,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Text('Could not load sets');
        }

        final data = snapshot.data!;
        if (data.isEmpty) {
          return const Text('No study sets yet');
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: data.length,
          itemBuilder: (context, index) {
            final set = data[index];
            final title = set['title'] as String;
            final isPublic = set['public'] as bool? ?? false;

            return Dismissible(
              key: ValueKey(set['id']),
              direction: DismissDirection.endToStart,
              confirmDismiss: (_) => _confirmDelete(context, set),
              background: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.centerRight,
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.delete, color: Colors.white),
              ),
              child: Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.shade100,
                    child: Icon(
                      index == 0
                          ? Icons.note
                          : (index == 1 ? Icons.style : Icons.quiz),
                      color: Colors.blue.shade800,
                    ),
                  ),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPublic ? Icons.public : Icons.lock,
                        size: 18,
                        color: Colors.grey,
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            SetViewerPage(setId: set['id'], title: title),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}
