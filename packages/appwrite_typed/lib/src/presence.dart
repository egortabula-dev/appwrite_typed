import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/src/call_retry.dart';
import 'package:appwrite_typed/src/call_timeout.dart';
import 'package:appwrite_typed/src/mapping_failure.dart';
import 'package:appwrite_typed/src/observer.dart';
import 'package:appwrite_typed/src/partial_list.dart';
import 'package:appwrite_typed/src/presence_exceptions.dart';
import 'package:appwrite_typed/src/presence_roster.dart';
import 'package:appwrite_typed/src/query.dart';
import 'package:appwrite_typed/src/realtime_link.dart';
import 'package:appwrite_typed/src/row_events.dart';
import 'package:flutter/foundation.dart';
import 'package:fpdart/fpdart.dart';

/// The id of a presence. The server keeps one presence for each user and
/// picks its id at the first write; it is of little use to the app.
extension type const PresenceId(String value) implements Object {}

/// How a presence was written.
enum PresenceSource {
  /// By a request: `PresenceClient.set` or `update`. It lasts until it
  /// expires or is removed.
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
          listEquals(permissions, other.permissions) &&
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

/// Who sees the presence of the signed-in user.
///
/// The server lets a user give a presence to nobody but everybody, every
/// signed-in user, or themselves; a team or chosen users it refuses. To show
/// a presence only to a team, keep the team in its status or metadata and
/// let the app filter.
enum PresenceAudience {
  /// Only the user. Nobody else sees it, in a list or in a stream.
  onlyMe(null),

  /// Every signed-in user of the project.
  signedInUsers(['read("users")']);

  const PresenceAudience(this._permissions);

  /// What is sent; nothing for [onlyMe], which the server then makes.
  ///
  /// Never an empty list: with one, the server keeps a presence the user
  /// may not read, and the user can no longer change or remove it.
  final List<String>? _permissions;
}

/// Who is online, at one moment: the presences a `PresenceClient.watch`
/// shows, one for each user, sorted by user.
@immutable
final class PresenceRoster {
  /// Creates a [PresenceRoster] of [entries], sorted by user.
  PresenceRoster({
    required Iterable<UserPresence> entries,
    this.isTruncated = false,
  }) : entries = List.unmodifiable(
         entries.toList()..sort((a, b) => a.userId.compareTo(b.userId)),
       );

  /// The presences, one for each user, sorted by user.
  ///
  /// `expiresAt` of an entry can be older than on the server: a presence
  /// written again only to last longer gives no new roster.
  final List<UserPresence> entries;

  /// Whether more presences matched than the roster holds: see `maxEntries`
  /// of `PresenceClient.watch`.
  final bool isTruncated;

  /// The presence of [userId], or `None` when the user is not in the
  /// roster.
  Option<UserPresence> of(String userId) => Option.fromNullable(
    entries.where((presence) => presence.userId == userId).firstOrNull,
  );

  /// Whether [userId] is in the roster.
  bool isOnline(String userId) => of(userId).isSome();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PresenceRoster &&
          isTruncated == other.isTruncated &&
          listEquals(entries, other.entries);

  @override
  int get hashCode => Object.hash(isTruncated, Object.hashAll(entries));

  @override
  String toString() => 'PresenceRoster($entries)';
}

/// One value of a roster stream: who is online, or what went wrong.
typedef PresenceRosterResult = Either<WatchException, PresenceRoster>;

/// The presence of the signed-in user this client wrote last.
typedef _Mine = ({PresenceId id, PresenceAudience audience});

/// What `goOnline` shows.
typedef _Shown = ({
  String status,
  PresenceAudience audience,
  Map<String, Object?> metadata,
});

/// What the server answered to a presence sent over a connection: `None`
/// when it showed it, or why it refused.
typedef _Answer = Option<AppwriteException>;

/// A presence held by a connection of the client's own.
final class _Hold {
  _Hold(this.connection, this.shown, this.userId);

  final Realtime connection;
  _Shown shown;
  final String userId;
  Option<LinkWatch> watch = const Option.none();
  final lasted = Stopwatch()..start();

  /// Who waits for the next answer of the server.
  final waiting = <Completer<_Answer>>[];

  /// Whether a presence was sent: then the server removes it when the
  /// connection closes.
  bool wasSent = false;

  /// The id of the presence the server answered with, once it did.
  PresenceId? shownId;

