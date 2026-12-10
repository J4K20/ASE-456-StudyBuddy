import 'package:flutter/material.dart';

import '../screens/set_editor.dart';
import '../screens/upload_screen.dart';

void showNewSetOptions(BuildContext context) {
  void open(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) {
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
              leading: const Icon(Icons.auto_awesome, color: Colors.deepPurple),
              title: const Text('AI PDF Converter'),
              subtitle: const Text('Turn a PDF into flashcards'),
              onTap: () {
                Navigator.pop(sheetContext);
                open(const UploadScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.style, color: Colors.orange),
              title: const Text('Manual Creation'),
              subtitle: const Text('Write your own cards'),
              onTap: () {
                Navigator.pop(sheetContext);
                open(const SetEditorPage());
              },
            ),
          ],
        ),
      );
    },
  );
}
