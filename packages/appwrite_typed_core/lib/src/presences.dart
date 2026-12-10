import 'dart:convert';

import 'package:appwrite_typed_core/src/partial_list.dart';
import 'package:appwrite_typed_core/src/query.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';

/// The id of a presence. The server keeps one presence for each user and
/// picks its id at the first write; it is of little use to the app.
extension type const PresenceId(String value) implements Object {}

/// How a presence was written.
enum PresenceSource {
  /// By a request: `set` or `update` of `PresenceClient`, or a server with
  /// an API key. It lasts until it expires or is removed.
  rest,

  /// Over a realtime connection: `PresenceClient.goOnline`. It lasts while
  /// that connection is open.
  realtime,

  /// A way this build does not know.
  other,
}

/// What a user shows the others: that they are here, and what they do.
@immutable
final class UserPresence {
  /// Creates a [UserPresence].
  const UserPresence({
    required this.id,
    required this.userId,
    required this.status,
    required this.metadata,
    required this.expiresAt,
    required this.source,
    required this.permissions,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Reads a presence as the server sends it: in an answer, a list or an
  /// event. What does not read throws.
  factory UserPresence.fromMap(Map<String, dynamic> map) => UserPresence(
    id: PresenceId(map[r'$id'] as String),
    userId: map['userId'] as String,
    status: map['status'] as String,
    metadata: switch (map['metadata']) {
      null => const {},
      // An empty object comes as an empty list over the socket.
      List(isEmpty: true) => const {},
      final Map<dynamic, dynamic> metadata => Map.unmodifiable(
        metadata.cast<String, Object?>(),
      ),
      final other => throw FormatException('metadata is not an object', other),
    },
    expiresAt: DateTime.parse(map['expiresAt'] as String),
    source: switch (map['source']) {
      'rest' => PresenceSource.rest,
      'realtime' => PresenceSource.realtime,
      _ => PresenceSource.other,
    },
    permissions: List.unmodifiable(
      (map[r'$permissions'] as List? ?? const []).cast<String>(),
    ),
    createdAt: DateTime.parse(map[r'$createdAt'] as String),
    updatedAt: DateTime.parse(map[r'$updatedAt'] as String),
  );

  /// The id of the presence.
  final PresenceId id;

  /// The user it is the presence of.
  final String userId;

  /// What the user shows, such as `online`, `away` or `typing`: up to 255
  /// characters, picked by the app.
  final String status;

  /// More of what the user shows, as the app wrote it: the document they
  /// look at, the chat they type in. It cannot be filtered by on the
  /// server.
  final Map<String, Object?> metadata;

  /// When the presence expires, by the clock of the server. A presence of
  /// a connection gets 30 days, and is removed when the connection closes.
  final DateTime expiresAt;

  /// How the presence was written.
  final PresenceSource source;

  /// The permissions of the presence, as the server keeps them.
  final List<String> permissions;

  /// When the presence was written first.
  final DateTime createdAt;

  /// When the presence was written last.
  final DateTime updatedAt;

  /// Whether the presence has expired at [now], a time of the server.
  bool isExpiredAt(DateTime now) => !expiresAt.isAfter(now);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserPresence &&
          id == other.id &&
          userId == other.userId &&
          status == other.status &&
          jsonEncode(metadata) == jsonEncode(other.metadata) &&
          expiresAt == other.expiresAt &&
          source == other.source &&
          jsonEncode(permissions) == jsonEncode(other.permissions) &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode => Object.hash(id, userId, status, expiresAt, updatedAt);

  @override
  String toString() =>
      'UserPresence(userId: $userId, status: $status, source: ${source.name})';
}

/// The fields of a presence to filter and sort by. The metadata is not
/// among them: the server cannot filter by it.
abstract final class PresenceFields {
  /// The id of the presence.
  static const id = IdColumn<UserPresence, PresenceId>();

  /// The user.
  static const userId = StringColumn<UserPresence>('userId');

  /// The status.
  static const status = StringColumn<UserPresence>('status');

  /// How the presence was written.
  static const source = EnumColumn<UserPresence, PresenceSource>(
    'source',
    _sourceValue,
  );

  /// When the presence expires.
  static const expiresAt = DateTimeColumn<UserPresence>('expiresAt');

  /// When the presence was written first.
  static const createdAt = DateTimeColumn<UserPresence>(r'$createdAt');

  /// When the presence was written last.
  static const updatedAt = DateTimeColumn<UserPresence>(r'$updatedAt');

  static String _sourceValue(PresenceSource source) => source.name;
}

/// The cursors of a page of presences, with the type of their ids.
extension PresencePageCursors on PartialList<UserPresence> {
  /// What to pass as `after` for the page after this one, or `None` when
  /// this page came shorter than the limit.
  Option<PresenceId> get nextCursor => nextRowId.map(PresenceId.new);
}

/// The longest status the server takes.
const maximumPresenceStatusLength = 255;

/// The longest lifetime of a presence the server takes.
const maximumPresenceLifetime = Duration(days: 30);

/// What is wrong with a presence about to be written, told before it is
/// sent, or `None` when nothing is.
Option<String> presenceMistake({
  Option<String> status = const Option.none(),
  Option<Map<String, Object?>> metadata = const Option.none(),
  Option<Duration> lifetime = const Option.none(),
}) {
  if (status case Some(
    :final value,
  ) when value.isEmpty || value.length > maximumPresenceStatusLength) {
    return const Some(
      'The status must be 1 to $maximumPresenceStatusLength characters long.',
    );
  }
  if (metadata case Some(:final value)) {
    try {
      jsonEncode(value);
      // What cannot be sent is a mistake of the caller, told as a value.
      // ignore: avoid_catching_errors
    } on JsonUnsupportedObjectError catch (error) {
      final kind = error.unsupportedObject.runtimeType;
      return Some('The metadata must be JSON: a $kind is not.');
    }
  }
  if (lifetime case Some(
    :final value,
  ) when value <= Duration.zero || value > maximumPresenceLifetime) {
    return const Some('The lifetime must be above zero and at most 30 days.');
  }
  return const None();
}