  /// Tells everybody waiting [answer].
  void answer(_Answer answer) {
    final waiters = waiting.toList();
    waiting.clear();
    for (final waiter in waiters) {
      waiter.complete(answer);
    }
  }
}

/// How many times, 100 ms apart, a client asks whether the server has
/// removed the presence of a connection it closed. The server does it about
/// a quarter of a second after; a write before that would be removed with
/// it.
const _goneChecks = 30;

/// Who is online: the presence of the signed-in user, and a live list of
/// the presences of the others.
///
/// The server keeps one presence for each user, written by any of the
/// user's devices: the last write wins. A presence is shown two ways:
///
/// * [set] writes one that lasts a while, 15 minutes unless told: write it
///   again to stay;
/// * [goOnline] holds one while a realtime connection of the client's own
///   is open, and the server removes it when that connection closes: when
///   the app is closed, or loses the network for good.
///
/// [watch] gives who is online, kept up to date.
///
/// The calls that change the presence of the user run one after another,
/// in the order they were made.
///
/// Sign out after [clear] or [goOffline]: the connection of [goOnline] was
/// opened by the user, and keeps the presence until it closes.
class PresenceClient {
  /// Creates a [PresenceClient].
  ///
  /// The realtime connection given is used by [watch]; it may be the one of
  /// the other streams of the app. [goOnline] opens a connection of its own,
  /// with `Realtime.new` unless told.
  PresenceClient({
    required this._presences,
    required this._account,
    required this._realtime,
    this._observer = const Option.none(),
    this._timeout = const Some(defaultCallTimeout),
    this._retry = const Option.none(),
    this._openConnection = Realtime.new,
  });

  final Presences _presences;
  final Account _account;
  final Realtime _realtime;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;
  final Realtime Function(Client client) _openConnection;

  /// The longest status the server takes.
  static const maximumStatusLength = 255;

  /// The longest lifetime the server takes.
  static const maximumLifetime = Duration(days: 30);

  final _serverClock = ServerClock();
  _Mine? _mine;
  _Hold? _hold;
  Future<void>? _last;

  /// Runs [work] once every change asked before has finished.
  Future<T> _serially<T>(Future<T> Function() work) {
    final previous = _last;
    final result = previous == null
        ? Future.sync(work)
        : previous.then((_) => work());
    final done = result.then<void>((_) {}, onError: (Object _) {});
    _last = done;
    unawaited(
      done.whenComplete(() {
        if (identical(_last, done)) _last = null;
      }),
    );
    return result;
  }

  ClientCall _call(String method, [Option<String> itemId = const None()]) =>
      ClientCall(
        client: 'PresenceClient',
        method: method,
        targetKind: CallTargetKind.presence,
        target: 'presences',
        itemId: itemId,
      );

  /// Reads a page of the presences the user may see that match every filter
  /// of [where]. Expired presences are not among them.
  ///
  /// [after] is the `nextCursor` of the page before.
  TaskEither<GetPresencesException, PartialList<UserPresence>> list({
    List<EventFilter<UserPresence>> where = const [],
    List<Sort<UserPresence>> orderBy = const [],
    int limit = 25,
    Option<PresenceId> after = const Option.none(),
  }) {
    final call = _call('list');
    return _page(where, limit, after, orderBy: orderBy)
        .retried(_retry, _observer, call, within: _timeout)
        .timedOut(_timeout, GetPresencesTimedOut.new)
        .observed(_observer, call);
  }

  /// The presence of [userId], or `None`: the user shows none, it expired,
  /// or the user may not see it. The server does not tell these apart.
  TaskEither<GetPresencesException, Option<UserPresence>> getOf({
    required String userId,
  }) {
    final call = _call('getOf', Some(userId));
    return _page([PresenceFields.userId.equal(userId)], 1, const None())
        .flatMap<Option<UserPresence>>(
          (page) => switch (page.failures) {
            [final failure, ...] => TaskEither.left(
              GetPresencesMalformed(failure),
            ),
            _ => TaskEither.right(Option.fromNullable(page.items.firstOrNull)),
          },
        )
        .retried(_retry, _observer, call, within: _timeout)
        .timedOut(_timeout, GetPresencesTimedOut.new)
        .observed(_observer, call);
  }

