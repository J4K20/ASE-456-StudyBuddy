import 'package:flutter/material.dart';

import '../auth_service.dart';
import '../study_item.dart';
import '../widgets/set_list.dart';
import 'auth_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<List<StudyItem>> _publicItems;

  @override
  void initState() {
    super.initState();
    _publicItems = _loadPublicItems();
    StudyLibrary.changes.addListener(_reload);
  }

  @override
  void dispose() {
    StudyLibrary.changes.removeListener(_reload);
    super.dispose();
  }

  Future<List<StudyItem>> _loadPublicItems() async {
    final items = await StudyLibrary.load();
    return items.where((item) => item.isPublic == true).toList();
  }

  void _reload() {
    setState(() {
      _publicItems = _loadPublicItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () {
              AuthService.logout();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const AuthPage()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '${AuthService.currentUsername}',
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          const Text(
            'Shared publicly',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Other people can find these in search.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          SetList(
            items: _publicItems,
            emptyText:
                'Nothing shared yet. Set a flashcard set or quiz to Public '
                'to share it.',
          ),
        ],
      ),
    );
  }
}
