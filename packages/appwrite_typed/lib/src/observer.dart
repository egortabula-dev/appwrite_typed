import 'dart:async';

import 'package:appwrite_typed/src/mapping_failure.dart';
import 'package:appwrite_typed/src/partial_list.dart';
import 'package:fpdart/fpdart.dart';

/// What a call works on.
enum CallTargetKind {
  /// A table of the database.
  table,

  /// A bucket of the storage.
  bucket,

  /// The account of the user.
  account,

  /// A transaction. The target is its id, or `new` while it is being
  /// opened.
  transaction,
}

/// One call of a method of a generated client, as a [ClientObserver] sees
/// it.
///
/// It names the call and what it works on, and nothing else: no argument
/// but the id of the row or the file is here, because arguments hold
/// passwords, codes, tokens and personal data, and what an observer gets
/// ends up in logs and analytics.
final class ClientCall {
  /// Creates a [ClientCall].
  const ClientCall({
    required this.client,
    required this.method,
    required this.targetKind,
    required this.target,
    this.itemId = const Option.none(),
  });

  /// The name of the client class, such as `PostsClient`.
  final String client;

  /// The name of the method, such as `getPost`.
  final String method;

  /// What kind of thing the call works on.
  final CallTargetKind targetKind;

  /// The id of the table or the bucket; `account` for the account.
  final String target;

  /// The id of the row, the file or whatever else the call was given an id
  /// of, when it was given one.
  final Option<String> itemId;

  /// `PostsClient.getPost`.
  String get name => '$client.$method';

  @override
  String toString() => switch (itemId) {
    Some(:final value) => '$name(${targetKind.name} $target, $value)',
    None() => '$name(${targetKind.name} $target)',
  };
}

/// Hears about every call of the generated clients it is given to: when it
/// starts, and how it ends. One place to write logs, count calls for
/// analytics and report failures.
///
/// Override what is needed; the rest does nothing. Whatever a method here
/// throws is swallowed: an observer cannot break a call.
///
/// A failure is the value the method returned in its `Left`: the sealed
/// exception of the operation. Its `…Unexpected` variant holds the original
/// error and the stack trace, which is what a crash reporter wants.
abstract class ClientObserver {
  /// Creates a [ClientObserver].
  const ClientObserver();

  /// [call] has started: the task was run.
  void onCall(ClientCall call) {}

  /// [call] ended with a result, after [took].
  void onSuccess(ClientCall call, Duration took) {}

  /// [call] ended with [failure], after [took].
  void onFailure(ClientCall call, Object failure, Duration took) {}

  /// [call] read a page of which some rows could not be decoded: [failures]
  /// names them. The call itself succeeded, so [onSuccess] was told first;
  /// the page holds the rest of the rows.
  ///
  /// Such rows contradict the schema the package was generated from, which
  /// nobody notices unless it is reported here.
  void onPartial(ClientCall call, List<MappingFailure> failures) {}

  /// Somebody started listening to the stream [call] returned.
  void onListen(ClientCall call) {}

  /// The stream [call] returned gave [failure] and goes on: an event that
  /// could not be decoded, a problem of the connection. It is the value the
  /// stream emitted in a `Left`, or the error it emitted.
  void onStreamFailure(ClientCall call, Object failure) {}

  /// The stream [call] returned was cancelled or closed, after [lasted].
  void onClose(ClientCall call, Duration lasted) {}
}

/// A [ClientObserver] that turns everything it hears into lines of text and
/// hands them to [write]: a logger of any kind, or `print` while trying
/// things out.
final class LineObserver extends ClientObserver {
  /// Creates a [LineObserver] that gives its lines to [write].
  const LineObserver(this.write);

  /// Takes one line per event.
  final void Function(String line) write;

  @override
  void onCall(ClientCall call) => write('→ $call');

  @override
  void onSuccess(ClientCall call, Duration took) =>
      write('✓ $call ${took.inMilliseconds} ms');

  @override
  void onFailure(ClientCall call, Object failure, Duration took) =>
      write('✗ $call ${took.inMilliseconds} ms: $failure');

  @override
  void onPartial(ClientCall call, List<MappingFailure> failures) => write(
    '! $call ${failures.length} not decoded: '
    '${failures.map((failure) => failure.itemId).join(', ')}',
  );

  @override
  void onListen(ClientCall call) => write('◉ $call listening');

  @override
  void onStreamFailure(ClientCall call, Object failure) =>
      write('✗ $call event: $failure');

  @override
  void onClose(ClientCall call, Duration lasted) =>
      write('○ $call closed after ${lasted.inMilliseconds} ms');
}

/// Runs [tell] and swallows whatever it throws: an observer never breaks
/// the call it watches.
void _safely(void Function() tell) =>
    Either.tryCatch(tell, (_, _) => unit).getOrElse((_) => unit);

/// Lets a [ClientObserver] watch a task.
extension ObservedTask<L, R> on TaskEither<L, R> {
  /// The same task, telling [observer] when it is run and how it ends.
  /// Without an observer it is the task itself.
  TaskEither<L, R> observed(Option<ClientObserver> observer, ClientCall call) =>
      observer.match(
        () => this,
        (observer) => TaskEither(() async {
          final watch = Stopwatch()..start();
          _safely(() => observer.onCall(call));
          final result = await run();
          result.match(
            (failure) => _safely(
              () => observer.onFailure(call, failure as Object, watch.elapsed),
            ),
            (value) {
              _safely(() => observer.onSuccess(call, watch.elapsed));
              if (value case PartialList<Object?>(
                :final failures,
              ) when failures.isNotEmpty) {
                _safely(() => observer.onPartial(call, failures));
              }
            },
          );
          return result;
        }),
      );
}

/// Lets a [ClientObserver] watch a stream.
extension ObservedStream<T> on Stream<T> {
  /// The same stream, telling [observer] when somebody starts listening,
  /// when the stream gives a failure, and when the listening ends. The
  /// events that are not failures are not reported. Without an observer it
  /// is the stream itself.
  Stream<T> observed(Option<ClientObserver> observer, ClientCall call) =>
      observer.match(
        () => this,
        (observer) => Stream.multi((controller) {
          final watch = Stopwatch()..start();
          var isClosed = false;
          void close() {
            if (isClosed) return;
            isClosed = true;
            _safely(() => observer.onClose(call, watch.elapsed));
          }

          _safely(() => observer.onListen(call));
          final listening = listen(
            (event) {
              if (event case Left<Object?, Object?>(:final Object value)) {
                _safely(() => observer.onStreamFailure(call, value));
              }
              controller.addSync(event);
            },
            onError: (Object error, StackTrace stackTrace) {
              _safely(() => observer.onStreamFailure(call, error));
              controller.addErrorSync(error, stackTrace);
            },
            onDone: () {
              close();
              controller.closeSync();
            },
          );
          controller.onCancel = () {
            close();
            return listening.cancel();
          };
        }),
      );
}
