import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dotenv/dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:mongo_dart/mongo_dart.dart';
import 'package:test/test.dart';

const port = '8081';
const host = 'http://localhost:$port';

late Process server;
late String testDbUri;

Future<http.Response> send(String method, String path, [Object? body]) async {
  final request = http.Request(method, Uri.parse('$host$path'));
  request.headers['content-type'] = 'application/json';
  if (body != null) request.body = jsonEncode(body);
  return http.Response.fromStream(await request.send());
}

dynamic decode(http.Response res) => jsonDecode(res.body);

Future<String> register(String name) async {
  final res = await send('POST', '/register', {
    'username': name,
    'password': 'password123',
  });
  expect(res.statusCode, 201, reason: res.body);
  return decode(res)['id'];
}

void main() {
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final aliceName = 'alice_$stamp';
  final bobName = 'bob_$stamp';
  late String alice;
  late String bob;

  setUpAll(() async {
    final env = DotEnv()..load();
    testDbUri = Uri.parse(env['MONGODB_URI']!)
        .replace(path: '/study_buddy_tests')
        .toString();

    server = await Process.start(
      'dart',
      ['run', 'bin/server.dart'],
      environment: {'PORT': port, 'MONGODB_URI': testDbUri},
    );
    final started = Completer<void>();
    server.stdout.transform(utf8.decoder).listen((line) {
      if (line.contains('listening') && !started.isCompleted) {
        started.complete();
      }
    });
    server.stderr.transform(utf8.decoder).listen(stderr.write);
    unawaited(
      server.exitCode.then((code) {
        if (!started.isCompleted) {
          started.completeError('Server exited with code $code');
        }
      }),
    );
    await started.future.timeout(const Duration(seconds: 60));

    alice = await register(aliceName);
    bob = await register(bobName);
  });

  tearDownAll(() async {
    server.kill();
    final db = await Db.create(testDbUri);
    await db.open();
    await db.drop();
    await db.close();
  });

  group('auth', () {
    test('login works with the right password', () async {
      final res = await send('POST', '/login', {
        'username': aliceName,
        'password': 'password123',
      });
      expect(res.statusCode, 200);
      expect(decode(res)['id'], alice);
    });

    test('login fails with the wrong password', () async {
      final res = await send('POST', '/login', {
        'username': aliceName,
        'password': 'wrong-password',
      });
      expect(res.statusCode, 401);
    });

    test('a username can only be registered once', () async {
      final res = await send('POST', '/register', {
        'username': aliceName,
        'password': 'password123',
      });
      expect(res.statusCode, 409);
    });

    test('short passwords are rejected', () async {
      final res = await send('POST', '/register', {
        'username': 'short_$stamp',
        'password': '123',
      });
      expect(res.statusCode, 400);
    });
  });

  test('sets can be created, read, updated and deleted', () async {
    final created = await send('POST', '/sets', {
      'userId': alice,
      'title': 'Cells',
      'public': false,
      'cards': [
        {'question': 'Powerhouse of the cell?', 'answer': 'Mitochondria'},
      ],
    });
    expect(created.statusCode, 201);
    final id = decode(created)['id'];

    final list = decode(await send('GET', '/sets/$alice')) as List;
    expect(list.map((s) => s['id']), contains(id));

    final updated = await send('PUT', '/set/$id', {
      'title': 'Cell Biology',
      'public': true,
      'cards': [
        {'question': 'Q1', 'answer': 'A1'},
        {'question': 'Q2', 'answer': 'A2'},
      ],
    });
    expect(updated.statusCode, 200);

    final fetched = decode(await send('GET', '/set/$id'));
    expect(fetched['title'], 'Cell Biology');
    expect(fetched['public'], true);
    expect(fetched['userId'], alice);
    expect(fetched['cards'], hasLength(2));

    expect((await send('DELETE', '/set/$id')).statusCode, 200);
    expect((await send('GET', '/set/$id')).statusCode, 404);
    expect((await send('DELETE', '/set/$id')).statusCode, 404);
  });

  test('notes can be created, updated and deleted', () async {
    final created = await send('POST', '/notes', {
      'userId': alice,
      'title': 'Lecture 1',
      'content': '# Hello',
    });
    expect(created.statusCode, 201);
    final id = decode(created)['id'];

    final updated = await send('PUT', '/note/$id', {
      'title': 'Lecture 1 (edited)',
      'content': '# Hello again',
    });
    expect(updated.statusCode, 200);

    final list = decode(await send('GET', '/notes/$alice')) as List;
    final note = list.firstWhere((n) => n['id'] == id);
    expect(note['title'], 'Lecture 1 (edited)');
    expect(note['content'], '# Hello again');

    expect((await send('DELETE', '/note/$id')).statusCode, 200);
    final after = decode(await send('GET', '/notes/$alice')) as List;
    expect(after.map((n) => n['id']), isNot(contains(id)));
  });

  test('quizzes can be created, updated and deleted', () async {
    final question = {
      'question': '2 + 2?',
      'options': ['3', '4', '5', '22'],
      'correctAnswerIndex': 1,
    };
    final created = await send('POST', '/quizzes', {
      'userId': alice,
      'title': 'Math',
      'questions': [question],
    });
    expect(created.statusCode, 201);
    final id = decode(created)['id'];

    var quiz = (decode(await send('GET', '/quizzes/$alice')) as List)
        .firstWhere((q) => q['id'] == id);
    expect(quiz['public'], false);
    expect(quiz['questions'], [question]);

    final updated = await send('PUT', '/quiz/$id', {
      'title': 'Math 2',
      'questions': [question, question],
      'public': true,
    });
    expect(updated.statusCode, 200);

    quiz = (decode(await send('GET', '/quizzes/$alice')) as List).firstWhere(
      (q) => q['id'] == id,
    );
    expect(quiz['title'], 'Math 2');
    expect(quiz['public'], true);
    expect(quiz['questions'], hasLength(2));

    expect((await send('DELETE', '/quiz/$id')).statusCode, 200);
    expect((await send('DELETE', '/quiz/$id')).statusCode, 404);
  });

  group('search', () {
    final word = 'Zebrafish$stamp';

    setUpAll(() async {
      await send('POST', '/sets', {
        'userId': alice,
        'title': '$word Anatomy',
        'public': true,
      });
      await send('POST', '/sets', {
        'userId': alice,
        'title': '$word Secret Notes',
        'public': false,
      });
      await send('POST', '/quizzes', {
        'userId': alice,
        'title': 'Intro to $word',
        'public': true,
        'questions': [],
      });
    });

    Future<List> search(String userId, {String type = 'all'}) async {
      final res = await send(
        'GET',
        '/search?q=$word&userId=$userId&type=$type',
      );
      expect(res.statusCode, 200);
      return decode(res) as List;
    }

    test('finds other users\' public items, prefix matches first', () async {
      final results = await search(bob);
      expect(results.map((r) => r['title']), [
        '$word Anatomy',
        'Intro to $word',
      ]);
      expect(results.first['ownerName'], aliceName);
    });

    test('hides private items', () async {
      final titles = (await search(bob)).map((r) => r['title']);
      expect(titles, isNot(contains('$word Secret Notes')));
    });

    test('hides your own items', () async {
      expect(await search(alice), isEmpty);
    });

    test('filters by type', () async {
      final sets = await search(bob, type: 'set');
      final quizzes = await search(bob, type: 'quiz');
      expect(sets.map((r) => r['type']), ['set']);
      expect(quizzes.map((r) => r['type']), ['quiz']);
    });

    test('is case-insensitive and matches anywhere in the title', () async {
      final res = await send(
        'GET',
        '/search?q=${word.toLowerCase().substring(3)}&userId=$bob',
      );
      expect(decode(res) as List, hasLength(2));
    });
  });

  test('convert rejects a request without a PDF', () async {
    final res = await send('POST', '/convert', {'cardCount': 5});
    expect(res.statusCode, 400);
  });

  test('CORS headers are sent for browser requests', () async {
    final preflight = await send('OPTIONS', '/sets');
    expect(preflight.statusCode, 200);
    expect(preflight.headers['access-control-allow-origin'], '*');

    final normal = await send('GET', '/sets/$alice');
    expect(normal.headers['access-control-allow-origin'], '*');
  });
}
