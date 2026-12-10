import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/main.dart';
import 'package:study_buddy/screens/upload_screen.dart';
import 'package:study_buddy/widgets/new_set_sheet.dart';
import 'package:study_buddy/widgets/swipe_to_delete.dart';

Widget swipeList(Future<void> Function() onDelete) => MaterialApp(
  home: Scaffold(
    body: ListView(
      children: [
        SwipeToDelete(
          itemKey: const ValueKey('item'),
          kind: 'set',
          title: 'Biology',
          onDelete: onDelete,
          child: const ListTile(title: Text('Biology')),
        ),
      ],
    ),
  ),
);

Future<void> swipeAway(WidgetTester tester) async {
  await tester.drag(find.text('Biology'), const Offset(-600, 0));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the app opens on the login page', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Username'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Password'), findsOneWidget);
  });

  group('swipe to delete', () {
    testWidgets('asks before deleting', (tester) async {
      await tester.pumpWidget(swipeList(() async {}));
      await swipeAway(tester);
      expect(find.text('Delete set?'), findsOneWidget);
      expect(find.text('"Biology" will be deleted for good.'), findsOneWidget);
    });

    testWidgets('Cancel keeps the item', (tester) async {
      var deleted = false;
      await tester.pumpWidget(swipeList(() async => deleted = true));
      await swipeAway(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(deleted, false);
      expect(find.text('Biology'), findsOneWidget);
    });

    testWidgets('Delete removes the item', (tester) async {
      var deleted = false;
      await tester.pumpWidget(swipeList(() async => deleted = true));
      await swipeAway(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(deleted, true);
      expect(find.text('Biology'), findsNothing);
    });

    testWidgets('a failed delete keeps the item and shows the error', (
      tester,
    ) async {
      await tester.pumpWidget(
        swipeList(() async => throw Exception('server down')),
      );
      await swipeAway(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Biology'), findsOneWidget);
      expect(find.textContaining('Could not delete set'), findsOneWidget);
    });
  });

  testWidgets('Convert stays disabled until a file is chosen', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: UploadScreen()));
    expect(find.text('No file selected'), findsOneWidget);
    final convert = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Convert'),
    );
    expect(convert.onPressed, isNull);
  });

  testWidgets('the new set sheet offers AI and manual creation', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showNewSetOptions(context),
            child: const Text('New'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();
    expect(find.text('New Flashcard Set'), findsOneWidget);
    expect(find.text('AI PDF Converter'), findsOneWidget);
    expect(find.text('Manual Creation'), findsOneWidget);

    await tester.tap(find.text('AI PDF Converter'));
    await tester.pumpAndSettle();
    expect(find.byType(UploadScreen), findsOneWidget);
  });
}
