import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/presence_exceptions.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';

/// The presences of the users of the project, managed with an API key: what
/// a function or a backend shows of the users of the application, such as
/// a user that is busy on a call or a bot that is online.
///
/// The server keeps one presence for each user: a second write for a user
/// changes the presence that is there. The key writes the presence of any
/// user, with any permissions; without them, only the user sees it.
///
/// An API key needs the `presences.read` scope to read and
/// `presences.write` to write.
final class ProjectPresences {
  /// Creates a [ProjectPresences].
  ///
  /// The time limit bounds each request, the retry policy repeats one that
  /// failed for a passing reason, and the observer hears about every one.
  // Private named parameters are Dart 3.12, newer than a server package.
  ProjectPresences({
    required Presences presences,
    Option<ClientObserver> observer = const Option.none(),
    Option<Duration> timeout = const Some(defaultCallTimeout),
    Option<RetryPolicy> retry = const Option.none(),
  }) : _presences = presences,
       _observer = observer,
       _timeout = timeout,
       _retry = retry;

  final Presences _presences;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;

  /// The longest status the server takes.
  static const int maximumStatusLength = maximumPresenceStatusLength;

  /// The longest lifetime the server takes.
  static const Duration maximumLifetime = maximumPresenceLifetime;

  /// Reads the presence [id]. One that has expired is not found.
  TaskEither<GetProjectPresenceException, UserPresence> get(PresenceId id) =>
      _run(
        'get',
        Some(id.value),
        () => _presences.get(presenceId: id.value),
        getProjectPresenceExceptionOf,
        GetProjectPresenceTimedOut.new,
      ).flatMap((presence) => _read(presence, GetProjectPresenceMalformed.new));

  /// The presence of the user [userId], or `None` when the user shows none
  /// or it has expired.
  TaskEither<GetProjectPresenceException, Option<UserPresence>> getOf(
    String userId,
  ) =>
      _run(
        'getOf',
        Some(userId),
        () => _presences.list(
          queries: [
            ...filterQueries([PresenceFields.userId.equal(userId)]),
            Query.limit(1),
          ],
          total: false,
        ),
        getProjectPresenceExceptionOf,
        GetProjectPresenceTimedOut.new,
      ).flatMap(
        (list) => switch (list.presences) {
          [] => TaskEither.right(const None()),
          [final presence, ...] => _read(
            presence,
            GetProjectPresenceMalformed.new,
          ).map(Some.new),
        },
      );

  /// Reads a page of the presences that match every filter of [where],
  /// sorted by [orderBy]. Expired presences are not among them.
  ///
  /// [limit] is the size of the page; the next page starts after the
  /// `nextCursor` of this one, given as [after]. With [total] the server
  /// also counts the presences that match.
  TaskEither<ListProjectPresencesException, PartialList<UserPresence>> list({
    List<Filter<UserPresence>> where = const [],
    List<Sort<UserPresence>> orderBy = const [],
    int limit = 25,
    Option<PresenceId> after = const Option.none(),
    bool total = true,
  }) =>
      _run(
        'list',
        const None(),
        () => _presences.list(
          queries: [
            ...filterQueries(where),
            for (final sort in orderBy) sort.toQuery(),
            Query.limit(limit),
            if (after case Some(:final value)) Query.cursorAfter(value.value),
          ],
          total: total,
        ),
        listProjectPresencesExceptionOf,
        ListProjectPresencesTimedOut.new,
      ).map(
        (list) =>
            [
              for (final presence in list.presences)
                Either.tryCatch(
                  () => UserPresence.fromMap(presence.toMap()),
                  (error, stackTrace) => MappingFailure(
                    itemId: presence.$id,
                    error: error,
                    stackTrace: stackTrace,
                  ),
                ),
            ].toPartialList(
              total: total ? Option.of(list.total) : const None(),
              ids: [for (final presence in list.presences) presence.$id],
              limit: limit,
            ),
      );