  TaskEither<GetPresencesException, PartialList<UserPresence>> _page(
    List<EventFilter<UserPresence>> where,
    int limit,
    Option<PresenceId> after, {
    List<Sort<UserPresence>> orderBy = const [],
  }) =>
      TaskEither.tryCatch(
        () => _presences.list(
          queries: [
            ...filterQueries(where),
            for (final sort in orderBy) sort.toQuery(),
            Query.limit(limit),
            if (after case Some(:final value)) Query.cursorAfter(value.value),
          ],
        ),
        GetPresencesException.fromError,
      ).map(
        (list) =>
            [
              for (final presence in list.presences)
                Either.tryCatch(
                  () => decodePresence(presence.toMap()),
                  (error, stackTrace) => MappingFailure(
                    itemId: presence.$id,
                    error: error,
                    stackTrace: stackTrace,
                  ),
                ),
            ].toPartialList(
              total: Option.of(list.total),
              ids: [for (final presence in list.presences) presence.$id],
              limit: limit,
            ),
      );

  /// Shows [status] and [metadata] to [visibleTo] for [lifetime], 15
  /// minutes unless told; then the presence expires. Write it again before
  /// that to stay.
  ///
  /// Everything is written each time: what is not given is not kept from
  /// the write before. Ends the presence of [goOnline], when there is one,
  /// and waits for the server to remove it first, up to 3 seconds.
  ///
  /// When [visibleTo] is not what this client wrote last, the presence is
  /// removed first: who saw it is told it is gone, which a change of who
  /// may see it would not tell them. A client that wrote nothing yet does
  /// not know, and writes over what is there.
  TaskEither<SetPresenceException, UserPresence> set({
    required String status,
    required PresenceAudience visibleTo,
    Map<String, Object?> metadata = const {},
    Option<Duration> lifetime = const Option.none(),
  }) {
    final call = _call('set');
    if (_invalid(Some(status), Some(metadata), lifetime) case Some(
      :final value,
    )) {
      return TaskEither<SetPresenceException, UserPresence>.left(
        SetPresenceRejected(Some(value)),
      ).observed(_observer, call);
    }
    return TaskEither<SetPresenceException, UserPresence>(
      () => _serially(() async {
        try {
          await _endHoldAndWait();
          final mine = _mine;
          if (mine != null && mine.audience != visibleTo) {
            await _deleteQuietly(mine.id);
            _mine = null;
          }
          final written = await _put(
            status: status,
            visibleTo: visibleTo,
            metadata: metadata,
            lifetime: lifetime,
          );
          return Either<SetPresenceException, UserPresence>.tryCatch(
            () => decodePresence(written.toMap()),
            (error, stackTrace) => SetPresenceMalformed(
              MappingFailure(
                itemId: written.$id,
                error: error,
                stackTrace: stackTrace,
              ),
            ),
          ).map((presence) {
            _serverClock.heard(presence.updatedAt);
            _mine = (id: presence.id, audience: visibleTo);
            return presence;
          });
        } on Object catch (error, stackTrace) {
          return Left(SetPresenceException.fromError(error, stackTrace));
        }
      }),
    ).timedOut(_timeout, SetPresenceTimedOut.new).observed(_observer, call);
  }

  Future<models.Presence> _put({
    required String status,
    required PresenceAudience visibleTo,
    required Map<String, Object?> metadata,
    required Option<Duration> lifetime,
  }) async {
    Future<models.Presence> put(String id) => _presences.upsert(
      presenceId: id,
      status: status,
      permissions: visibleTo._permissions,
      metadata: metadata,
      expiresAt: _expiry(lifetime),
    );
    final id = _mine?.id.value ?? ID.unique();
    try {
      return await put(id);
    } on AppwriteException catch (error) {
      switch (error) {
        // The id is of another user now: somebody else signed in. The
        // server finds the presence of this one by itself.
        case AppwriteException(type: 'presence_already_exists') ||
            AppwriteException(type: 'presence_not_found'):
          _mine = null;
          return put(ID.unique());
        // The presence was being removed as it was written: the one of a
        // connection that closed on another device.
        case AppwriteException(type: 'document_not_found'):
          _mine = null;
          await Future<void>.delayed(const Duration(milliseconds: 300));
          return put(ID.unique());
        case _:
          rethrow;
      }
    }
  }

  String? _expiry(Option<Duration> lifetime) => lifetime
      .map(
        (lifetime) =>
            _serverClock.now().add(lifetime).toUtc().toIso8601String(),
      )
      .toNullable();

