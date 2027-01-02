import 'dart:async';

import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:appwrite_typed_core/src/partial_list.dart';
import 'package:appwrite_typed_core/src/unknown_values.dart';
import 'package:fpdart/fpdart.dart';

/// What a call works on.
enum CallTargetKind {
  /// A table of the database.
  table,

  /// A bucket of the storage.
  bucket,

  /// The account of the user.
  account,

  /// The topics of messaging: what the targets of the account subscribe to.
  messaging,

  /// A function of the project. The target is its id.
  function,

  /// A transaction. The target is its id, or `new` while it is being
  /// opened.
  transaction,

  /// The teams of the account. The item is the id of the team.
  team,

  /// The images the server makes. The target is their kind, such as `flag`;
  /// the item is the code of a flag, a browser or a card.
  avatars,

  /// What the server knows of countries and languages. The target is the
  /// list, such as `countries`, or `location`.
  locale,

  /// Who is online. The target is `presences`; the item of `getOf` is the
  /// user. The connection of `goOnline` is reported as a stream named
  /// `online`.
  presence,

  /// The users of the project, managed with a key on the server. The target
  /// is `users`; the item is the id of the user.
  users,

  /// A collection of VectorsDB. The target is its id; the item is the id of
  /// the document.
  vectors,

  /// The embeddings the server makes of text. The target is the model.
  embeddings,

  /// The videos of the project. The target is `videos`; the item is the id
  /// of the video.
  videos,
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

  /// The id of the table, the bucket or the messaging topic; `account` for
  /// the account.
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
/// exception of the operation. The variants that mean the same in every
/// operation implement an interface of this package, so an observer tells
/// them apart without naming the operation: `UnexpectedFailure` holds the
/// original error and the stack trace, which is what a crash reporter wants;
/// `NoConnectionFailure`, `TimedOutFailure` and `ServerErrorFailure` are
/// what it does not.
abstract class ClientObserver {
  /// Creates a [ClientObserver].
  const ClientObserver();

  /// [call] has started: the task was run.
  void onCall(ClientCall call) {}

  /// [call] ended with a result, after [took].
  void onSuccess(ClientCall call, Duration took) {}

  /// [call] ended with [failure], after [took].
  void onFailure(ClientCall call, Object failure, Duration took) {}

  /// [call] is being tried again, for the time number [attempt]: 2 is the
  /// first repeat. [failure] is what the try before it ended with.
  ///
  /// Told only by a client that was given a `RetryPolicy`, and only of
  /// what is safe to repeat: reads, and the steps of a transaction that
  /// apply nothing. However many tries there are, [onCall] is told once,
  /// and so is how the call ended.
  ///
  /// A `TransactionsClient.commit` that starts over in a new transaction
  /// is told as a repeat of `open`; the steps of each try are calls of
  /// their own.
  void onRetry(ClientCall call, int attempt, Object failure) {}

  /// [call] read a page of which some rows could not be decoded: [failures]
  /// names them. The call itself succeeded, so [onSuccess] was told first;
  /// the page holds the rest of the rows.
  ///
  /// Such rows contradict the schema the package was generated from, which
  /// nobody notices unless it is reported here.
  void onPartial(ClientCall call, List<MappingFailure> failures) {}

  /// What [call] read holds [unknown]: a value of an enum this build does
  /// not know. The server has it, and the application is behind.
  ///
  /// Told after [onSuccess] and [onPartial], once for each source and value
  /// in a call, however many rows hold it; for a stream, once in a
  /// subscription. Not more than a hundred different ones from JSON and
  /// preferences in a call; the values of columns all come. Calls
  /// are not compared with one another: that is up to the observer.
  ///
  /// The value of a column was checked by the server. Any other was written
  /// by a client and may hold anything: see [UnknownEnumValue.isSchemaValue]
  /// before sending it anywhere.
  void onUnknownValue(ClientCall call, UnknownEnumValue unknown) {}

  /// Somebody started listening to the stream [call] returned.
  void onListen(ClientCall call) {}

  /// The stream [call] returned gave [failure]: the value it emitted in a
  /// `Left`, or the error it emitted. For a stream of row events that is a
  /// `WatchException`: an event that could not be decoded, an event of a
  /// kind this build does not know, a refused subscription.
  ///
  /// Whether the stream goes on after it is told by [onClose]: a refused
  /// subscription closes the stream, an event that could not be read does
  /// not.
  void onStreamFailure(ClientCall call, Object failure) {}

