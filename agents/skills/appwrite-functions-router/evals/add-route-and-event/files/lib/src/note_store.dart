/// A note of a user.
final class Note {
  /// A note [id] with [text], written by [ownerId].
  const Note({required this.id, required this.ownerId, required this.text});

  /// The id of the note.
  final String id;

  /// The id of the user who wrote it.
  final String ownerId;

  /// What it says.
  final String text;

  /// The note as the routes answer it.
  Map<String, Object?> toJson() => {'id': id, 'ownerId': ownerId, 'text': text};
}

/// Where the notes are kept.
abstract interface class NoteStore {
  /// The notes of [ownerId], oldest first.
  Future<List<Note>> listByOwner(String ownerId);

  /// The note [id], or null when there is none.
  Future<Note?> find(String id);

  /// Keeps a new note of [ownerId] with [text].
  Future<Note> create({required String ownerId, required String text});

  /// Removes the note [id]; does nothing when there is none.
  Future<void> delete(String id);

  /// How many notes there are.
  Future<int> count();
}

/// Notes in memory, for now.
final class InMemoryNoteStore implements NoteStore {
  final _notes = <String, Note>{};
  var _next = 1;

  @override
  Future<List<Note>> listByOwner(String ownerId) async => [
    for (final note in _notes.values)
      if (note.ownerId == ownerId) note,
  ];

  @override
  Future<Note?> find(String id) async => _notes[id];

  @override
  Future<Note> create({required String ownerId, required String text}) async {
    final note = Note(id: 'n${_next++}', ownerId: ownerId, text: text);
    return _notes[note.id] = note;
  }

  @override
  Future<void> delete(String id) async => _notes.remove(id);

  @override
  Future<int> count() async => _notes.length;
}
