import 'package:appwrite_typed_core/src/team_ids.dart';

/// Ready-made sets of row permissions for the common cases.
///
/// Each set is the value of the `permissions` argument of the create,
/// update and upsert methods of a generated client:
///
/// ```dart
/// posts.createPost(
///   payload: payload,
///   permissions: Option.of(RowPermissions.publicRead(ownerId: userId)),
/// );
/// ```
///
/// Row permissions only decide who reads, updates and deletes one row, and
/// only when row security is enabled on the table. Who may create rows is a
/// permission of the table itself and cannot be set on a row.
///
/// For anything these sets do not cover, build the list with `Permission`
/// and `Role` of the SDK. The strings here are the ones those build.
abstract final class RowPermissions {
  /// Only the user with [ownerId] reads, updates and deletes the row.
  ///
  /// For private data: drafts, settings, personal notes.
  static List<String> private({required String ownerId}) => [
    _read('user:$ownerId'),
    ..._write('user:$ownerId'),
  ];

  /// Everyone reads the row, signed in or not. Only the user with [ownerId]
  /// updates and deletes it.
  ///
  /// For public content with an author: posts, comments, listings.
  static List<String> publicRead({required String ownerId}) => [
    _read('any'),
    ..._write('user:$ownerId'),
  ];

  /// Every signed-in user reads the row. Only the user with [ownerId]
  /// updates and deletes it.
  ///
  /// For content visible inside the app but not to guests.
  static List<String> usersRead({required String ownerId}) => [
    _read('users'),
    ..._write('user:$ownerId'),
  ];

  /// Every member of the team with [teamId] reads the row. Only the user
  /// with [ownerId] updates and deletes it.
  ///
  /// For content shared with a group but edited by its author.
  static List<String> teamRead({
    required TeamId teamId,
    required String ownerId,
  }) => [_read('team:${teamId.value}'), ..._write('user:$ownerId')];

  /// Every member of the team with [teamId] reads, updates and deletes the
  /// row.
  ///
  /// For data a group works on together.
  static List<String> team({required TeamId teamId}) => [
    _read('team:${teamId.value}'),
    ..._write('team:${teamId.value}'),
  ];

  /// Everyone reads the row, and nobody updates or deletes it through the
  /// client SDK. A server with an API key still can.
  ///
  /// For reference data: catalogs, dictionaries.
  static List<String> readOnly() => [_read('any')];

  static String _read(String role) => 'read("$role")';

  static String _update(String role) => 'update("$role")';

  static String _delete(String role) => 'delete("$role")';

  static List<String> _write(String role) => [_update(role), _delete(role)];
}
