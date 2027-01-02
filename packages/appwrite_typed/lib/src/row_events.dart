import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed/src/realtime_link.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_core/internal.dart';
import 'package:fpdart/fpdart.dart';

/// What happened to a row of a table, as reported by Appwrite Realtime.
///
/// [I] is the type of the row id, [D] is the model of the row.
sealed class RowEvent<I, D> {
  const RowEvent();
}

/// The unknown values of enums in [row], for a `ClientObserver`.
Iterable<UnknownEnumValue> _unknownIn(Object? row) => switch (row) {
  final ReportsUnknownValues holder => holder.unknownValues,
  _ => const [],
};

/// A row was created.
final class RowCreated<I, D> extends RowEvent<I, D>
    implements ReportsUnknownValues {
  /// Creates a [RowCreated].
  const RowCreated(this.row);

  /// The new row.
  final D row;

  @override
  Iterable<UnknownEnumValue> get unknownValues => _unknownIn(row);

  @override
  String toString() => 'RowCreated($row)';
}

/// A row was changed.
final class RowUpdated<I, D> extends RowEvent<I, D>
    implements ReportsUnknownValues {
  /// Creates a [RowUpdated].
  const RowUpdated(this.row);

  /// The row after the change.
  final D row;

  @override
  Iterable<UnknownEnumValue> get unknownValues => _unknownIn(row);

  @override
  String toString() => 'RowUpdated($row)';
}

/// A row was written by an upsert: created if it did not exist, replaced if
/// it did. The server does not say which of the two happened.
final class RowUpserted<I, D> extends RowEvent<I, D>
    implements ReportsUnknownValues {
  /// Creates a [RowUpserted].
  const RowUpserted(this.row);

  /// The row after the write.
  final D row;

  @override
  Iterable<UnknownEnumValue> get unknownValues => _unknownIn(row);

  @override
  String toString() => 'RowUpserted($row)';
}

/// A row was deleted, or the client no longer shows it: after a change it does
/// not match the `where` its table has in the spec.
///
/// Carries only the id: the row is gone, and its last content is not needed
/// to drop it from a list.
final class RowDeleted<I, D> extends RowEvent<I, D> {
  /// Creates a [RowDeleted].
  const RowDeleted(this.id);

  /// The id of the deleted row.
  final I id;

  @override
  String toString() => 'RowDeleted($id)';
}

/// The connection was lost for a while and is back. What happened to the
/// rows meanwhile was not sent and will not be: read them again.
///
/// Comes after [WatchNoConnection], once the subscription is in place again,
/// so a read made now misses nothing.
final class RowEventsMissed<I, D> extends RowEvent<I, D> {
  /// Creates a [RowEventsMissed].
  const RowEventsMissed();

  @override
  String toString() => 'RowEventsMissed()';
}

/// The ways watching rows can go wrong.
///
/// These arrive as values of the stream: the stream itself never emits an
/// error.
sealed class WatchException implements ClientFailure {
  const WatchException();

