import 'package:appwrite/models.dart';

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
