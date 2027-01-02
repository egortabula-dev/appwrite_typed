import 'dart:async';
import 'dart:math';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' show RowList;
import 'package:appwrite_typed/src/live_rows_window.dart';
import 'package:appwrite_typed/src/row_events.dart';
import 'package:appwrite_typed/src/row_extension.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_core/internal.dart';
import 'package:clock/clock.dart';
import 'package:fpdart/fpdart.dart';
import 'package:meta/meta.dart';

/// The most rows a live list shows: every read of it is one request.
const liveRowsMaxLimit = 1000;

/// What a live list shows at one moment: everything a screen needs to draw
/// it.
@immutable
final class LiveRowsState<D> implements ReportsUnknownValues {
  /// Creates a [LiveRowsState] of a list that has been read.
  const LiveRowsState({
    required this.rows,
    this.hasMore = false,
    this.problem = const Option.none(),
    this.failures = const [],
  }) : isLoaded = true;

  /// Creates a [LiveRowsState] of a list that has not been read yet.
  const LiveRowsState.loading({this.problem = const Option.none()})
    : rows = const [],
      isLoaded = false,
      hasMore = false,
      failures = const [];

  /// The rows, in the order of the list.
  final List<D> rows;

  /// Whether the rows have been read. Until then [rows] is empty because
  /// nothing is known, not because there are none.
  final bool isLoaded;

  /// Whether more rows follow: [LiveRows.showMore] shows them.
  final bool hasMore;

  /// What keeps the list from being up to date, or `None` when it is.
  ///
  /// * [WatchNoConnection] — the connection is lost, and [rows] are those
  ///   known before. It goes when the connection is back and the rows have
  ///   been read again.
  /// * [WatchReadFailed] — the last read failed, with its failure as the
  ///   cause. It goes with a read that succeeds.
  /// * [WatchRejected] — the server refused the subscription or closed it,
  ///   or the application closed the connection of its `Realtime`. No events
  ///   come; [LiveRows.refresh] still reads.
  /// * [WatchUnexpected] — anything else.
  final Option<WatchException> problem;

  /// The rows that belong here but could not be decoded, and why.
  final List<MappingFailure> failures;

  /// Whether the connection is lost, so that [rows] may be out of date.
  bool get isOffline => problem.toNullable() is WatchNoConnection;

  @override
  Iterable<UnknownEnumValue> get unknownValues => [
    for (final row in rows)
      if (row case final ReportsUnknownValues holder) ...holder.unknownValues,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LiveRowsState<D> &&
          isLoaded == other.isLoaded &&
          hasMore == other.hasMore &&
          problem == other.problem &&
          _isEqual(rows, other.rows) &&
          _isEqual(failures, other.failures);

  @override
  int get hashCode => Object.hash(
    isLoaded,
    hasMore,
    problem,
    Object.hashAll(rows),
    Object.hashAll(failures),
  );

  @override
  String toString() => isLoaded
      ? 'LiveRowsState(${rows.length} rows, hasMore: $hasMore, '
            'problem: $problem, failures: ${failures.length})'
      : 'LiveRowsState.loading(problem: $problem)';
}

bool _isEqual(List<Object?> a, List<Object?> b) =>
    a.length == b.length && a.indexed.every((e) => e.$2 == b[e.$1]);

/// The first rows of a table in some order, which follow the table by
/// themselves: a row that is created, changed or deleted, by anyone, appears,
/// moves or goes.
///
/// ```dart
/// final live = posts.livePosts(orderBy: [PostFields.createdAt.desc]);
/// live.states.listen((state) => show(state.rows, more: state.hasMore));
/// ```
///
/// There is nothing to close: the list subscribes to the table and reads it
/// while [states] has a listener.
abstract interface class LiveRows<D> {
  /// A list that gives [states], for the tests of an application. It answers
  /// [refresh] and [showMore] with [onRefresh] and [onShowMore], or at once
  /// with success.
  factory LiveRows.fromStates(
    Stream<LiveRowsState<D>> states, {
    Future<Either<WatchReadFailed, Unit>> Function()? onRefresh,
    Future<Either<WatchReadFailed, Unit>> Function()? onShowMore,
  }) = _GivenLiveRows<D>;

