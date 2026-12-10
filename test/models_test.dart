import 'package:flutter_test/flutter_test.dart';
import 'package:study_buddy/auth_service.dart';
import 'package:study_buddy/note_service.dart';
import 'package:study_buddy/quiz_service.dart';
import 'package:study_buddy/study_item.dart';

void main() {
  group('Quiz', () {
    test('a question survives a round trip through JSON', () {
      final question = QuizQuestion(
        question: 'Capital of France?',
        options: ['Paris', 'Rome', 'Berlin', 'Madrid'],
        correctAnswerIndex: 0,
      );
      final copy = QuizQuestion.fromJson(question.toJson());
      expect(copy.question, question.question);
      expect(copy.options, question.options);
      expect(copy.correctAnswerIndex, 0);
    });

    test('reads a quiz from the server format', () {
      final quiz = Quiz.fromJson({
        'id': 'abc',
        'title': 'Geography',
        'public': true,
        'userId': 'user-1',
        'createdAt': '2026-12-01T10:00:00.000Z',
        'questions': [
          {
            'question': 'Capital of France?',
            'options': ['Paris', 'Rome'],
            'correctAnswerIndex': 0,
          },
        ],
      });
      expect(quiz.title, 'Geography');
      expect(quiz.public, true);
      expect(quiz.ownerId, 'user-1');
      expect(quiz.createdAt, DateTime.utc(2026, 12, 1, 10));
      expect(quiz.questions.single.options, ['Paris', 'Rome']);
    });

    test('fills in defaults when fields are missing', () {
      final quiz = Quiz.fromJson({'id': 'abc'});
      expect(quiz.title, '');
      expect(quiz.questions, isEmpty);
      expect(quiz.public, false);
      expect(quiz.ownerId, isNull);
    });
  });

  test('reads a note from the server format', () {
    final note = Note.fromJson({
      'id': 'n1',
      'title': 'Lecture 1',
      'content': '# Heading',
      'updatedAt': '2026-12-01T10:00:00.000Z',
    });
    expect(note.title, 'Lecture 1');
    expect(note.content, '# Heading');
    expect(note.updatedAt, DateTime.utc(2026, 12, 1, 10));
  });

  group('ownership', () {
    setUp(() => AuthService.currentUserId = 'me');
    tearDown(() => AuthService.currentUserId = null);

    test('you own your items and items with no owner', () {
      expect(AuthService.owns('me'), true);
      expect(AuthService.owns(null), true);
      expect(AuthService.owns('someone-else'), false);
    });

    test('search results from other users are not yours', () {
      final item = StudyItem(
        type: StudyItemType.set,
        id: 's1',
        title: 'Biology',
        date: DateTime.now(),
        source: {'public': true},
        ownerId: 'someone-else',
      );
      expect(item.isMine, false);
    });
  });

  test('isPublic reads sets, quizzes and notes correctly', () {
    StudyItem item(StudyItemType type, Object source) => StudyItem(
      type: type,
      id: 'x',
      title: 'x',
      date: DateTime.now(),
      source: source,
    );
    final quiz = Quiz(
      id: 'q',
      title: 'q',
      questions: [],
      createdAt: DateTime.now(),
      public: true,
    );
    final note = Note(
      id: 'n',
      title: 'n',
      content: '',
      updatedAt: DateTime.now(),
    );

    expect(item(StudyItemType.set, {'public': true}).isPublic, true);
    expect(item(StudyItemType.set, {'public': false}).isPublic, false);
    expect(item(StudyItemType.set, {}).isPublic, false);
    expect(item(StudyItemType.quiz, quiz).isPublic, true);
    expect(item(StudyItemType.note, note).isPublic, isNull);
  });

  test('the library falls back to sample data, newest first', () async {
    final items = await StudyLibrary.load();
    expect(items, isNotEmpty);
    expect(items.map((i) => i.type).toSet(), {
      StudyItemType.set,
      StudyItemType.note,
      StudyItemType.quiz,
    });
    for (var i = 1; i < items.length; i++) {
      expect(items[i - 1].date.isBefore(items[i].date), false);
    }
  });
}
