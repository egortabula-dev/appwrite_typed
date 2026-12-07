// A function with routes, a guard, a refusal and a schedule.
import 'package:appwrite_functions_router/appwrite_functions_router.dart';

final _notes = <String, Map<String, Object?>>{};

final class NoteNotFound extends RouteError {
  const NoteNotFound(String id)
    : super(404, type: 'note_not_found', message: 'No note $id');
}

final router = FunctionRouter(logRequests: true)
  ..get('/notes', (req) => RouteResponse.json(_notes.values.toList()))
  ..get('/notes/:noteId', (req) {
    final id = req.param('noteId');
    final note = _notes[id];
    if (note == null) throw NoteNotFound(id);
    return RouteResponse.json(note);
  })
  ..post('/notes', (req) {
    final text = req.jsonMap['text'];
    if (text is! String || text.isEmpty) {
      throw const RouteError(422, type: 'text_required');
    }
    final id = '${_notes.length + 1}';
    final note = {'id': id, 'text': text, 'author': req.userId};
    _notes[id] = note;
    return RouteResponse.json(note, status: 201);
  }, middleware: [requireUser()])
  ..onSchedule((req) {
    req.context.log('${_notes.length} notes');
    return const RouteResponse.empty();
  });

Future<dynamic> main(dynamic context) => router.handle(context);