  /// Shows [status] and [metadata] to [visibleTo] while a realtime
  /// connection of the client's own is open. The server removes the
  /// presence when the connection closes: on [goOffline], when the app is
  /// closed, or when the network is lost for good. After a short loss the
  /// connection comes back and shows the presence again; who watches sees
  /// it leave and come back.
  ///
  /// Calling it again changes what is shown. When [visibleTo] changes, the
  /// presence is removed first, as by [set]. Ends with [goOffline].
  ///
  /// Gives the answer of the server once it came. `TimedOut` means none came
  /// in time: the presence is still being sent, until [goOffline]. A
  /// [goOffline] made before the answer came ends the wait with a success.
  TaskEither<SetPresenceException, Unit> goOnline({
    required String status,
    required PresenceAudience visibleTo,
    Map<String, Object?> metadata = const {},
  }) {
    final call = _call('goOnline');
    if (_invalid(Some(status), Some(metadata), const None()) case Some(
      :final value,
    )) {
      return TaskEither<SetPresenceException, Unit>.left(
        SetPresenceRejected(Some(value)),
      ).observed(_observer, call);
    }
    return TaskEither<SetPresenceException, Unit>(() async {
      final sent =
          await _serially<Either<SetPresenceException, Future<_Answer>>>(
            () async {
              try {
                // A guest would be refused on the connection: ask the server
                // first.
                final user = await _account.get();
                final shown = (
                  status: status,
                  audience: visibleTo,
                  metadata: metadata,
                );
                var hold = _hold;
                if (hold != null && hold.shown.audience != visibleTo) {
                  // Who saw it is told it is gone.
                  await _endHoldAndWait();
                  hold = null;
                }
                if (hold == null) {
                  final mine = _mine;
                  if (mine != null && mine.audience != visibleTo) {
                    await _deleteQuietly(mine.id);
                    _mine = null;
                  }
                  hold = _start(shown, user.$id);
                }
                hold.shown = shown;
                return Right(_send(hold));
              } on Object catch (error, stackTrace) {
                return Left(SetPresenceException.fromError(error, stackTrace));
              }
            },
          );
      return switch (sent) {
        Left(:final value) => Left(value),
        Right(:final value) => switch (await value) {
          Some(:final value) => Left(
            SetPresenceException.fromError(value, StackTrace.current),
          ),
          None() => const Right(unit),
        },
      };
    }).timedOut(_timeout, SetPresenceTimedOut.new).observed(_observer, call);
  }

  _Hold _start(_Shown shown, String userId) {
    final hold = _Hold(_openConnection(_presences.client), shown, userId);
    _hold = hold;
    hold.watch = RealtimeLink.of(hold.connection).map(
      (link) => link.join(
        onLost: () => _tellHold(const WatchNoConnection()),
        onBack: () {},
        revive: () => _resend(hold),
        onAnswer: (frame) => _answered(hold, frame),
      ),
    );
    _observer.map(
      (observer) => safely(() => observer.onListen(_call('online'))),
    );
    return hold;
  }

  void _resend(_Hold hold) {
    hold.wasSent = true;
    hold.connection.upsertPresence(
      status: hold.shown.status,
      presenceId: (hold.shownId ?? _mine?.id)?.value ?? ID.unique(),
      permissions: hold.shown.audience._permissions,
      metadata: hold.shown.metadata,
    );
  }

  /// Sends what [hold] shows; gives the answer of the server, when the
  /// connection is one whose answers can be heard.
  Future<_Answer> _send(_Hold hold) {
    if (hold.watch.isNone()) {
      _resend(hold);
      return Future.value(const None());
    }
    final answer = Completer<_Answer>();
    hold.waiting.add(answer);
    _resend(hold);
    return answer.future;
  }

  void _answered(_Hold hold, Map<String, dynamic> frame) {
    if (!identical(_hold, hold)) return;
    switch (frame) {
      case {
        'type': 'response',
        'data': {'to': 'presence', 'presence': final Map<String, dynamic> data},
      }:
        try {
          final presence = decodePresence(data);
          _serverClock.heard(presence.updatedAt);
          hold.shownId = presence.id;
          _mine = (id: presence.id, audience: hold.shown.audience);
        } on Object {
          // The answer is of no use, but it says the presence is shown.
        }
        hold.answer(const None());
      case {'type': 'error', 'data': final Map<String, dynamic> data}:
        final refusal = _refusal(data);
        hold.answer(Some(refusal));
        _tellHold(WatchRejected(Option.fromNullable(refusal.message)));
        // The SDK would send it again on every connection, and be refused
        // again: stop.
        unawaited(
          _serially(() async {
            if (identical(_hold, hold)) await _endHold();
          }).catchError((Object _) {}),
        );
    }
  }