  /// The state of the list now, and then each new one. Two in a row are
  /// never equal.
  ///
  /// It never emits an error and does not end by itself: what goes wrong is
  /// in [LiveRowsState.problem]. It is the same object each time, so a
  /// `StreamBuilder` may take it in `build`. Listeners share one
  /// subscription and one set of rows. When the last one leaves, the list
  /// stops, and the next one starts it anew.
  Stream<LiveRowsState<D>> get states;

  /// Reads the rows again now, as for a pull to refresh. Ends with the read;
  /// at once when [states] has no listener, as there is nothing to read for.
  ///
  /// A `Future`, unlike the calls of a client: a command to a list that is
  /// already running.
  Future<Either<WatchReadFailed, Unit>> refresh();

  /// Shows [count] rows more, or as many more as the list began with, up to
  /// [liveRowsMaxLimit] in all, and ends when they are read.
  ///
  /// Called again before that, as scrolling does, it asks for nothing new.
  /// Called again after a failure, it asks for the same rows.
  Future<Either<WatchReadFailed, Unit>> showMore([int? count]);
}

final class _GivenLiveRows<D> implements LiveRows<D> {
  _GivenLiveRows(this.states, {this._onRefresh, this._onShowMore});

  @override
  final Stream<LiveRowsState<D>> states;

  final Future<Either<WatchReadFailed, Unit>> Function()? _onRefresh;
  final Future<Either<WatchReadFailed, Unit>> Function()? _onShowMore;

  @override
  Future<Either<WatchReadFailed, Unit>> refresh() async =>
      await _onRefresh?.call() ?? const Right(unit);

  @override
  Future<Either<WatchReadFailed, Unit>> showMore([int? count]) async =>
      await _onShowMore?.call() ?? const Right(unit);
}

/// Lets a [ClientObserver] watch a live list. The generated clients use it.
extension ObservedLiveRows<D> on LiveRows<D> {
  /// The same list, telling [observer] when somebody starts listening to its
  /// states, everything that goes wrong, and when the listening ends.
  LiveRows<D> observed(Option<ClientObserver> observer, ClientCall call) =>
      switch (this) {
        final _TableLiveRows<D> list => _TableLiveRows(
          list._engine,
          list._events.observed(observer, call),
        ),
        final other => other,
      };
}

/// The first [limit] rows matching [where], in the order [orderBy], kept up
/// to date by the events of [channel], which is that of every row of the
/// table.
///
/// The subscription is not narrowed by [where]: the server sends no event
/// for a row that stops matching, and the list would keep it. The client
/// checks the rows itself, and what it cannot check or put in order as the
/// database does, it reads again.
///
/// [read] makes the request. [fromMap] decodes a row; with [decodesEvents]
/// false it needs what events do not carry, so a changed row is read.
///
/// The generated clients call it, as they do [watchRows].
LiveRows<D> liveRows<R, D>({
  required Realtime realtime,
  required Object channel,
  required List<String> select,
  required TaskEither<Exception, RowList> Function(List<String> queries) read,
  required D Function(Map<String, dynamic> map) fromMap,
  required bool decodesEvents,
  List<ColumnFilter<R>> where = const [],
  List<Sort<R>> orderBy = const [],
  int limit = 25,
  Option<Duration> refreshEvery = const Option.none(),
}) {
  RangeError.checkValueInInterval(limit, 1, liveRowsMaxLimit, 'limit');
  final sorts = [
    for (final sort in orderBy)
      sortKeyOf(sort) ??
          (throw ArgumentError.value(
            sort.toQuery(),
            'orderBy',
            'a live list is sorted by the columns of its own rows: a random '
                'order has no place for a new row, and a change of a joined '
                'row sends no event',
          )),
  ];
  final tests = [for (final filter in where) rowTestOf(filter)];
  // The server breaks ties by the same column, but in a direction that
  // depends on the indexes of the table: said aloud, it is known here.
  final breaksTies = !sorts.any((sort) => sort.key == r'$id');
  final isDescending = sorts.firstOrNull?.isDescending ?? false;
  final engine = _Engine<D>(
    realtime: realtime,
    channel: channel,
    read: (limit) => read([
      WireQuery.select([
        ...select,
        if (!select.contains('*'))
          for (final sort in sorts)
            if (!sort.key.startsWith(r'$') && !select.contains(sort.key))
              sort.key,
      ]),
      ...filterQueries(where),
      for (final sort in orderBy) sort.toQuery(),
      if (breaksTies && isDescending) WireQuery.orderDesc(sequenceKey),
      if (breaksTies && !isDescending) WireQuery.orderAsc(sequenceKey),
      WireQuery.limit(limit),
    ]),
    limit: limit,
    newWindow: (limit) => LiveWindow(
      limit: limit,
      sorts: sorts,
      tests: tests.contains(null) ? null : tests.nonNulls.toList(),
      fromMap: fromMap,
      breaksTies: breaksTies,
      decodesEvents: decodesEvents,
    ),
    refreshEvery: refreshEvery,
  );
  return _TableLiveRows(engine, engine.events);
}

/// What the engine gives: a state, or something that went wrong, for the
/// observer.
typedef _LiveEvent<D> = Either<WatchException, LiveRowsState<D>>;

final class _TableLiveRows<D> implements LiveRows<D> {
  _TableLiveRows(this._engine, this._events);

