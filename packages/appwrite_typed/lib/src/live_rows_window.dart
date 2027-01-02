import 'package:appwrite_typed/src/row_events.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_core/internal.dart';
import 'package:fpdart/fpdart.dart';

/// The column that breaks ties in the order of a live list: the number the
/// database gives a row when it is created.
const sequenceKey = r'$sequence';

/// A row a [LiveWindow] holds.
final class _Entry<D> {
  const _Entry({
    required this.id,
    required this.raw,
    required this.updatedAt,
    required this.row,
  });

  final String id;

  /// The row as the server sent it.
  final Map<String, dynamic> raw;

  final DateTime updatedAt;

  /// The model of the row, or why there is none.
  final Either<MappingFailure, D> row;
}

/// The newest write of a row that an event told of.
typedef _Seen = ({DateTime updatedAt, bool isDeleted});

/// The rows a live list holds, and what an event does to them.
///
/// Every event is asked one question: can it be applied exactly as the
/// database would apply it? If so, it is; if not, the answer is that the rows
/// have to be read again.
///
/// It holds one row more than it shows: that one tells whether anything
/// follows, and takes the place of a row that leaves.
///
/// Part of the machinery of live lists; not exported from the package.
final class LiveWindow<D> {
  /// Creates an empty [LiveWindow].
  ///
  /// The tests check a row on the client; there are none when one of the
  /// filters is for the server alone. `breaksTies` says that the rows are
  /// read with [sequenceKey] as their last order. `decodesEvents` is false
  /// when a model needs what an event does not carry, as related rows.
  LiveWindow({
    required this._limit,
    required this._sorts,
    required this._tests,
    required this._fromMap,
    required this._breaksTies,
    required this._decodesEvents,
  });

  /// How many rows are shown.
  int _limit;

  final List<SortKey> _sorts;
  final List<bool Function(Map<String, dynamic> row)>? _tests;
  final D Function(Map<String, dynamic> map) _fromMap;
  final bool _breaksTies;
  final bool _decodesEvents;

  /// At most `limit + 1` rows, in the order of the list.
  var _held = <_Entry<D>>[];

  /// Whether [_held] is every row there is, and not only the first ones.
  var _isWhole = false;

  /// The last writes events told of, the oldest first. A late event is known
  /// by them, also one about a row that is not held, as a deleted one.
  final _seen = <String, _Seen>{};
  static const _seenAtMost = 512;

  /// The rows shown, in order.
  List<D> get rows => [
    for (final entry in _held.take(_limit))
      if (entry.row case Right(:final value)) value,
  ];

  /// Why rows that would be shown are not.
  List<MappingFailure> get failures => [
    for (final entry in _held.take(_limit))
      if (entry.row case Left(:final value)) value,
  ];

  /// Whether rows follow those shown.
  bool get hasMore => !_isWhole || _held.length > _limit;

  /// Shows [limit] rows from now on, and puts what a read of `limit + 1` of
  /// them gave in the place of what was held. Says whether to read again: an
  /// event has told of a newer write of one of the rows than the read saw.
  bool load(List<Map<String, dynamic>> rows, int limit) {
    _limit = limit;
    _held = [for (final row in rows) _entry(row)];
    _isWhole = rows.length <= limit;
    var isOld = false;
    for (final entry in _held) {
      final seen = _seen[entry.id];
      if (seen == null) continue;
      final order = entry.updatedAt.compareTo(seen.updatedAt);
      if (order < 0 || order == 0 && seen.isDeleted) {
        isOld = true;
        // Asked once: what the next read gives is taken as it is.
        _seen.remove(entry.id);
      }
    }
    return isOld;
  }

  /// Applies an event to the rows, and says whether they have to be read
  /// again.
  ///
  /// [isReplay] is for an event that came while the rows were being read: an
  /// older write than the one read is then no news.
  bool apply(
    EventKind kind,
    Map<String, dynamic> payload, {
    bool isReplay = false,
  }) {
    final id = payload[r'$id'] as String;
    final updatedAt = _updatedAtOf(payload);
    final at = _held.indexWhere((entry) => entry.id == id);
    final held = at < 0 ? null : _held[at];
    final seen = _seen[id];
    final isDeletion = kind == EventKind.delete;

    if (held == null && seen != null && seen.isDeleted) {
      // A write from before the deletion, late.
      if (!updatedAt.isAfter(seen.updatedAt)) return false;
    }
    final known = held?.updatedAt ?? seen?.updatedAt;
    if (known != null && updatedAt.isBefore(known)) {
      // Which of the two writes came last is not known: the event of an
      // increment carries the time of the write before it.
      return isDeletion || !isReplay;
    }
    _see(id, (updatedAt: updatedAt, isDeleted: isDeletion));
    if (isDeletion) return _remove(at);

    final isTie = held != null && updatedAt.isAtSameMomentAs(held.updatedAt);
    // The event of a write that the read already had.
    if (isTie && _isSame(held.raw, payload)) return false;

    final tests = _tests;
    if (tests == null) return true;
    if (!tests.every((test) => test(payload))) return _remove(at);

    final entry = _entry(payload);
    if (held == null) return _insert(entry);
    return _change(at, entry) || isTie;
  }

