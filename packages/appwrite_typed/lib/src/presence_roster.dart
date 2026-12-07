import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/partial_list.dart';
import 'package:appwrite_typed/src/presence.dart';
import 'package:appwrite_typed/src/presence_exceptions.dart';
import 'package:appwrite_typed/src/query.dart';
import 'package:appwrite_typed/src/row_events.dart';
import 'package:clock/clock.dart';
import 'package:fpdart/fpdart.dart';

/// The time of the server, as well as the client can tell it.
///
/// A presence expires by the clock of the server, and a phone whose clock is
/// wrong would otherwise show everybody offline, or nobody ever leaving. The
/// difference is learned from what the server has just written: the time of
/// a write it answers, or of an event it sends; and from what it has not
/// yet let expire.
///
/// Only the last few of each are kept: the clock of the device may be set
/// anew.
///
/// Part of the machinery of presence; not exported from the package.
final class ServerClock {
  static const _kept = 8;

  /// The device's time minus the server's is at most each of these: the
  /// server wrote something at most that long ago.
  final _atMost = <Duration>[];

  /// The device's time minus the server's is above each of these: the
  /// server had not reached a moment yet.
  final _above = <Duration>[];

  static void _keep(List<Duration> samples, Duration sample) {
    samples.add(sample);
    if (samples.length > _kept) samples.removeAt(0);
  }

  /// Learns from [written], a time the server has written: the server is
  /// past it. The one written last tells the most.
  void heard(DateTime written) =>
      _keep(_atMost, clock.now().difference(written));

  /// Learns that the server has not reached [moment] yet: a presence that
  /// expires then is still given.
  void notYet(DateTime moment) => _keep(_above, clock.now().difference(moment));

  /// The device's time minus the server's: the smallest of the writes, the
  /// one with the least delay of the network in it, unless the server has
  /// not reached the time that gives.
  Duration get _offset {
    var offset = _atMost.isEmpty
        ? Duration.zero
        : _atMost.reduce((a, b) => a < b ? a : b);
    for (final above in _above) {
      if (above > offset) offset = above;
    }
    return offset;
  }

  /// What time it is on the server.
  DateTime now() => clock.now().subtract(_offset);

  /// How long until [moment] of the server comes.
  Duration until(DateTime moment) => moment.difference(now());
}

final _raw = Expando<Map<String, dynamic>>();

