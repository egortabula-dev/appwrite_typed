import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'package:appwrite_typed/src/mapping_failure.dart';
import 'package:appwrite_typed/src/partial_list.dart';
import 'package:fpdart/fpdart.dart';

/// The row of [page], which is asked for at most one, or `None` when it came
/// empty.
///
/// A row that does not decode fails with what [onMalformed] makes of it: one
/// row that is there must not look like none.
TaskEither<E, Option<T>> onlyRow<E, T>(
  TaskEither<E, PartialList<T>> page, {
  required E Function(MappingFailure failure) onMalformed,
}) => page.flatMap(
  (rows) => switch (rows.failures) {
    [final first, ...] => TaskEither.left(onMalformed(first)),
    [] => TaskEither.right(rows.items.firstOption),
  },
);

/// The row [read] gives, or `None` when the server answers that it has no
/// such row. Any other error is thrown on.
Future<Option<Row>> rowOrNone(Future<Row> Function() read) async {
  try {
    return Some(await read());
  } on AppwriteException catch (error) {
    if (error.type case 'row_not_found' || 'document_not_found') {
      return const None();
    }
    rethrow;
  }
}

/// The row [read] finds, or the one [create] makes when there is none.
///
/// Two callers can both find nothing and both create. The server lets one of
/// them through, and the other gets a failure that [isTaken] tells from the
/// rest: the row is there now, so it is read once more. When there is still
/// nothing to read, it was another row that stood in the way, and the failure
/// of [create] is returned.
TaskEither<E, T> readOrCreate<E, T>({
  required TaskEither<E, Option<T>> read,
  required TaskEither<E, T> create,
  required bool Function(E failure) isTaken,
}) => read.flatMap(
  (found) => found.match(
    () => create.orElse(
      (failure) => isTaken(failure)
          ? read.flatMap((row) => TaskEither.fromOption(row, () => failure))
          : TaskEither.left(failure),
    ),
    TaskEither.right,
  ),
);
