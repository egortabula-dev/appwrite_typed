import 'package:appwrite_functions_router/appwrite_functions_router.dart';
import 'package:notes_function/src/note_store.dart';

/// 404 for a note that does not exist or is not the caller's: the caller
/// does not learn which.
final class NoteNotFound extends RouteError {
  /// A refusal for the note [id].
  NoteNotFound(String id)
    : super(404, type: 'note_not_found', message: 'No note $id.');
}

/// The router of the function, over [store].
FunctionRouter buildNotesRouter({required NoteStore store}) =>
    FunctionRouter(logRequests: true)
      ..get('/notes', (req) async {
        final notes = await store.listByOwner(req.userId!);
        return RouteResponse.json([for (final note in notes) note.toJson()]);
      }, middleware: [requireUser()])
      ..get('/notes/:noteId', (req) async {
        final id = req.param('noteId');
        final note = await store.find(id);
        if (note == null || note.ownerId != req.userId) {
          throw NoteNotFound(id);
        }
        return RouteResponse.json(note.toJson());
      }, middleware: [requireUser()])
      ..post('/notes', (req) async {
        final text = req.jsonMap['text'];
        if (text is! String || text.trim().isEmpty) {
          throw const RouteError(
            422,
            type: 'text_required',
            message: 'A note needs some text.',
          );
        }
        final note = await store.create(ownerId: req.userId!, text: text);
        req.log('Created note ${note.id}');
        return RouteResponse.json(note.toJson(), status: 201);
      }, middleware: [requireUser()])
      ..onSchedule((req) async {
        req.log('${await store.count()} notes');
        return const RouteResponse.empty();
      });