/// Reads a presence as the server sends it: in an answer, a list or an
/// event. What does not read throws.
///
/// Part of the machinery of presence; not exported from the package.
UserPresence decodePresence(Map<String, dynamic> map) {
  final presence = UserPresence(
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
  _raw[presence] = map;
  return presence;
}

/// Whether [presence] matches every filter of [where]. A presence that was
/// not read from the server matches only an empty [where].
bool _matches(UserPresence presence, List<EventFilter<UserPresence>> where) {
  if (where.isEmpty) return true;
  final raw = _raw[presence];
  return raw != null && where.every((filter) => filter.matches(raw));
}

sealed class _Signal {
  const _Signal();
}

/// A presence was written: shown, or changed.
final class _Put extends _Signal {
  const _Put(this.presence);
  final UserPresence presence;
}

/// A presence was removed.
final class _Drop extends _Signal {
  const _Drop(this.id, this.userId);
  final String id;
  final String userId;
}

/// The connection is back: what happened meanwhile was not sent.
final class _Missed extends _Signal {
  const _Missed();
}

/// How many presences one read of a roster asks for.
const _pageSize = 100;

/// How long the first read waits for the server to confirm the
/// subscription.
const _confirmWait = Duration(seconds: 5);

/// How long after a failed first read a roster tries again, at most.
const _retryFirstRead = Duration(seconds: 30);

/// A presence counts as gone this long after it expired by the clock of the
/// server: the clocks of two machines are never quite the same.
const _grace = Duration(seconds: 1);

/// Reads one page of presences matching [where], after the presence [after].
typedef PresencePageReader =
    TaskEither<GetPresencesException, PartialList<UserPresence>> Function(
      List<EventFilter<UserPresence>> where,
      int limit,
      Option<PresenceId> after,
    );

/// Who is online, kept up to date: the presences matching [where], read
/// once and then changed by the events of Realtime.
///
/// See `PresenceClient.watch`. Part of the machinery of presence; not
/// exported from the package.
Stream<Either<WatchException, PresenceRoster>> watchRoster({
  required Realtime realtime,
  required PresencePageReader read,
  required ServerClock serverClock,
  required List<EventFilter<UserPresence>> where,
  required Option<Duration> refreshEvery,
  required int maxEntries,
}) => Stream.multi((controller) {
  final state = <String, UserPresence>{};
  var isTruncated = false;
  var hasRead = false;
  var shown = const Option<PresenceRoster>.none();
  List<_Signal>? buffer;
  var readAgain = false;
  var isClosed = false;
  final toldMalformed = <String>{};
  Timer? expiry;
  Timer? retry;

  bool keeps(UserPresence presence) =>
      _matches(presence, where) &&
      serverClock.until(presence.expiresAt) > -_grace;

  void emit() {
    if (!hasRead || isClosed) return;
    final roster = PresenceRoster(
      entries: state.values.toList(),
      isTruncated: isTruncated,
    );
    if (shown case Some(:final value) when value.showsSameAs(roster)) {
      return;
    }
    shown = Some(roster);
    controller.add(Right(roster));
  }

  void scheduleExpiry() {
    expiry?.cancel();
    if (state.isEmpty || isClosed) return;
    final first = state.values
        .map((presence) => presence.expiresAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final wait = serverClock.until(first) + _grace;
    expiry = Timer(wait.isNegative ? Duration.zero : wait, () {
      state.removeWhere((_, presence) => !keeps(presence));
      emit();
      scheduleExpiry();
    });
  }

  void apply(_Signal signal) {
    switch (signal) {
      case _Put(:final presence):
        final known = state[presence.userId];
        if (known != null && known.updatedAt.isAfter(presence.updatedAt)) {
          return;
        }
        if (known == null && state.length >= maxEntries) {
          if (keeps(presence)) isTruncated = true;
          return;
        }
        if (keeps(presence)) {
          state[presence.userId] = presence;
        } else {
          state.remove(presence.userId);
        }
      case _Drop(:final id, :final userId):
        if (state[userId]?.id.value == id) state.remove(userId);
      case _Missed():
        break;
    }
  }

  TaskEither<GetPresencesException, (List<UserPresence>, bool)> readAll() =>
      TaskEither(() async {
        final found = <UserPresence>[];
        var after = const Option<PresenceId>.none();
        while (true) {
          final limit = maxEntries - found.length < _pageSize
              ? maxEntries - found.length
              : _pageSize;
          final page = await read(where, limit, after).run();
          switch (page) {
            case Left(:final value):
              return Left(value);
            case Right(:final value):
              for (final failure in value.failures) {
                if (toldMalformed.add(failure.itemId)) {
                  controller.add(Left(WatchMalformed(failure)));
                }
              }
              found.addAll(value.items);
              final next = value.nextCursor;
              final more = value.total.match(
                next.isSome,
                (total) => total > found.length,
              );
              if (next.isNone() || !more) return Right((found, false));
              if (found.length >= maxEntries) return Right((found, true));
              after = next;
          }
        }
      });

  late void Function() readNow;

  Future<void> reread() async {
    if (buffer != null) {
      readAgain = true;
      return;
    }
    buffer = [];
    final result = await readAll().run();
    if (isClosed) return;
    final pending = buffer!;
    buffer = null;
    switch (result) {
      case Left(:final value):
        controller.add(Left(WatchReadFailed(value)));
        // The refreshes read again once there is a roster; until then, so
        // does this.
        if (!hasRead) {
          retry?.cancel();
          retry = Timer(
            refreshEvery
                .filter((every) => every < _retryFirstRead)
                .getOrElse(() => _retryFirstRead),
            readNow,
          );
        }
      case Right(value: (final found, final truncated)):
        // The server gives no presence that expired by its clock, and
        // none written after its now: the clock of the device learns from
        // both, rather than drop what the server gives. One of each, so
        // that what was heard just now is not crowded out.
        if (found.isNotEmpty) {
          serverClock
            ..notYet(
              found
                  .map((presence) => presence.expiresAt)
                  .reduce((a, b) => a.isBefore(b) ? a : b),
            )
            ..heard(
              found
                  .map((presence) => presence.updatedAt)
                  .reduce((a, b) => a.isAfter(b) ? a : b),
            );
        }
        state
          ..clear()
          ..addAll({
            for (final presence in found)
              if (_matches(presence, where)) presence.userId: presence,
          });
        isTruncated = truncated;
        hasRead = true;
    }
    pending.forEach(apply);
    emit();
    scheduleExpiry();
    if (readAgain) {
      readAgain = false;
      readNow();
    }
  }

  readNow = () => unawaited(reread());

  Timer? firstRead;
  void subscribed() {
    if (firstRead == null || isClosed) return;
    firstRead?.cancel();
    firstRead = null;
    readNow();
  }

  // The first read waits for the subscription: what is written in between
  // would be missed otherwise. A confirmation that does not come does not
  // hold it for long.
  firstRead = Timer(_confirmWait, subscribed);
  final events =
      watchEvents<_Signal>(
        realtime: realtime,
        channels: [Channel.presences()],
        missed: _Missed.new,
        onSubscribed: () => scheduleMicrotask(subscribed),
        toEvent: (kind, payload) {
          switch (kind) {
            case EventKind.delete:
              return _Drop(
                payload[r'$id'] as String,
                payload['userId'] as String,
              );
            case EventKind.create || EventKind.update || EventKind.upsert:
              final presence = decodePresence(payload);
              // What an event carries was just written.
              serverClock.heard(presence.updatedAt);
              return _Put(presence);
          }
        },
      ).listen((event) {
        switch (event) {
          case Left(:final value):
            controller.add(Left(value));
          case Right(value: _Missed()):
            readNow();
          case Right(:final value):
            if (buffer case final buffer?) {
              buffer.add(value);
            } else {
              apply(value);
              emit();
              scheduleExpiry();
            }
        }
      }, onDone: () => unawaited(controller.close()));

  final refresh = refreshEvery.map(
    (every) => Timer.periodic(every, (_) {
      if (hasRead) readNow();
    }),
  );
  controller.onCancel = () async {
    isClosed = true;
    firstRead?.cancel();
    expiry?.cancel();
    retry?.cancel();
    refresh.map((timer) => timer.cancel());
    await events.cancel();
  };
});

/// Whether two rosters show the same: the same presences, with the same
/// status, metadata and source. When only the expiry moved, nothing on the
/// screen changes.
extension on PresenceRoster {
  bool showsSameAs(PresenceRoster other) {
    if (isTruncated != other.isTruncated) return false;
    if (entries.length != other.entries.length) return false;
    for (var at = 0; at < entries.length; at++) {
      final (a, b) = (entries[at], other.entries[at]);
      if (a.id != b.id ||
          a.userId != b.userId ||
          a.status != b.status ||
          a.source != b.source ||
          jsonEncode(a.metadata) != jsonEncode(b.metadata)) {
        return false;
      }
    }
    return true;
  }
}
