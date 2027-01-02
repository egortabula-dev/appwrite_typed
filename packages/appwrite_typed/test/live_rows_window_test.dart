// Each step of a test reads on its own line.
// ignore_for_file: cascade_invocations

import 'dart:math';

import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:appwrite_typed/src/live_rows_window.dart';
import 'package:appwrite_typed/src/row_events.dart';
import 'package:appwrite_typed_core/internal.dart';
import 'package:test/test.dart';

typedef _Row = Map<String, dynamic>;

const _views = NumColumn<_Row, int>('views');
const _rating = NumColumn<_Row, double>('rating');
const _title = StringColumn<_Row>('title');
const _pinned = BoolColumn<_Row>('pinned');
const _createdAt = DateTimeColumn<_Row>(r'$createdAt');
const _updatedAt = DateTimeColumn<_Row>(r'$updatedAt');

String _moment(int millisecond) => DateTime.utc(
  2026,
).add(Duration(milliseconds: millisecond)).toIso8601String();

_Row _row(
  String id, {
  int sequence = 1,
  int updated = 0,
  Map<String, Object?> columns = const {},
}) => {
  r'$id': id,
  r'$sequence': '$sequence',
  r'$createdAt': _moment(sequence),
  r'$updatedAt': _moment(updated),
  ...columns,
};

LiveWindow<_Row> _window({
  List<Sort<_Row>> orderBy = const [],
  List<ColumnFilter<_Row>> where = const [],
  int limit = 3,
  bool decodesEvents = true,
  _Row Function(_Row)? fromMap,
}) {
  final tests = where.map(rowTestOf).toList();
  return LiveWindow(
    limit: limit,
    sorts: [for (final sort in orderBy) sortKeyOf(sort)!],
    tests: tests.contains(null) ? null : tests.nonNulls.toList(),
    fromMap: fromMap ?? (map) => map,
    breaksTies: true,
    decodesEvents: decodesEvents,
  );
}

extension on LiveWindow<_Row> {
  List<String> get ids => [for (final row in rows) row[r'$id'] as String];

  bool update(_Row row) => apply(EventKind.update, row);
}

