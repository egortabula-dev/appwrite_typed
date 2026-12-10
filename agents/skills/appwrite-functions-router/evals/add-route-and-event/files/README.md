# notes_function

The Appwrite function behind the notes app. Users of the app call it through
the SDK (`execute: users`); every route answers only the caller's own notes.

- `GET /notes`: the caller's notes.
- `GET /notes/:noteId`: one of the caller's notes; 404 for any other.
- `POST /notes` `{"text": "..."}`: creates a note; 422 without text.
- Schedule `0 4 * * *`: logs how many notes there are.

Deployed by hand from the console: runtime `dart-3.11`, entrypoint
`lib/main.dart`, build command `dart pub get`. Notes live in memory for now
(`InMemoryNoteStore`); a table comes later.