  bool _remove(int at) {
    if (at < 0) return false;
    _held.removeAt(at);
    return !_isWhole;
  }

  /// Puts a row that was not held in its place.
  bool _insert(_Entry<D> entry) {
    if (!_hasPlace(entry)) return true;
    final place = _placeOf(entry);
    if (place == _held.length && !_isWhole) {
      // It is beyond what is held, where others are too. Nothing held says
      // nothing of where that is.
      return _held.isEmpty;
    }
    if (!_decodesEvents) return true;
    _held.insert(place, entry);
    if (_held.length > _limit + 1) {
      _held.removeLast();
      _isWhole = false;
    }
    return false;
  }

  /// Puts [entry] in place of the older content of the row held [at].
  bool _change(int at, _Entry<D> entry) {
    final held = _held[at];
    final staysThere = _sorts.every(
      (sort) => _isSameValue(held.raw[sort.key], entry.raw[sort.key]),
    );
    if (!_decodesEvents) return true;
    if (staysThere || !_hasPlace(entry)) {
      _held[at] = entry;
      return !staysThere;
    }
    _held.removeAt(at);
    final place = _placeOf(entry);
    _held.insert(place, entry);
    // Rows that are not held may come before it there.
    return place == _held.length - 1 && !_isWhole;
  }

  /// Whether the client knows where [entry] goes: every column of the order
  /// is one it compares, and none is empty. Databases differ in where they
  /// put the empty ones.
  bool _hasPlace(_Entry<D> entry) => _sorts.every(
    (sort) =>
        sort.valueOf(entry.raw) != null &&
        _held.every((held) => sort.valueOf(held.raw) != null),
  );

  int _placeOf(_Entry<D> entry) {
    final place = _held.indexWhere((held) => _compare(entry.raw, held.raw) < 0);
    return place < 0 ? _held.length : place;
  }

  int _compare(Map<String, dynamic> a, Map<String, dynamic> b) {
    for (final sort in _sorts) {
      final order = Comparable.compare(sort.valueOf(a)!, sort.valueOf(b)!);
      if (order != 0) return sort.isDescending ? -order : order;
    }
    if (!_breaksTies) return 0;
    final order = _compareSequences('${a[sequenceKey]}', '${b[sequenceKey]}');
    return _sorts.firstOrNull?.isDescending ?? false ? -order : order;
  }

  _Entry<D> _entry(Map<String, dynamic> raw) {
    final id = raw[r'$id'] as String;
    return _Entry(
      id: id,
      raw: raw,
      updatedAt: _updatedAtOf(raw),
      row: Either.tryCatch(
        () => _fromMap(raw),
        (error, stackTrace) =>
            MappingFailure(itemId: id, error: error, stackTrace: stackTrace),
      ),
    );
  }

  void _see(String id, _Seen write) {
    _seen
      ..remove(id)
      ..[id] = write;
    if (_seen.length > _seenAtMost) _seen.remove(_seen.keys.first);
  }
}

DateTime _updatedAtOf(Map<String, dynamic> raw) =>
    DateTime.parse(raw[r'$updatedAt'] as String);

/// A number where the database counts rows, text that grows with time where
/// it does not.
int _compareSequences(String a, String b) => switch ((
  BigInt.tryParse(a),
  BigInt.tryParse(b),
)) {
  (final BigInt a, final BigInt b) => a.compareTo(b),
  _ => a.compareTo(b),
};

/// Whether an event brings nothing new to a row as it was read: every column
/// both have is the same. A read may leave columns out, and an event leaves
/// out the related rows.
bool _isSame(Map<String, dynamic> read, Map<String, dynamic> event) =>
    event.entries.every(
      (column) =>
          !read.containsKey(column.key) ||
          _isSameValue(read[column.key], column.value),
    );

bool _isSameValue(Object? a, Object? b) => switch ((a, b)) {
  (final List<Object?> a, final List<Object?> b) =>
    a.length == b.length && a.indexed.every((e) => _isSameValue(e.$2, b[e.$1])),
  (final Map<Object?, Object?> a, final Map<Object?, Object?> b) =>
    a.length == b.length &&
        a.entries.every(
          (e) => b.containsKey(e.key) && _isSameValue(e.value, b[e.key]),
        ),
  _ => a == b,
};