  /// Shows [status] and [metadata] of the user [userId] for [lifetime], 15
  /// minutes unless told; then the presence expires.
  ///
  /// Everything is written each time: what is not given is not kept from
  /// the write before. [permissions] say who sees it; without them only
  /// the user does. A user that is not there is
  /// [SetProjectPresenceNotFound]. The status, the metadata and the
  /// lifetime are checked before anything is sent.
  TaskEither<SetProjectPresenceException, UserPresence> set({
    required String userId,
    required String status,
    Map<String, Object?> metadata = const {},
    Option<Duration> lifetime = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) {
    if (presenceMistake(
          status: Some(status),
          metadata: Some(metadata),
          lifetime: lifetime,
        )
        case Some(:final value)) {
      return TaskEither.left(SetProjectPresenceRejected(Some(value)));
    }
    return _run(
      'set',
      Some(userId),
      () => _presences.upsert(
        // The server keeps the id of the presence the user has.
        presenceId: ID.unique(),
        userId: userId,
        status: status,
        metadata: metadata,
        expiresAt: _expiry(lifetime),
        permissions: permissions.toNullable(),
      ),
      setProjectPresenceExceptionOf,
      SetProjectPresenceTimedOut.new,
    ).flatMap((presence) => _read(presence, SetProjectPresenceMalformed.new));
  }

  /// Changes what is given of the presence [id] of the user [userId]; the
  /// rest stays. A [lifetime] counts from now.
  TaskEither<UpdateProjectPresenceException, UserPresence> update(
    PresenceId id, {
    required String userId,
    Option<String> status = const Option.none(),
    Option<Map<String, Object?>> metadata = const Option.none(),
    Option<Duration> lifetime = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) {
    if (presenceMistake(status: status, metadata: metadata, lifetime: lifetime)
        case Some(:final value)) {
      return TaskEither.left(UpdateProjectPresenceRejected(Some(value)));
    }
    return _run(
      'update',
      Some(id.value),
      () => _presences.update(
        presenceId: id.value,
        userId: userId,
        status: status.toNullable(),
        metadata: metadata.toNullable(),
        expiresAt: _expiry(lifetime),
        permissions: permissions.toNullable(),
      ),
      updateProjectPresenceExceptionOf,
      UpdateProjectPresenceTimedOut.new,
    ).flatMap(
      (presence) => _read(presence, UpdateProjectPresenceMalformed.new),
    );
  }

  /// Removes the presence [id]: the user shows nothing until it is written
  /// again.
  TaskEither<DeleteProjectPresenceException, Unit> delete(PresenceId id) =>
      _run(
        'delete',
        Some(id.value),
        () async {
          await _presences.delete(presenceId: id.value);
          return unit;
        },
        deleteProjectPresenceExceptionOf,
        DeleteProjectPresenceTimedOut.new,
      );

  static String? _expiry(Option<Duration> lifetime) => lifetime
      .map((value) => DateTime.now().toUtc().add(value).toIso8601String())
      .toNullable();

  static TaskEither<E, UserPresence> _read<E>(
    models.Presence presence,
    E Function(MappingFailure failure) malformed,
  ) => TaskEither.fromEither(
    Either.tryCatch(
      () => UserPresence.fromMap(presence.toMap()),
      (error, stackTrace) => malformed(
        MappingFailure(
          itemId: presence.$id,
          error: error,
          stackTrace: stackTrace,
        ),
      ),
    ),
  );

  TaskEither<E, T> _run<E, T>(
    String method,
    Option<String> itemId,
    Future<T> Function() request,
    E Function(Object error, StackTrace stackTrace) classify,
    E Function() timedOut,
  ) {
    final call = ClientCall(
      client: 'ProjectPresences',
      method: method,
      targetKind: CallTargetKind.presence,
      target: 'presences',
      itemId: itemId,
    );
    return TaskEither.tryCatch(request, classify)
        .retried(_retry, _observer, call, within: _timeout)
        .timedOut(_timeout, timedOut)
        .observed(_observer, call);
  }
}
