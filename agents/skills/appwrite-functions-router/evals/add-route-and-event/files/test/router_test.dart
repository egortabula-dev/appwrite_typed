import 'package:appwrite_functions_router/testing.dart';
import 'package:notes_function/notes_function.dart';
import 'package:test/test.dart';

void main() {
  late InMemoryNoteStore store;
  late FunctionTester tester;

  setUp(() {
    store = InMemoryNoteStore();
    tester = FunctionTester(buildNotesRouter(store: store).handle);
  });

  group('GET /notes', () {
    test('lists only the notes of the caller', () async {
      await store.create(ownerId: 'u1', text: 'mine');
      await store.create(ownerId: 'u2', text: 'theirs');

      final response = await tester.get('/notes', userId: 'u1');

      expect(response.status, 200);
      expect(response.json, [
        {'id': 'n1', 'ownerId': 'u1', 'text': 'mine'},
      ]);
    });

    test('needs a signed-in caller', () async {
      expect((await tester.get('/notes')).status, 401);
    });
  });

  group('GET /notes/:noteId', () {
    test('answers a note of the caller', () async {
      await store.create(ownerId: 'u1', text: 'mine');

      final response = await tester.get('/notes/n1', userId: 'u1');

      expect(response.json, {'id': 'n1', 'ownerId': 'u1', 'text': 'mine'});
    });

    test('answers 404 for a note of someone else', () async {
      await store.create(ownerId: 'u2', text: 'theirs');

      final response = await tester.get('/notes/n1', userId: 'u1');

      expect(response.status, 404);
      expect(response.json, containsPair('type', 'note_not_found'));
    });
  });

  group('POST /notes', () {
    test('creates a note of the caller', () async {
      final response = await tester.post(
        '/notes',
        json: {'text': 'buy tea'},
        userId: 'u1',
      );

      expect(response.status, 201);
      expect(response.json, {'id': 'n1', 'ownerId': 'u1', 'text': 'buy tea'});
      expect(response.logs.first, 'Created note n1');
    });

    test('answers 422 without text', () async {
      final response = await tester.post('/notes', json: {}, userId: 'u1');

      expect(response.status, 422);
      expect(response.json, containsPair('type', 'text_required'));
    });
  });

  test('the schedule counts the notes', () async {
    await store.create(ownerId: 'u1', text: 'mine');

    final response = await tester.schedule();

    expect(response.status, 204);
    expect(response.logs.first, '1 notes');
  });
}
