import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

final class _Post {}

final class _Author {}

const _id = IdColumn<_Post, String>();
const _title = StringColumn<_Post>('title');
const _views = NumColumn<_Post, int>('views');
const _tags = ListColumn<_Post, String>('tags');
const _author = RelationColumn<_Post, _Author>('author');
const _name = StringColumn<_Author>('name');

void main() {
  group('a group', () {
    test('of two filters or more is sent as it is', () {
      expect(
        Filter.or([_views.greaterThan(1), _title.isNull()]).toQuery(),
        Some(Query.or([Query.greaterThan('views', 1), Query.isNull('title')])),
      );
    });

    test('of one filter is that filter: the server takes no group of one', () {
      expect(
        Filter.or([_views.greaterThan(1)]).toQuery(),
        Some(Query.greaterThan('views', 1)),
      );
      expect(
        EventFilter.and([_views.greaterThan(1)]).toQuery(),
        Some(Query.greaterThan('views', 1)),
      );
    });

    test('of no filters matches every row and sends nothing', () {
      expect(Filter.or<_Post>([]).toQuery(), const None());
      expect(Filter.and<_Post>([]).toQuery(), const None());
      expect(
        rowQueries<_Post, String>(select: ['*'], where: [Filter.or([])]),
        [
          Query.select(['*']),
        ],
      );
    });

    test('nested in another collapses too', () {
      expect(
        Filter.and([
          _views.greaterThan(1),
          Filter.or([_title.startsWith('a')]),
          Filter.or<_Post>([]),
        ]).toQuery(),
        Some(
          Query.and([
            Query.greaterThan('views', 1),
            Query.startsWith('title', 'a'),
          ]),
        ),
      );
    });

    test('with a filter that matches every row: `or` matches every row, '
        '`and` leaves it out', () {
      final everything = _id.isNotIn([]);

      expect(
        Filter.or([_views.greaterThan(1), everything]).toQuery(),
        const None(),
      );
      expect(
        Filter.and([_views.greaterThan(1), everything]).toQuery(),
        Some(Query.greaterThan('views', 1)),
      );
    });
  });

  group('isNotIn', () {
    test('is notEqual for each value joined by and: the server takes one '
        'value in notEqual', () {
      expect(
        _id.isNotIn(['a', 'b']).toQuery(),
        Some(
          Query.and([Query.notEqual(r'$id', 'a'), Query.notEqual(r'$id', 'b')]),
        ),
      );
    });

    test('of one value is notEqual', () {
      expect(_id.isNotIn(['a']).toQuery(), Some(Query.notEqual(r'$id', 'a')));
    });

    test('of no values matches every row and sends nothing', () {
      expect(filterQueries([_id.isNotIn([]), _views.equal(2)]), [
        Query.equal('views', 2),
      ]);
    });

    test('goes inside a group, and into a filter by a related row', () {
      expect(
        Filter.or([
          _title.isNotIn(['x', 'y']),
          _views.equal(1),
        ]).toQuery(),
        Some(
          Query.or([
            Query.and([
              Query.notEqual('title', 'x'),
              Query.notEqual('title', 'y'),
            ]),
            Query.equal('views', 1),
          ]),
        ),
      );
      expect(
        _author.where(_name.isNotIn(['Ann'])).toQuery(),
        Some(Query.notEqual('author.name', 'Ann')),
      );
      expect(_author.where(_name.isNotIn([])).toQuery(), const None());
    });
  });

  test('text is compared like numbers and dates', () {
    expect(
      filterQueries([
        _title.greaterThan('a'),
        _title.lessThanEqual('k'),
        _title.between('a', 'k'),
        _title.notBetween('a', 'k'),
      ]),
      [
        Query.greaterThan('title', 'a'),
        Query.lessThanEqual('title', 'k'),
        Query.between('title', 'a', 'k'),
        Query.notBetween('title', 'a', 'k'),
      ],
    );
    expect(_title.greaterThan('a'), isA<EventFilter<_Post>>());
  });

  test('an array column is asked whether it has a value', () {
    expect(filterQueries([_tags.isNull(), _tags.isNotNull()]), [
      Query.isNull('tags'),
      Query.isNotNull('tags'),
    ]);
  });
}