  /// Classifies an error of the realtime connection.
  static WatchException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        AppwriteException() when isNoConnection(error) =>
          const WatchNoConnection(),
        AppwriteException(:final message) => WatchRejected(
          Option.fromNullable(message),
        ),
        _ when isLostConnection(error) => const WatchNoConnection(),
        _ => WatchUnexpected(error, stackTrace),
      };

  @override
  FailureKind get kind => switch (this) {
    WatchNoConnection() => FailureKind.noConnection,
    WatchReadFailed(:final cause) =>
      cause is ClientFailure ? cause.kind : FailureKind.unexpected,
    WatchMalformed() => FailureKind.malformed,
    WatchUnknownEvent() => FailureKind.malformed,
    WatchRejected() => FailureKind.rejected,
    WatchUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The realtime connection is lost, or could not be made. Events do not
/// arrive until it is back; the client keeps trying, and the stream goes on.
///
/// When it is back, a stream of rows gives [RowEventsMissed], one of files
/// `FileEventsMissed`: what happened meanwhile has to be read again.
final class WatchNoConnection extends WatchException
    implements NoConnectionFailure {
  /// Creates a [WatchNoConnection].
  const WatchNoConnection();

  @override
  String toString() => 'WatchNoConnection()';
}

/// Something was read from the server for the stream, and that failed: the
/// account, which a stream of the account reads again after an event or a
/// reconnect, or the rows of a live list. Streams of the events of rows and
/// files never give it.
///
/// The account is not read again by itself: the next event or reconnect
/// does it. A live list repeats a read that failed for want of network or
/// because the server was away. A read without network gives this too, with
/// the read's own failure; [WatchNoConnection] is only about the realtime
/// connection.
final class WatchReadFailed extends WatchException {
  /// Creates a [WatchReadFailed].
  const WatchReadFailed(this.cause);

  /// The failure of the read.
  final Exception cause;

  @override
  String toString() => 'WatchReadFailed($cause)';
}

/// An event arrived, but the row or the file it carries could not be decoded.
final class WatchMalformed extends WatchException implements MalformedFailure {
  /// Creates a [WatchMalformed].
  const WatchMalformed(this.failure);

  /// The row or the file that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'WatchMalformed($failure)';
}

/// An event arrived that is not a creation, a change, an upsert or a deletion
/// of a row.
final class WatchUnknownEvent extends WatchException {
  /// Creates a [WatchUnknownEvent].
  const WatchUnknownEvent(this.events);

  /// The names of the event as the server sent them.
  final List<String> events;

  @override
  String toString() => 'WatchUnknownEvent($events)';
}

/// The server refused the subscription or closed the connection with a
/// reason.
final class WatchRejected extends WatchException {
  /// Creates a [WatchRejected].
  const WatchRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'WatchRejected($message)';
}

/// Anything else.
final class WatchUnexpected extends WatchException
    implements UnexpectedFailure {
  /// Creates a [WatchUnexpected].
  const WatchUnexpected(this.error, this.stackTrace);

  /// The original error object.
  @override
  final Object error;

  /// The stack trace of the error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'WatchUnexpected($error)';
}

/// One value of a stream of row events: an event or the reason there is none.
typedef RowEventResult<I, D> = Either<WatchException, RowEvent<I, D>>;

/// Subscribes to [channels] and turns every message into a typed event.
///
/// The subscription opens when the stream gets a listener and closes when the
/// listener cancels. Every listener gets a subscription of its own.
///
/// [queries] narrow the events on the server. [toId] wraps the id of a row,
/// [fromMap] decodes a row into its model.
///
/// When the connection is lost the stream gives [WatchNoConnection], and when
/// it is back [RowEventsMissed]; it goes on in between.
///
/// [matches] says whether the client shows a row. One it does not show is
/// never decoded: its creation gives no event, and a change or an upsert of it
/// gives [RowDeleted], because the row may have been shown before.
Stream<RowEventResult<I, D>> watchRows<I, D>({
  required Realtime realtime,
  required List<Object> channels,
  required I Function(String id) toId,
  required D Function(Map<String, dynamic> map) fromMap,
  List<String> queries = const [],
  bool Function(Map<String, dynamic> row) matches = _everyRow,
}) => watchEvents(
  realtime: realtime,
  channels: channels,
  queries: queries,
  missed: RowEventsMissed.new,
  isSkipped: (kind, payload) => kind == EventKind.create && !matches(payload),
  toEvent: (kind, payload) => switch (kind) {
    EventKind.create => RowCreated(fromMap(payload)),
    EventKind.update when matches(payload) => RowUpdated(fromMap(payload)),
    EventKind.upsert when matches(payload) => RowUpserted(fromMap(payload)),
    EventKind.update ||
    EventKind.upsert ||
    EventKind.delete => RowDeleted(toId(payload[r'$id'] as String)),
  },
);

bool _everyRow(Map<String, dynamic> row) => true;

bool _nothing(EventKind kind, Map<String, dynamic> payload) => false;

Option<Never> _byKind(List<String> events, Map<String, dynamic> payload) =>
    const Option.none();

/// What a realtime message says happened to what it carries.
///
/// Part of the machinery of the streams; not exported from the package.
enum EventKind {
  /// It was created.
  create,

  /// It was changed.
  update,

  /// It was written by an upsert.
  upsert,

  /// It was deleted.
  delete,
}

/// Subscribes to [channels] and turns every message into an event with
/// [toEvent], which may throw: what it throws becomes a [WatchMalformed].
/// The messages [isSkipped] picks give nothing.
///
/// [byName] reads a message by the names of its events before [toEvent]
/// does, for a message that does not carry what the others do, as a change
/// of the preferences of a team carries only them. What it gives is the
/// event; none leaves the message to [toEvent]. What it throws becomes a
/// [WatchMalformed] too.
///
/// A lost connection gives [WatchNoConnection], and the connection back
/// gives the event [missed] makes.
///
/// [onSubscribed] is told once, when the server has confirmed the
/// subscription: from then on no event is missed. On a [Realtime] whose
/// connection cannot be watched, such as a mock, it is told at once.
///
/// Part of the machinery of the streams; not exported from the package.
Stream<Either<WatchException, E>> watchEvents<E>({
  required Realtime realtime,
  required List<Object> channels,
  required E Function(EventKind kind, Map<String, dynamic> payload) toEvent,
  required E Function() missed,
  List<String> queries = const [],
  bool Function(EventKind kind, Map<String, dynamic> payload) isSkipped =
      _nothing,
  Option<E> Function(List<String> events, Map<String, dynamic> payload) byName =
      _byKind,
  void Function()? onSubscribed,
}) => Stream.multi(
  (controller) =>
      Either<WatchException, RealtimeSubscription>.tryCatch(
        () => realtime.subscribe(channels, queries: queries),
        WatchException.fromError,
      ).match(
        (exception) => unawaited(
          (controller..add(Left(exception))).close(),
        ),
        (subscription) => _forward(
          subscription,
          controller,
          RealtimeLink.of(realtime),
          (message) => _decode(message, toEvent, byName),
          missed: missed,
          onSubscribed: onSubscribed,
          isSkipped: (message) => _kindOf(message.events).match(
            () => false,
            (kind) => isSkipped(kind, message.payload),
          ),
        ),
      ),
);

void _forward<E>(
  RealtimeSubscription subscription,
  MultiStreamController<Either<WatchException, E>> controller,
  Option<RealtimeLink> link,
  Either<WatchException, E> Function(RealtimeMessage message) decode, {
  required E Function() missed,
  required bool Function(RealtimeMessage message) isSkipped,
  void Function()? onSubscribed,
}) {
  var isSubscribed = false;
  void subscribed() {
    if (isSubscribed) return;
    isSubscribed = true;
    onSubscribed?.call();
  }

  final watch = link.map(
    (link) => link.join(
      onLost: () => controller.add(const Left(WatchNoConnection())),
      onBack: () => controller.add(Right(missed())),
      revive: () => unawaited(subscription.update()),
      onConfirmed: subscribed,
    ),
  );
  if (link.isNone()) subscribed();
  void leave() => watch.map((watch) => watch.leave());
  var isEnded = false;
  final messages = subscription.stream.listen(
    (message) {
      if (!isSkipped(message)) controller.add(decode(message));
    },
    onError: (Object error, StackTrace stackTrace) {
      // The link has told the listener about the socket that ended with it.
      if (link case Some(value: final link) when link.isSocketError(error)) {
        return;
      }
      controller.add(Left(WatchException.fromError(error, stackTrace)));
    },
    onDone: () {
      isEnded = true;
      leave();
      unawaited(controller.close());
    },
  );
  controller.onCancel = () async {
    leave();
    // The SDK ended the subscription itself, as `disconnect` does, and
    // is going through its subscriptions: leave them alone.
    if (isEnded) return;
    // Closing the subscription does not wait for the messages to stop.
    unawaited(messages.cancel());
    await subscription.close();
  };
}

Option<EventKind> _kindOf(List<String> events) => Option.fromNullable(
  EventKind.values
      .where((kind) => events.any((event) => event.endsWith('.${kind.name}')))
      .firstOrNull,
);

Either<WatchException, E> _decode<E>(
  RealtimeMessage message,
  E Function(EventKind kind, Map<String, dynamic> payload) toEvent,
  Option<E> Function(List<String> events, Map<String, dynamic> payload) byName,
) {
  WatchException malformed(Object error, StackTrace stackTrace) =>
      WatchMalformed(
        MappingFailure(
          itemId: switch (message.payload[r'$id']) {
            final String id => id,
            _ => '',
          },
          error: error,
          stackTrace: stackTrace,
        ),
      );
  return Either<WatchException, Option<E>>.tryCatch(
    () => byName(message.events, message.payload),
    malformed,
  ).flatMap(
    (named) => named.match(
      () => _kindOf(message.events)
          .toEither<WatchException>(() => WatchUnknownEvent(message.events))
          .flatMap(
            (kind) => Either<WatchException, E>.tryCatch(
              () => toEvent(kind, message.payload),
              malformed,
            ),
          ),
      Either.right,
    ),
  );
}

/// Lets a [ClientObserver] watch a stream that gives only what went wrong.
///
/// It is more specific than `ObservedStream` of the core, which would take
/// the problems for events and tell the observer nothing of them. A library
/// that calls `observed` on a `Stream<WatchException>` imports this one, or
/// the barrel of the package.
extension ObservedProblems on Stream<WatchException> {
  /// The same stream, telling [observer] when somebody starts listening,
  /// everything the stream gives, and when the listening ends. Without an
  /// observer it is the stream itself.
  Stream<WatchException> observed(
    Option<ClientObserver> observer,
    ClientCall call,
  ) => observeStream(
    this,
    observer,
    call,
    onEvent: (observer, problem, _) => observer.onStreamFailure(call, problem),
  );
}