  /// The stream [call] returned was cancelled or closed, after [lasted].
  void onClose(ClientCall call, Duration lasted) {}
}

/// A [ClientObserver] that turns everything it hears into lines of text and
/// hands them to [write]: a logger of any kind, or `print` while trying
/// things out.
///
/// The lines of failures go to [writeFailure] when it is given: the error
/// log of a function, say, where the rest goes to its log. A failure that
/// [isExpected] says is no trouble stays with the rest:
///
/// ```dart
/// LineObserver(
///   context.log,
///   writeFailure: context.error,
///   isExpected: (call, failure) => failure is NotFoundFailure,
/// )
/// ```
final class LineObserver extends ClientObserver {
  /// Creates a [LineObserver] that gives its lines to [write], and those of
  /// failures to [writeFailure] when it is given, unless [isExpected] says
  /// the failure is an expected one.
  const LineObserver(this.write, {this.writeFailure, this.isExpected});

  /// Takes one line per event.
  final void Function(String line) write;

  /// Takes the line of a call or a stream that failed, instead of [write].
  final void Function(String line)? writeFailure;

  /// Whether the failure of a call or a stream is a normal outcome, such as
  /// deleting what is already gone: its line, the same one, goes to [write].
  /// Without it no failure is expected, and neither is one it throws on.
  ///
  /// It is given the failure [onFailure] and [onStreamFailure] are, and is
  /// not asked without [writeFailure]: every line goes to [write] then.
  final bool Function(ClientCall call, Object failure)? isExpected;

  void _fail(ClientCall call, Object failure, String line) {
    final writeFailure = this.writeFailure;
    if (writeFailure == null || _isExpected(call, failure)) return write(line);
    writeFailure(line);
  }

  /// The line of a failure is not lost because [isExpected] threw.
  bool _isExpected(ClientCall call, Object failure) => Either.tryCatch(
    () => isExpected?.call(call, failure) ?? false,
    (_, _) => unit,
  ).getOrElse((_) => false);

  @override
  void onCall(ClientCall call) => write('→ $call');

  @override
  void onSuccess(ClientCall call, Duration took) =>
      write('✓ $call ${took.inMilliseconds} ms');

  @override
  void onFailure(ClientCall call, Object failure, Duration took) =>
      _fail(call, failure, '✗ $call ${took.inMilliseconds} ms: $failure');

  @override
  void onRetry(ClientCall call, int attempt, Object failure) =>
      write('↻ $call try $attempt: $failure');

  @override
  void onPartial(ClientCall call, List<MappingFailure> failures) => write(
    '! $call ${failures.length} not decoded: '
    '${failures.map((failure) => failure.itemId).join(', ')}',
  );

  @override
  void onUnknownValue(ClientCall call, UnknownEnumValue unknown) =>
      write('? $call unknown value: $unknown');

  @override
  void onListen(ClientCall call) => write('◉ $call listening');

  @override
  void onStreamFailure(ClientCall call, Object failure) =>
      _fail(call, failure, '✗ $call event: $failure');

  @override
  void onClose(ClientCall call, Duration lasted) =>
      write('○ $call closed after ${lasted.inMilliseconds} ms');
}

/// Runs [tell] and swallows whatever it throws: an observer never breaks
/// the call it watches.
void safely(void Function() tell) =>
    Either.tryCatch(tell, (_, _) => unit).getOrElse((_) => unit);

/// How many different values nobody checked one call or one subscription
/// tells: what a client wrote in JSON or a preference can be anything. The
/// values of columns are not counted, the schema bounds them.
const _uncheckedLimit = 100;

/// Gives [found] every unknown value of an enum in [result]: a model, a
/// list or a page of models, or `Some` of one. A row event reports the
/// values of its row itself.
///
/// The types of lists are checked whole, so a list of anything else, such
/// as the bytes of a file, is never walked.
void _unknownIn(Object? result, void Function(UnknownEnumValue) found) {
  switch (result) {
    case final ReportsUnknownValues holder:
      holder.unknownValues.forEach(found);
    case PartialList<ReportsUnknownValues>(:final items):
      for (final item in items) {
        item.unknownValues.forEach(found);
      }
    case final Iterable<ReportsUnknownValues> holders:
      for (final holder in holders) {
        holder.unknownValues.forEach(found);
      }
    case Some<Object?>(:final value):
      _unknownIn(value, found);
  }
}

/// Tells an observer the unknown values of one call or one subscription,
/// each once.
final class _UnknownValues {
  _UnknownValues(this._observer, this._call);

  final ClientObserver _observer;
  final ClientCall _call;
  Set<UnknownEnumValue>? _told;
  var _unchecked = 0;