  /// What a refusal over the socket means: a code of its own, which is
  /// that of a request only when the user is not signed in.
  static AppwriteException _refusal(Map<String, dynamic> data) =>
      AppwriteException(
        data['message']?.toString(),
        switch (int.tryParse('${data['code']}')) {
          401 => 401,
          _ => 400,
        },
      );

  void _tellHold(WatchException failure) => _observer.map(
    (observer) =>
        safely(() => observer.onStreamFailure(_call('online'), failure)),
  );

  /// Ends the presence of [goOnline]: the connection closes, and the server
  /// removes the presence. Does nothing when there is none.
  Future<void> goOffline() => _serially(_endHold);

  Future<void> _endHold() async {
    final hold = _hold;
    if (hold == null) return;
    _hold = null;
    hold.watch.map((watch) => watch.leave());
    // Whoever waits for an answer asked before this: what they asked is
    // done, and undone.
    hold.answer(const None());
    await hold.connection.disconnect();
    // A connection still being opened is not closed by that: close it
    // once it is open.
    if (RealtimeLink.of(hold.connection) case Some(
      value: final link,
    ) when link.isOpening) {
      await link.settled().timeout(
        const Duration(seconds: 10),
        onTimeout: () {},
      );
      await hold.connection.disconnect();
    }
    _observer.map(
      (observer) =>
          safely(() => observer.onClose(_call('online'), hold.lasted.elapsed)),
    );
  }

