import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/failures.dart';
import 'package:appwrite_typed/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// What happened to a row of a table, as reported by Appwrite Realtime.
///
/// [I] is the type of the row id, [D] is the model of the row.
sealed class RowEvent<I, D> {
  const RowEvent();
}

/// A row was created.
final class RowCreated<I, D> extends RowEvent<I, D> {
  /// Creates a [RowCreated].
  const RowCreated(this.row);

  /// The new row.
  final D row;

  @override
  String toString() => 'RowCreated($row)';
}

/// A row was changed.
final class RowUpdated<I, D> extends RowEvent<I, D> {
  /// Creates a [RowUpdated].
  const RowUpdated(this.row);

  /// The row after the change.
  final D row;

  @override
  String toString() => 'RowUpdated($row)';
}

/// A row was written by an upsert: created if it did not exist, replaced if
/// it did. The server does not say which of the two happened.
final class RowUpserted<I, D> extends RowEvent<I, D> {
  /// Creates a [RowUpserted].
  const RowUpserted(this.row);

  /// The row after the write.
  final D row;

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

/// The ways watching rows can go wrong.
///
/// These arrive as values of the stream: the stream itself never emits an
/// error.
sealed class WatchException implements Exception {
  const WatchException();

  /// Classifies an error of the realtime connection.
  static WatchException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        AppwriteException(:final message) => WatchRejected(
          Option.fromNullable(message),
        ),
        _ => WatchUnexpected(error, stackTrace),
      };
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

/// Anything else, including a lost connection.
///
/// Not an `UnexpectedFailure`: that one is what goes to a crash reporter,
/// and a connection that dropped is not a crash.
final class WatchUnexpected extends WatchException {
  /// Creates a [WatchUnexpected].
  const WatchUnexpected(this.error, this.stackTrace);

  /// The original error.
  /// The original error object.
  final Object error;

  /// The stack trace of the original error.
  /// The stack trace of the error.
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
/// Part of the machinery of the streams; not exported from the package.
Stream<Either<WatchException, E>> watchEvents<E>({
  required Realtime realtime,
  required List<Object> channels,
  required E Function(EventKind kind, Map<String, dynamic> payload) toEvent,
  List<String> queries = const [],
  bool Function(EventKind kind, Map<String, dynamic> payload) isSkipped =
      _nothing,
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
          (message) => _decode(message, toEvent),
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
  Either<WatchException, E> Function(RealtimeMessage message) decode, {
  required bool Function(RealtimeMessage message) isSkipped,
}) {
  final messages = subscription.stream.listen(
    (message) {
      if (!isSkipped(message)) controller.add(decode(message));
    },
    onError: (Object error, StackTrace stackTrace) =>
        controller.add(Left(WatchException.fromError(error, stackTrace))),
    onDone: controller.close,
  );
  controller.onCancel = () => messages.cancel().then(
    (_) => subscription.close(),
  );
}

Option<EventKind> _kindOf(List<String> events) => Option.fromNullable(
  EventKind.values
      .where((kind) => events.any((event) => event.endsWith('.${kind.name}')))
      .firstOrNull,
);

Either<WatchException, E> _decode<E>(
  RealtimeMessage message,
  E Function(EventKind kind, Map<String, dynamic> payload) toEvent,
) => _kindOf(message.events)
    .toEither<WatchException>(() => WatchUnknownEvent(message.events))
    .flatMap(
      (kind) => Either<WatchException, E>.tryCatch(
        () => toEvent(kind, message.payload),
        (error, stackTrace) => WatchMalformed(
          MappingFailure(
            itemId: switch (message.payload[r'$id']) {
              final String id => id,
              _ => '',
            },
            error: error,
            stackTrace: stackTrace,
          ),
        ),
      ),
    );