  void tell(Object? result) => _unknownIn(result, (unknown) {
    final told = _told ??= {};
    if (!unknown.isSchemaValue && _unchecked >= _uncheckedLimit) return;
    if (!told.add(unknown)) return;
    if (!unknown.isSchemaValue) _unchecked++;
    safely(() => _observer.onUnknownValue(_call, unknown));
  });
}

TaskEither<L, R> _observedTask<L, R>(
  TaskEither<L, R> task,
  Option<ClientObserver> observer,
  ClientCall call, {
  required void Function(ClientObserver observer, R value) onValue,
}) => observer.match(
  () => task,
  (observer) => TaskEither(() async {
    final watch = Stopwatch()..start();
    safely(() => observer.onCall(call));
    final result = await task.run();
    result.match(
      (failure) => safely(
        () => observer.onFailure(call, failure as Object, watch.elapsed),
      ),
      (value) {
        safely(() => observer.onSuccess(call, watch.elapsed));
        safely(() => onValue(observer, value));
        safely(() => _UnknownValues(observer, call).tell(value));
      },
    );
    return result;
  }),
);

/// Lets a [ClientObserver] watch a task.
extension ObservedTask<L, R> on TaskEither<L, R> {
  /// The same task, telling [observer] when it is run and how it ends.
  /// Without an observer it is the task itself.
  TaskEither<L, R> observed(Option<ClientObserver> observer, ClientCall call) =>
      _observedTask(this, observer, call, onValue: (_, _) {});
}

/// Lets a [ClientObserver] watch a task that reads a page.
extension ObservedPage<L, T> on TaskEither<L, PartialList<T>> {
  /// The same task, telling [observer] when it is run and how it ends, and
  /// the rows of the page that could not be decoded, when there are any.
  /// Without an observer it is the task itself.
  TaskEither<L, PartialList<T>> observed(
    Option<ClientObserver> observer,
    ClientCall call,
  ) => _observedTask(
    this,
    observer,
    call,
    onValue: (observer, page) {
      if (page.failures.isNotEmpty) observer.onPartial(call, page.failures);
    },
  );
}

/// [stream], telling [observer] when somebody starts listening, every
/// error the stream emits, and when the listening ends. [onEvent] is given
/// every event before the listener, with a function that tells the observer
/// the unknown values of enums in what it is given, each once in a
/// subscription. Without an observer it is the stream itself.
///
/// For the packages of the typed clients; the observed streams of a
/// generated client are made with the `observed` extensions.
Stream<T> observeStream<T>(
  Stream<T> stream,
  Option<ClientObserver> observer,
  ClientCall call, {
  required void Function(
    ClientObserver observer,
    T event,
    void Function(Object? value) tellUnknown,
  )
  onEvent,
}) => observer.match(
  () => stream,
  (observer) => Stream.multi((controller) {
    final watch = Stopwatch()..start();
    final unknown = _UnknownValues(observer, call);
    var isClosed = false;
    void close() {
      if (isClosed) return;
      isClosed = true;
      safely(() => observer.onClose(call, watch.elapsed));
    }

    safely(() => observer.onListen(call));
    final listening = stream.listen(
      (event) {
        safely(() => onEvent(observer, event, unknown.tell));
        controller.addSync(event);
      },
      onError: (Object error, StackTrace stackTrace) {
        safely(() => observer.onStreamFailure(call, error));
        controller.addErrorSync(error, stackTrace);
      },
      onDone: () {
        close();
        controller.closeSync();
      },
    );
    controller
      // A listener that pauses is not handed events, so the observer is not
      // told of them ahead of it either.
      ..onPause = listening.pause
      ..onResume = listening.resume
      ..onCancel = () {
        close();
        return listening.cancel();
      };
  }),
);

/// Lets a [ClientObserver] watch a stream.
extension ObservedStream<T> on Stream<T> {
  /// The same stream, telling [observer] when somebody starts listening,
  /// when the stream emits an error, and when the listening ends. The events
  /// are not reported, only the values of enums in them this build does not
  /// know. Without an observer it is the stream itself.
  Stream<T> observed(Option<ClientObserver> observer, ClientCall call) =>
      observeStream(
        this,
        observer,
        call,
        onEvent: (_, event, tellUnknown) => tellUnknown(event),
      );
}

/// Lets a [ClientObserver] watch a stream whose failures arrive as values.
extension ObservedEvents<L extends Object, R> on Stream<Either<L, R>> {
  /// The same stream, telling [observer] when somebody starts listening,
  /// every failure the stream gives, and when the listening ends. The events
  /// that are not failures are not reported, only the values of enums in
  /// them this build does not know. Without an observer it is the stream
  /// itself.
  Stream<Either<L, R>> observed(
    Option<ClientObserver> observer,
    ClientCall call,
  ) => observeStream(
    this,
    observer,
    call,
    onEvent: (observer, event, tellUnknown) => event.match(
      (failure) => observer.onStreamFailure(call, failure),
      tellUnknown,
    ),
  );
}
