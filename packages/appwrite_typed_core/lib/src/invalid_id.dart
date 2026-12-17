/// What the server answers, with `general_argument_invalid`, when the id of
/// a row in the path of a request is not one a row can have: longer than 36
/// characters, or with a character an id may not hold.
final _invalidRowId = RegExp(r'^Invalid `(rowId|documentId)` param');

/// Whether [message], the text of a `general_argument_invalid` answer, says
/// the id of the row the request names is not a valid id.
///
/// No row can have such an id, so for a read or a change of one row by its
/// id this means the same as `row_not_found`: there is no such row.
bool isInvalidRowIdMessage(String message) => _invalidRowId.hasMatch(message);