void main() {
  _Row viewed(String id, int? views, {int sequence = 1, int updated = 0}) =>
      _row(
        id,
        sequence: sequence,
        updated: updated,
        columns: {'views': views},
      );

  group('a new row', () {
    test('goes to its place', () {
      // Arrange
      final window = _window(orderBy: [_views.desc])
        ..load([viewed('a', 9), viewed('b', 1, sequence: 2)], 3);

      // Act
      final isOutdated = window.apply(
        EventKind.create,
        viewed('c', 5, sequence: 3),
      );

      // Assert
      expect(isOutdated, isFalse);
      expect(window.ids, ['a', 'c', 'b']);
      expect(window.hasMore, isFalse);
    });

    test('pushes the last one out of a full window', () {
      // Arrange
      final window = _window(orderBy: [_views.desc], limit: 2)
        ..load([viewed('a', 9), viewed('b', 1)], 2);

      // Act
      window.apply(EventKind.create, viewed('c', 5));

      // Assert
      expect(window.ids, ['a', 'c']);
      expect(window.hasMore, isTrue);
    });

    test('beyond what is held changes nothing', () {
      // Arrange
      final window = _window(orderBy: [_views.desc], limit: 1)
        ..load([viewed('a', 9), viewed('b', 5)], 1);

      // Act
      final isOutdated = window.apply(EventKind.create, viewed('c', 1));

      // Assert
      expect(isOutdated, isFalse);
      expect(window.ids, ['a']);
    });

    test('equal to others goes by its number, not as text', () {
      // Arrange
      final up = _window(orderBy: [_views.asc])
        ..load([viewed('i', 1, sequence: 9)], 3);
      final down = _window(orderBy: [_views.desc])
        ..load([viewed('i', 1, sequence: 9)], 3);

      // Act
      for (final window in [up, down]) {
        window.apply(EventKind.create, viewed('j', 1, sequence: 10));
      }

      // Assert
      expect(up.ids, ['i', 'j']);
      expect(down.ids, ['j', 'i']);
    });
  });

  group('a row that leaves', () {
    test('gives its place to the one held in reserve, and the rest is '
        'read', () {
      // Arrange
      final window = _window(limit: 2)
        ..load([for (var i = 1; i < 4; i++) _row('$i', sequence: i)], 2);

      // Act
      final isOutdated = window.apply(
        EventKind.delete,
        _row('1'),
      );

      // Assert
      expect(window.ids, ['2', '3']);
      expect(window.hasMore, isTrue);
      expect(isOutdated, isTrue);
    });

    test('from a list held whole needs no read', () {
      // Arrange
      final window = _window()..load([_row('1'), _row('2')], 3);

      // Act
      final isOutdated = window.apply(EventKind.delete, _row('1'));

      // Assert
      expect(window.ids, ['2']);
      expect(isOutdated, isFalse);
    });

    test('leaves too when it stops matching, and comes back when it matches '
        'again', () {
      // Arrange
      final window = _window(where: [_views.greaterThan(3)])
        ..load([viewed('a', 5)], 3);

      // Act & Assert
      expect(window.update(viewed('a', 1, updated: 1)), isFalse);
      expect(window.ids, isEmpty);
      expect(window.update(viewed('a', 7, updated: 2)), isFalse);
      expect(window.ids, ['a']);
    });
  });

  group('a changed row', () {
    test('past the last one held has to be looked for', () {
      // Arrange
      final window = _window(orderBy: [_views.desc], limit: 1)
        ..load([viewed('a', 9), viewed('b', 5)], 1);

      // Act
      final isOutdated = window.update(viewed('a', 1, updated: 1));

      // Assert
      expect(isOutdated, isTrue);
      expect(window.ids, ['b']);
    });

    test('of a text order stays when the text does, and is read when it '
        'does not', () {
      // Arrange
      _Row titled(String title, int updated, {bool pinned = false}) => _row(
        'a',
        updated: updated,
        columns: {'title': title, 'pinned': pinned},
      );
      final window = _window(orderBy: [_title.asc])..load([titled('x', 0)], 3);

      // Act & Assert
      expect(window.update(titled('x', 1, pinned: true)), isFalse);
      expect(window.rows.single['pinned'], isTrue);
      expect(window.update(titled('y', 2)), isTrue);
      expect(window.rows.single['title'], 'y');
      expect(
        window.apply(
          EventKind.create,
          _row('b', columns: {'title': 'z'}),
        ),
        isTrue,
      );
    });

    test('in the order of the last write is read: an increment does not tell '
        'its time', () {
      // Arrange
      final window = _window(orderBy: [_updatedAt.desc])..load([_row('a')], 3);

      // Act & Assert
      expect(window.update(_row('a', updated: 5)), isTrue);
    });

    test('with an empty column of the order is read', () {
      // Arrange
      final window = _window(orderBy: [_views.asc])
        ..load([viewed('a', 1), viewed('b', 2)], 3);

      // Act & Assert
      expect(window.update(viewed('a', null, updated: 1)), isTrue);
      expect(window.apply(EventKind.create, viewed('c', 3)), isTrue);
    });
  });

  group('a late event', () {
    test('older than the row is not applied, and the rows are read', () {
      // Arrange
      final window = _window()..load([viewed('a', 2, updated: 5)], 3);

      // Act
      final isOutdated = window.update(viewed('a', 1, updated: 4));

      // Assert
      expect(isOutdated, isTrue);
      expect(window.rows.single['views'], 2);
    });

    test('from before the read is no news', () {
      // Arrange
      final window = _window()..load([viewed('a', 2, updated: 5)], 3);

      // Act
      final isOutdated = window.apply(
        EventKind.update,
        viewed('a', 1, updated: 4),
        isReplay: true,
      );

      // Assert
      expect(isOutdated, isFalse);
      expect(window.rows.single['views'], 2);
    });

    test('of a deleted row does not bring it back', () {
      // Arrange
      final window = _window()..load([_row('a', updated: 5)], 3);
      window.apply(EventKind.delete, _row('a', updated: 5));

      // Act & Assert
      expect(window.update(_row('a', updated: 5)), isFalse);
      expect(window.update(_row('a', updated: 4)), isFalse);
      expect(window.ids, isEmpty);
    });

    test('that the read already had changes nothing, whatever the filters '
        'make of it', () {
      // Arrange
      final row = _row('a', columns: {'title': 'Ann'});
      // The database may take `ann` for `Ann`.
      final window = _window(where: [_title.equal('ann')])..load([row], 3);

      // Act & Assert
      expect(window.update({...row}), isFalse);
      expect(window.ids, ['a']);
    });

    test('of the same moment with other content is applied and read', () {
      // Arrange
      final window = _window()..load([viewed('a', 1)], 3);

      // Act & Assert
      expect(window.update(viewed('a', 2)), isTrue);
      expect(window.rows.single['views'], 2);
    });
  });

  test('a read older than an event is made again, once', () {
    // Arrange
    final window = _window()..load([_row('a')], 3);
    window.apply(EventKind.delete, _row('a'));

    // Act & Assert
    expect(window.load([_row('a')], 3), isTrue);
    expect(window.load([_row('a')], 3), isFalse);
  });

  test('a filter for the server alone has every event read, and a deleted '
      'row still goes at once', () {
    // Arrange
    final window = _window(where: [_title.startsWith('a')])
      ..load([_row('a'), _row('b')], 3);

    // Act & Assert
    expect(window.apply(EventKind.create, _row('c')), isTrue);
    expect(window.update(_row('b', updated: 1)), isTrue);
    expect(window.apply(EventKind.delete, _row('a')), isFalse);
    expect(window.ids, ['b']);
  });

  test('a model that needs related rows is read, and a row that leaves is '
      'not', () {
    // Arrange
    final window = _window(decodesEvents: false, where: [_views.greaterThan(0)])
      ..load([
        {
          ...viewed('a', 1),
          'author': {r'$id': 'x'},
        },
      ], 3);

    // Act & Assert
    expect(window.update(viewed('a', 1)), isFalse, reason: 'nothing new');
    expect(window.update(viewed('a', 2, updated: 1)), isTrue);
    expect(window.rows.single['author'], isNotNull);
    expect(window.apply(EventKind.create, viewed('b', 2)), isTrue);
    expect(window.update(viewed('a', 0, updated: 2)), isFalse);
    expect(window.ids, isEmpty);
  });

  test('a row that does not decode keeps its place', () {
    // Arrange
    final window = _window(
      limit: 2,
      fromMap: (map) =>
          map['views'] == null ? throw const FormatException('views') : map,
    )..load([viewed('a', null), viewed('b', 1), viewed('c', 1)], 2);

    // Assert
    expect(window.ids, ['b']);
    expect(window.failures.single.itemId, 'a');
    expect(window.hasMore, isTrue);
  });

  // The database is a list here: after any write the window either shows what
  // a read would give, or asks for one.
  final orders = <String, List<Sort<_Row>>>{
    'no order': [],
    'a number': [_views.asc],
    'a number down, then another': [_views.desc, _rating.asc],
    'a flag down, then a moment': [_pinned.desc, _createdAt.desc],
  };
  final filters = <String, List<ColumnFilter<_Row>>>{
    'every row': [],
    'some rows': [_views.lessThan(4), _pinned.equal(true)],
  };
  for (final MapEntry(key: order, value: orderBy) in orders.entries) {
    for (final MapEntry(key: kind, value: where) in filters.entries) {
      test('shows what the database has: $order, $kind', () {
        final random = Random(587);
        final keys = [for (final sort in orderBy) sortKeyOf(sort)!];
        final isDown = keys.firstOrNull?.isDescending ?? false;
        final tests = where.map((filter) => rowTestOf(filter)!);
        final database = <String, _Row>{};
        List<_Row> read(int limit) {
          final rows =
              database.values
                  .where((row) => tests.every((test) => test(row)))
                  .toList()
                ..sort((a, b) {
                  for (final key in keys) {
                    final order = Comparable.compare(
                      key.valueOf(a)!,
                      key.valueOf(b)!,
                    );
                    if (order != 0) return key.isDescending ? -order : order;
                  }
                  final order = int.parse(
                    a[r'$sequence'] as String,
                  ).compareTo(int.parse(b[r'$sequence'] as String));
                  return isDown ? -order : order;
                });
          return rows.take(limit).toList();
        }

        const limit = 4;
        final window = _window(orderBy: orderBy, where: where, limit: limit)
          ..load(read(limit + 1), limit);
        var reads = 0;
        var sequence = 0;
        for (var step = 1; step <= 3000; step++) {
          Map<String, Object?> columns() => {
            'views': random.nextInt(6),
            'rating': random.nextInt(4) / 2,
            'pinned': random.nextBool(),
          };
          final ids = database.keys.toList();
          final EventKind event;
          final _Row row;
          // About a dozen rows, so that the window is full and not full.
          if (ids.isEmpty || random.nextInt(24) > ids.length + 6) {
            event = EventKind.create;
            sequence++;
            row = _row(
              '$sequence',
              sequence: sequence,
              updated: step,
              columns: columns(),
            );
          } else {
            final old = database[ids[random.nextInt(ids.length)]]!;
            event = random.nextInt(3) == 0
                ? EventKind.delete
                : EventKind.update;
            row = event == EventKind.delete
                ? old
                : {...old, ...columns(), r'$updatedAt': _moment(step)};
          }
          final id = row[r'$id'] as String;
          event == EventKind.delete ? database.remove(id) : database[id] = row;

          if (window.apply(event, row)) {
            reads++;
            expect(window.load(read(limit + 1), limit), isFalse);
          }
          expect(
            window.ids,
            [for (final row in read(limit)) row[r'$id']],
            reason: 'step $step, $event of $id',
          );
          expect(window.hasMore, read(limit + 1).length > limit);
        }
        expect(reads, lessThan(1500), reason: 'most events need no read');
      });
    }
  }
}
