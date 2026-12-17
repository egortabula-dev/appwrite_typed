import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:fpdart/fpdart.dart';

/// Adapts an SDK [Row] to the map shape the models decode from.
extension RowX on Row {
  /// The row columns together with the system fields under their `$` keys.
  Map<String, dynamic> toModelMap() => {
    ...data,
    r'$id': $id,
    r'$createdAt': $createdAt,
    r'$updatedAt': $updatedAt,
  };
}

/// The row [read] gives, or `None` when the server answers that it has no
/// such row, or that its id is not one a row can have
/// ([ServerAnswer.isNoSuchRow]). Any other error is thrown on.
Future<Option<Row>> rowOrNone(Future<Row> Function() read) async {
  try {
    return Some(await read());
  } on AppwriteException catch (error) {
    if (error.isNoSuchRow) return const None();
    rethrow;
  }
}