  final _Engine<D> _engine;
  final Stream<_LiveEvent<D>> _events;

  // One object for the life of the list: a `StreamBuilder` that is rebuilt
  // with another stream would leave this one, and the list would start anew.
  @override
  late final Stream<LiveRowsState<D>> states = _events.expand(
    (event) => event.match((_) => const [], (state) => [state]),
  );

  @override
  Future<Either<WatchReadFailed, Unit>> refresh() => _engine.refresh();

  @override
  Future<Either<WatchReadFailed, Unit>> showMore([int? count]) =>
      _engine.showMore(count);
}

/// How long the first read waits for the server to confirm the
/// subscription.
const _confirmWait = Duration(seconds: 5);

/// An event that cannot be applied makes the list read again this long after
/// it, so that a burst of them makes one read,
const _quietWait = Duration(milliseconds: 300);

/// but no longer than this after the first of them,
const _longestWait = Duration(seconds: 2);

/// and not sooner than this after the last read began.
const _readsApart = Duration(seconds: 1);

/// How long after a failed read the next one is made: twice as long each
/// time, from the first of these to the second.
const _firstRetry = Duration(seconds: 2);
const _longestRetry = Duration(seconds: 30);

typedef _RowEvent = ({EventKind kind, Map<String, dynamic> payload});

typedef _Reading = Completer<Either<WatchReadFailed, Unit>>;

/// Keeps the rows of one live list while somebody listens to it.
final class _Engine<D> {
  _Engine({
    required this._realtime,
    required this._channel,
    required this._read,
    required this._newWindow,
    required this._limit,
    required this._refreshEvery,
  }) : _step = _limit;

  final Realtime _realtime;
  final Object _channel;
  final TaskEither<Exception, RowList> Function(int limit) _read;
  final Option<Duration> _refreshEvery;

  final LiveWindow<D> Function(int limit) _newWindow;

  /// How many rows [showMore] adds.
  final int _step;

  /// How many rows are to be shown. It stays when the list stops.
  int _limit;

  /// How many rows the last read that succeeded was for. [showMore] counts
  /// from it, so that one repeated after a failure asks for the same rows.
  late int _reached = _limit;

  final _listeners = <MultiStreamController<_LiveEvent<D>>>{};
  _Run<D>? _run;
  Future<Either<WatchReadFailed, Unit>>? _growing;

  late final Stream<_LiveEvent<D>> events = Stream.multi((controller) {
    _listeners.add(controller);
    final run = _run ??= _Run(this);
    controller
      ..add(Right(run.state))
      ..onCancel = () {
        _listeners.remove(controller);
        if (_listeners.isNotEmpty) return null;
        _run = null;
        return run.stop();
      };
    run.start();
  });

  void _tell(_LiveEvent<D> event) {
    for (final listener in _listeners.toList()) {
      listener.add(event);
    }
  }

  Future<Either<WatchReadFailed, Unit>> refresh() async =>
      await _run?.readNow() ?? const Right(unit);

