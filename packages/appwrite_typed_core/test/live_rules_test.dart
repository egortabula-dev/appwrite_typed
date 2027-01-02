import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_core/internal.dart';
import 'package:test/test.dart';

class _Row {}

const _views = NumColumn<_Row, int>('views');
const _title = StringColumn<_Row>('title');
const _pinned = BoolColumn<_Row>('pinned');
const _createdAt = DateTimeColumn<_Row>(r'$createdAt');
const _updatedAt = DateTimeColumn<_Row>(r'$updatedAt');
const _length = DurationColumn<_Row>('length', DurationUnit.seconds);
const _id = IdColumn<_Row, String>();
const _tags = ListColumn<_Row, String>('tags');
const _author = RelationColumn<_Row, _Row>('author');

void main() {
  group('rowTestOf', () {
    final moment = DateTime.utc(2026);

    test('checks what the database and the client compare alike', () {
      // Arrange
      final filters = <Filter<_Row>>[
        _views.greaterThan(1),
        _views.isNotIn([1, 2]),
        _title.equal('a'),
        _title.isNull(),
        _createdAt.lessThan(moment),
        _length.lessThan(const Duration(seconds: 5)),
        _pinned.equal(true),
        _updatedAt.isNotNull(),
        EventFilter.or([
          _views.equal(1),
          _title.isIn(['a', 'b']),
        ]),
      ];

      // Assert
      for (final filter in filters) {
        expect(rowTestOf(filter), isNotNull, reason: '${filter.toQuery()}');
      }
    });

    test('leaves to the server what the client cannot tell', () {
      // Arrange
      final filters = <Filter<_Row>>[
        _title.greaterThan('a'),
        _title.startsWith('a'),
        _views.between(1, 2),
        _tags.contains('a'),
        _author.where(_views.equal(1)),
        _updatedAt.greaterThan(moment),
        _updatedAt.equal(moment),
        EventFilter.and([_views.equal(1), _title.lessThan('b')]),
        EventFilter.or([_views.equal(1), _title.lessThan('b')]),
        Filter.or([_views.equal(1), _title.startsWith('b')]),
      ];

      // Assert
      for (final filter in filters) {
        expect(rowTestOf(filter), isNull, reason: '${filter.toQuery()}');
      }
    });

    test('a filter that matches every row passes every row', () {
      expect(rowTestOf(Filter.or<_Row>([]))!({}), isTrue);
      expect(rowTestOf(Filter.and<_Row>([]))!({}), isTrue);
    });
  });

  group('sortKeyOf', () {
    test('reads numbers, moments and flags to compare them', () {
      expect(sortKeyOf(_views.desc)!.isDescending, isTrue);
      expect(sortKeyOf(_views.asc)!.isDescending, isFalse);
      expect(sortKeyOf(_views.asc)!.valueOf({'views': 2}), 2);
      expect(sortKeyOf(_length.asc)!.valueOf({'length': 2}), 2);
      expect(sortKeyOf(_pinned.asc)!.valueOf({'pinned': true}), 1);
      expect(sortKeyOf(_pinned.asc)!.valueOf({'pinned': false}), 0);
      expect(
        sortKeyOf(
          _createdAt.asc,
        )!.valueOf({r'$createdAt': '2026-01-01T03:00:00.000+03:00'}),
        DateTime.utc(2026).millisecondsSinceEpoch,
      );
    });

    test('has nothing to compare an empty column by', () {
      expect(sortKeyOf(_views.asc)!.valueOf({'views': null}), isNull);
      expect(sortKeyOf(_views.asc)!.valueOf({}), isNull);
    });

    test('does not compare text, ids and the time of the last write', () {
      for (final sort in [_title.asc, _id.asc, _updatedAt.desc]) {
        expect(sortKeyOf(sort)!.isComparable, isFalse);
        expect(
          sortKeyOf(sort)!.valueOf({
            'title': 'a',
            r'$id': 'a',
            r'$updatedAt': '2026-01-01T00:00:00.000+00:00',
          }),
          isNull,
        );
      }
    });

    test('there is none for a random order and for a joined row', () {
      // Arrange
      const join = Join<_Row, _Row>(
        table: 'others',
        alias: 'other',
        on: [('other', r'$id')],
      );

      // Assert
      expect(sortKeyOf(Sort<_Row>.random()), isNull);
      expect(sortKeyOf(join.sort(_views.asc)), isNull);
    });
  });
}