  /// Ends the presence of [goOnline], and waits until the server has
  /// removed it: a write before that would be removed with it.
  Future<void> _endHoldAndWait() async {
    final hold = _hold;
    if (hold == null) return;
    await _endHold();
    if (!hold.wasSent) return;
    _mine = null;
    for (var check = 0; check < _goneChecks; check++) {
      if (await _isGone(hold)) return;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<bool> _isGone(_Hold hold) async {
    if (hold.shownId case final id?) {
      try {
        await _presences.get(presenceId: id.value);
        return false;
      } on AppwriteException catch (error) {
        if (error.type == 'presence_not_found') return true;
        rethrow;
      }
    }
    final list = await _presences.list(
      queries: [Query.equal('userId', hold.userId), Query.limit(1)],
    );
    return switch (list.presences) {
      [final presence, ...] => presence.source != PresenceSource.realtime.name,
      _ => true,
    };
  }

  /// Changes what the presence shows: only what is given. Who sees it stays
  /// as it was; [set] or [goOnline] change that.
  ///
  /// [lifetime] counts from now. A presence of [goOnline] has none: it lasts
  /// while the connection is open, and the lifetime is not used.
  ///
  /// `NotSet` when the user shows no presence.
  TaskEither<UpdatePresenceException, Unit> update({
    Option<String> status = const Option.none(),
    Option<Map<String, Object?>> metadata = const Option.none(),
    Option<Duration> lifetime = const Option.none(),
  }) {
    final call = _call('update');
    if (_invalid(status, metadata, lifetime) case Some(:final value)) {
      return TaskEither<UpdatePresenceException, Unit>.left(
        UpdatePresenceRejected(Some(value)),
      ).observed(_observer, call);
    }
    return TaskEither<UpdatePresenceException, Unit>(() async {
      final done =
          await _serially<Either<UpdatePresenceException, Future<_Answer>>>(
            () async {
              if (_hold case final hold?) {
                hold.shown = (
                  status: status.getOrElse(() => hold.shown.status),
                  audience: hold.shown.audience,
                  metadata: metadata.getOrElse(() => hold.shown.metadata),
                );
                return Right(_send(hold));
              }
              try {
                Future<void> patch(PresenceId id) => _presences.update(
                  presenceId: id.value,
                  status: status.toNullable(),
                  metadata: metadata.toNullable(),
                  expiresAt: _expiry(lifetime),
                );
                final cached = _mine?.id;
                if (cached != null) {
                  try {
                    await patch(cached);
                    return Right(Future.value(const None()));
                  } on AppwriteException catch (error) {
                    if (error.type != 'presence_not_found') rethrow;
                    _mine = null;
                  }
                }
                final found = await _findMine();
                if (found == null) return const Left(UpdatePresenceNotSet());
                await patch(found);
                return Right(Future.value(const None()));
              } on Object catch (error, stackTrace) {
                return Left(
                  UpdatePresenceException.fromError(error, stackTrace),
                );
              }
            },
          );
      return switch (done) {
        Left(:final value) => Left(value),
        Right(:final value) => switch (await value) {
          Some(:final value) => Left(
            UpdatePresenceException.fromError(value, StackTrace.current),
          ),
          None() => const Right(unit),
        },
      };
    }).timedOut(_timeout, UpdatePresenceTimedOut.new).observed(_observer, call);
  }

  /// Removes the presence of the user now, from every device: who watches
  /// is told at once. Ends the presence of [goOnline] too. Succeeds when
  /// there is nothing to remove.
  TaskEither<ClearPresenceException, Unit> clear() =>
      TaskEither<ClearPresenceException, Unit>(
            () => _serially(() async {
              try {
                await _endHoldAndWait();
                final cached = _mine?.id;
                _mine = null;
                if (cached != null && await _deleteQuietly(cached)) {
                  return const Right(unit);
                }
                if (await _findMine() case final found?) {
                  await _deleteQuietly(found);
                }
                return const Right(unit);
              } on Object catch (error, stackTrace) {
                return Left(
                  ClearPresenceException.fromError(error, stackTrace),
                );
              }
            }),
          )
          .timedOut(_timeout, ClearPresenceTimedOut.new)
          .observed(_observer, _call('clear'));

  /// Deletes the presence [id]; false when there is none to delete.
  Future<bool> _deleteQuietly(PresenceId id) async {
    try {
      await _presences.delete(presenceId: id.value);
      return true;
    } on AppwriteException catch (error) {
      if (error.type == 'presence_not_found') return false;
      rethrow;
    }
  }

  /// The id of the presence of the signed-in user, asked of the server, or
  /// null when the user shows none.
  Future<PresenceId?> _findMine() async {
    final user = await _account.get();
    final list = await _presences.list(
      queries: [Query.equal('userId', user.$id), Query.limit(1)],
    );
    return switch (list.presences) {
      [final presence, ...] => PresenceId(presence.$id),
      _ => null,
    };
  }

  /// Who is online, kept up to date: the presences the user may see that
  /// match every filter of [where], one for each user.
  ///
  /// The first value comes once they are read. Then each change gives a
  /// new [PresenceRoster]: a user comes, leaves, or shows something else.
  /// A presence leaves the roster when it expires, without a word from the
  /// server, which sends none.
  ///
  /// The server says nothing to a user who may no longer see a presence;
  /// the roster is read again every [refreshEvery] to drop such ones, and
  /// after every reconnect, to learn what happened meanwhile. A lost
  /// connection gives [WatchNoConnection], and the stream goes on with what
  /// it knew. A failed read gives [WatchReadFailed], and the read is tried
  /// again. At most [maxEntries] presences are held, more than 0.
  ///
  /// Every listener gets a subscription and reads of its own.
  Stream<PresenceRosterResult> watch({
    List<EventFilter<UserPresence>> where = const [],
    Option<Duration> refreshEvery = const Some(Duration(minutes: 1)),
    int maxEntries = 1000,
  }) {
    if (maxEntries < 1) {
      throw ArgumentError.value(maxEntries, 'maxEntries', 'must be above 0');
    }
    return watchRoster(
      realtime: _realtime,
      serverClock: _serverClock,
      where: where,
      refreshEvery: refreshEvery,
      maxEntries: maxEntries,
      read: (where, limit, after) {
        final call = _call('list');
        return _page(where, limit, after)
            .retried(_retry, _observer, call, within: _timeout)
            .timedOut(_timeout, GetPresencesTimedOut.new);
      },
    ).observed(_observer, _call('watch'));
  }

  /// Why the server would refuse what is to be shown, or `None`.
  static Option<String> _invalid(
    Option<String> status,
    Option<Map<String, Object?>> metadata,
    Option<Duration> lifetime,
  ) {
    if (status case Some(
      :final value,
    ) when value.isEmpty || value.length > maximumStatusLength) {
      return const Some(
        'The status must be 1 to $maximumStatusLength characters long.',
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
    ) when value <= Duration.zero || value > maximumLifetime) {
      return const Some(
        'The lifetime must be above zero and at most 30 days.',
      );
    }
    return const None();
  }
}