  Future<Either<WatchReadFailed, Unit>> showMore(int? count) {
    final added = RangeError.checkValueInInterval(
      count ?? _step,
      1,
      liveRowsMaxLimit,
      'count',
    );
    return _growing ??= () async {
      if (_run == null) _reached = _limit;
      _limit = min(_reached + added, liveRowsMaxLimit);
      return refresh();
    }().whenComplete(() => _growing = null);
  }
}

/// One life of a live list: from its first listener to its last.
final class _Run<D> {
  _Run(this._engine) : _window = _engine._newWindow(_engine._limit);

  final _Engine<D> _engine;

  final LiveWindow<D> _window;

  late final StreamSubscription<Either<WatchException, Option<_RowEvent>>>
  _events;
  var _isStarted = false;
  var _isStopped = false;

  var _isLoaded = false;
  var _isRejected = false;
  Option<WatchException> _rejected = const Option.none();
  var _isOffline = false;

  /// Whether the connection is back, and the rows are still to be read.
  var _isBack = false;
  Option<WatchException> _failed = const Option.none();

  /// The state the listeners have.
  LiveRowsState<D> state = LiveRowsState<D>.loading();

  /// The events that came during the read being made, or null without one.
  List<_RowEvent>? _pending;

  /// Who waits for the next read to begin and end.
  var _waiting = <_Reading>[];
  var _isReadAsked = false;

  /// When the first event came that the rows are to be read again for.
  DateTime? _outdatedSince;
  DateTime? _lastRead;
  var _failures = 0;

  Timer? _confirmation;
  Timer? _next;
  Timer? _refreshes;

  /// The rows the observer was told of that they do not decode.
  final _toldMalformed = <String>{};

  void start() {
    if (_isStarted) return;
    _isStarted = true;
    // The first read waits for the subscription: what is written in between
    // would be missed otherwise. A confirmation that does not come does not
    // hold it for long.
    _confirmation = Timer(_confirmWait, _confirmed);
    _refreshes = _engine._refreshEvery
        .map(
          (every) => Timer.periodic(every, (_) {
            if (_isLoaded) _ask();
          }),
        )
        .toNullable();
    _events = watchEvents<Option<_RowEvent>>(
      realtime: _engine._realtime,
      channels: [_engine._channel],
      missed: Option.none,
      onSubscribed: () => scheduleMicrotask(_confirmed),
      toEvent: (kind, payload) {
        // What an event cannot be without.
        payload[r'$id'] as String;
        DateTime.parse(payload[r'$updatedAt'] as String);
        return Some((kind: kind, payload: payload));
      },
    ).listen(_onEvent, onDone: _onDone);
  }

  Future<void> stop() {
    _isStopped = true;
    _confirmation?.cancel();
    _next?.cancel();
    _refreshes?.cancel();
    for (final waiting in _waiting) {
      waiting.complete(const Right(unit));
    }
    _waiting = [];
    return _events.cancel();
  }

  void _confirmed() {
    if (_confirmation == null || _isStopped) return;
    _confirmation?.cancel();
    _confirmation = null;
    _ask();
  }

  void _onEvent(Either<WatchException, Option<_RowEvent>> event) {
    switch (event) {
      case Left(value: final problem):
        _onProblem(problem);
      case Right(value: None()):
        _isBack = true;
        _isRejected = false;
        _ask();
      case Right(value: Some(:final value)):
        // An event is a sign of life: what was refused was not all.
        _isRejected = false;
        if (_pending case final pending?) {
          pending.add(value);
        } else if (!_isLoaded || _window.apply(value.kind, value.payload)) {
          _outdated();
        }
    }
    _show();
  }

  void _onProblem(WatchException problem) {
    _engine._tell(Left(problem));
    switch (problem) {
      case WatchNoConnection():
        _isOffline = true;
        _isBack = false;
      case WatchRejected():
        _isRejected = true;
        _rejected = Some(problem);
      case WatchUnexpected():
        _failed = Some(problem);
        _outdated();
      case WatchMalformed() || WatchUnknownEvent() || WatchReadFailed():
        // Something happened to a row, and only a read says what.
        _outdated();
    }
  }

  void _onDone() {
    if (!_isRejected) {
      _isRejected = true;
      _rejected = const Some(WatchRejected(Option.none()));
    }
    // There may have been no confirmation, and none will come.
    _confirmed();
    _show();
  }

