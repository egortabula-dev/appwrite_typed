/// The new row [row] as the server takes it inside the row it is created
/// with: in the column of a relationship, in place of an id.
///
/// The server keeps the permissions of such a row as they are sent. It does
/// not turn `write` into `update` and `delete`, as it does for any other
/// row, and `write` itself lets nobody do anything, so it is replaced here.
Map<String, dynamic> newRelatedRow(Map<String, dynamic> row) => {
  ...row,
  if (row[r'$permissions'] case final List<String> permissions)
    r'$permissions': <String>{
      for (final permission in permissions)
        if (permission.startsWith('write(')) ...[
          permission.replaceFirst('write', 'update'),
          permission.replaceFirst('write', 'delete'),
        ] else
          permission,
    }.toList(),
};
