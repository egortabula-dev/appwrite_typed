import 'package:notes_function/notes_function.dart';

final FunctionRouter _router = buildNotesRouter(store: InMemoryNoteStore());

/// The entry point Appwrite runs.
Future<dynamic> main(dynamic context) => _router.handle(context);