  /// Gives the listeners the state, if it is a new one.
  void _show() {
    if (_isStopped) return;
    final problem = _isRejected
        ? _rejected
        : _isOffline
        ? const Some(WatchNoConnection())
        : _failed;
    final next = _isLoaded
        ? LiveRowsState(
            rows: List<D>.unmodifiable(_window.rows),
            hasMore: _window.hasMore,
            problem: problem,
            failures: List.unmodifiable(_window.failures),
          )
        : LiveRowsState<D>.loading(problem: problem);
    for (final failure in next.failures) {
      if (_toldMalformed.add(failure.itemId)) {
        _engine._tell(Left(WatchMalformed(failure)));
      }
    }
    if (next == state) return;
    state = next;
    _engine._tell(Right(next));
  }

  /// Reads the rows soon: an event could not be applied to them.
  void _outdated() {
    if (_isStopped || _confirmation != null) return;
    final now = clock.now();
    final since = _outdatedSince ??= now;
    // The read under way plans the next one when it ends.
    if (_pending != null) return;
    var at = now.add(_quietWait);
    final latest = since.add(_longestWait);
    if (latest.isBefore(at)) at = latest;
    final soonest = _lastRead?.add(_readsApart);
    if (soonest != null && soonest.isAfter(at)) at = soonest;
    _plan(at.difference(now));
  }

  void _plan(Duration wait) {
    _next?.cancel();
    _next = Timer(wait.isNegative ? Duration.zero : wait, _ask);
  }

  /// Reads the rows now, and gives how that ended.
  Future<Either<WatchReadFailed, Unit>> readNow() {
    final reading = _Reading();
    _waiting.add(reading);
    // Before the subscription stands it reads all the same: somebody waits.
    _ask();
    return reading.future;
  }

  /// Makes a read now, or after the one under way.
  void _ask() {
    if (_isStopped) return;
    if (_pending != null) {
      _isReadAsked = true;
      return;
    }
    unawaited(_readOnce());
  }

  Future<void> _readOnce() async {
    _next?.cancel();
    _pending = [];
    _isReadAsked = false;
    _outdatedSince = null;
    _lastRead = clock.now();
    final isBack = _isBack;
    final waiting = _waiting;
    _waiting = [];
    final limit = _engine._limit;
    final result = await _engine._read(limit + 1).run();
    final Either<WatchReadFailed, Unit> outcome;
    if (_isStopped) {
      outcome = const Right(unit);
    } else {
      outcome = result.bimap(WatchReadFailed.new, (_) => unit);
      result.match(_onReadFailed, (rows) {
        _engine._reached = limit;
        _failures = 0;
        _failed = const Option.none();
        _isLoaded = true;
        if (isBack && _isBack) _isOffline = _isBack = false;
        final isOld = _window.load([
          for (final row in rows.rows)
            {...row.toModelMap(), sequenceKey: row.$sequence},
        ], limit);
        if (isOld) _outdatedSince ??= clock.now();
      });
      _applyPending();
      if (outcome case Left(:final value)) _engine._tell(Left(value));
      _show();
      if (_isReadAsked) {
        _ask();
      } else if (_outdatedSince != null) {
        _outdated();
      }
    }
    for (final reading in waiting) {
      reading.complete(outcome);
    }
  }

  void _applyPending() {
    final pending = _pending ?? const [];
    _pending = null;
    if (!_isLoaded) return;
    for (final (:kind, :payload) in pending) {
      if (_window.apply(kind, payload, isReplay: true)) {
        _outdatedSince ??= clock.now();
      }
    }
  }

  void _onReadFailed(Exception cause) {
    _failed = Some(WatchReadFailed(cause));
    // Another failure comes again until something changes: it waits for an
    // event, a reconnect or `refresh`.
    final mayPass = switch (cause) {
      ClientFailure(:final kind) => const {
        FailureKind.noConnection,
        FailureKind.timedOut,
        FailureKind.rateLimited,
        FailureKind.serverError,
      }.contains(kind),
      _ => false,
    };
    if (!mayPass) return;
    final wait = _firstRetry * pow(2, min(_failures++, 4));
    _plan(wait > _longestRetry ? _longestRetry : wait);
  }
}
