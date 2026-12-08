import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart';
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
