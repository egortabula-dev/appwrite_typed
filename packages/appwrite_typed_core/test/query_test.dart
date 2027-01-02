import 'package:appwrite_typed_core/internal.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

final class _Post {}

final class _Author {}

enum _Role implements ServerEnum {
  admin('admin'),
  superUser('super-user');

  const _Role(this.value);

  @override
  final String value;
}

const _id = IdColumn<_Post, String>();
const _title = StringColumn<_Post>('title');
const _views = NumColumn<_Post, int>('views');
const _tags = ListColumn<_Post, String>('tags');
const _dates = ListColumn<_Post, DateTime>('dates');
const _roles = ListColumn<_Post, _Role>('roles');
const _author = RelationColumn<_Post, _Author>('author');
const _name = StringColumn<_Author>('name');
const _age = NumColumn<_Author, int>('age');
const _byAuthor = Join<_Post, _Author>(
  table: 'users',
  alias: 'author',
  on: [('author', r'$id')],
);

void main() {
  group('a join', () {
    test('is sent as the join of the table under its alias', () {
      expect(
        _byAuthor.toQuery(),
        WireQuery.join('join', 'users', 'author', [
          WireQuery.on('author', r'author.$id'),
        ]),
      );
      expect(
        const Join<_Post, _Author>(
          table: 'users',
          alias: 'a',
          on: [('author', r'$id'), ('team', 'team')],
          kind: JoinKind.left,
        ).toQuery(),
        WireQuery.join('leftJoin', 'users', 'a', [
          WireQuery.on('author', r'a.$id'),
          WireQuery.on('team', 'a.team'),
        ]),
      );
    });

    test('filters and sorts by the columns of the joined row', () {
      expect(
        _byAuthor.where(_name.equal('Ann')).toQuery(),
        Some(WireQuery.equal('author.name', 'Ann')),
      );
      expect(
        Filter.or([
          _byAuthor.where(_age.greaterThan(1)),
          _title.isNull(),
        ]).toQuery(),
        Some(
          WireQuery.or([
            WireQuery.greaterThan('author.age', 1),
            WireQuery.isNull('title'),
          ]),
        ),
      );
      expect(_byAuthor.where(Filter.or<_Author>([])).toQuery(), const None());
      expect(
        _byAuthor.sort(_age.desc).toQuery(),
        WireQuery.orderDesc('author.age'),
      );
    });

    test('goes after the select of the read', () {
      expect(
        rowQueries<_Post, String>(
          select: ['*'],
          joins: [_byAuthor],
          where: [_byAuthor.where(_name.equal('Ann'))],
          orderBy: [_byAuthor.sort(_age.asc)],
        ),
        [
          WireQuery.select(['*']),
          _byAuthor.toQuery(),
          WireQuery.equal('author.name', 'Ann'),
          WireQuery.orderAsc('author.age'),
        ],
      );
    });
  });

  group('a group', () {
    test('of two filters or more is sent as it is', () {
      expect(
        Filter.or([_views.greaterThan(1), _title.isNull()]).toQuery(),
        Some(
          WireQuery.or([
            WireQuery.greaterThan('views', 1),
            WireQuery.isNull('title'),
          ]),
        ),
      );
    });

    test('of one filter is that filter: the server takes no group of one', () {
      expect(
        Filter.or([_views.greaterThan(1)]).toQuery(),
        Some(WireQuery.greaterThan('views', 1)),
      );
      expect(
        EventFilter.and([_views.greaterThan(1)]).toQuery(),
        Some(WireQuery.greaterThan('views', 1)),
      );
    });

    test('of no filters matches every row and sends nothing', () {
      expect(Filter.or<_Post>([]).toQuery(), const None());
      expect(Filter.and<_Post>([]).toQuery(), const None());
      expect(rowQueries<_Post, String>(select: ['*'], where: [Filter.or([])]), [
        WireQuery.select(['*']),
      ]);
    });

    test('nested in another collapses too', () {
      expect(
        Filter.and([
          _views.greaterThan(1),
          Filter.or([_title.startsWith('a')]),
          Filter.or<_Post>([]),
        ]).toQuery(),
        Some(
          WireQuery.and([
            WireQuery.greaterThan('views', 1),
            WireQuery.startsWith('title', 'a'),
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
        Some(WireQuery.greaterThan('views', 1)),
      );
    });
  });

  group('a filter checks a row by itself:', () {
    const price = NumColumn<_Post, double>('price');
    const at = DateTimeColumn<_Post>('at');
    final noon = DateTime.utc(2026, 12, 3, 12);
    const row = {
      r'$id': 'p1',
      'title': 'Tea',
      'views': 100,
      'price': 10,
      'at': '2026-12-03T12:00:00.000+00:00',
      'empty': null,
    };
    const empty = NumColumn<_Post, int>('empty');
    const absent = NumColumn<_Post, int>('absent');

    for (final (what, filter, expected) in <(String, EventFilter<_Post>, bool)>[
      ('equal', _title.equal('Tea'), true),
      ('equal minds the case', _title.equal('tea'), false),
      ('equal of an id', _id.equal('p1'), true),
      ('equal of a double sent as an int', price.equal(10), true),
      ('notEqual', _title.notEqual('Tea'), false),
      ('isIn', _views.isIn([1, 100]), true),
      ('isIn of none', _views.isIn([1, 2]), false),
      ('isNotIn', _views.isNotIn([1, 100]), false),
      ('isNotIn of none', _views.isNotIn([1, 2]), true),
      ('greaterThan of the same', _views.greaterThan(100), false),
      ('greaterThan', _views.greaterThan(99), true),
      ('greaterThanEqual', _views.greaterThanEqual(100), true),
      ('lessThan', _views.lessThan(100), false),
      ('lessThanEqual', _views.lessThanEqual(100), true),
      ('the same moment written otherwise', at.equal(noon), true),
      ('another moment', at.notEqual(noon), false),
      ('a moment in a list', at.isIn([noon]), true),
      ('a date in order', at.lessThanEqual(noon), true),
      ('a later date', at.greaterThan(noon), false),
      ('isNull', empty.isNull(), true),
      ('isNull of a column not in the row', absent.isNull(), true),
      ('isNotNull', empty.isNotNull(), false),
      ('no value equals nothing', empty.equal(1), false),
      ('no value differs from nothing', empty.notEqual(1), false),
      ('no value is in no order', empty.lessThan(1), false),
      ('or', EventFilter.or([_views.equal(1), _title.equal('Tea')]), true),
      ('and', EventFilter.and([_views.equal(1), _title.equal('Tea')]), false),
      ('an empty or', EventFilter.or([]), true),
      ('an empty and', EventFilter.and([]), true),
    ]) {
      test(what, () => expect(filter.matches(row), expected));
    }
  });

  test('a date is sent as the server writes it: realtime compares the two as '
      'text', () {
    const at = DateTimeColumn<_Post>('at');
    // In the time zone of the machine, with microseconds the server drops.
    final date = DateTime.utc(2026, 12, 3, 10, 5, 7, 250, 999).toLocal();
    const sent = '2026-12-03T10:05:07.250+00:00';

    expect(
      filterQueries([
        at.equal(date),
        at.notEqual(date),
        at.isIn([date]),
        at.isNotIn([date]),
        at.greaterThan(date),
        at.greaterThanEqual(date),
        at.lessThan(date),
        at.lessThanEqual(date),
        at.between(date, date),
      ]),
      [
        WireQuery.equal('at', sent),
        WireQuery.notEqual('at', sent),
        WireQuery.equal('at', [sent]),
        WireQuery.notEqual('at', sent),
        WireQuery.greaterThan('at', sent),
        WireQuery.greaterThanEqual('at', sent),
        WireQuery.lessThan('at', sent),
        WireQuery.lessThanEqual('at', sent),
        WireQuery.between('at', sent, sent),
      ],
    );
    expect(at.equal(date).matches({'at': sent}), isTrue);
  });

  group('isNotIn', () {
    test('is notEqual for each value joined by and: the server takes one '
        'value in notEqual', () {
      expect(
        _id.isNotIn(['a', 'b']).toQuery(),
        Some(
          WireQuery.and([
            WireQuery.notEqual(r'$id', 'a'),
            WireQuery.notEqual(r'$id', 'b'),
          ]),
        ),
      );
    });

    test('of one value is notEqual', () {
      expect(
        _id.isNotIn(['a']).toQuery(),
        Some(WireQuery.notEqual(r'$id', 'a')),
      );
    });

    test('of no values matches every row and sends nothing', () {
      expect(filterQueries([_id.isNotIn([]), _views.equal(2)]), [
        WireQuery.equal('views', 2),
      ]);
    });

    test('goes inside a group, and into a filter by a related row', () {
      expect(
        Filter.or([
          _title.isNotIn(['x', 'y']),
          _views.equal(1),
        ]).toQuery(),
        Some(
          WireQuery.or([
            WireQuery.and([
              WireQuery.notEqual('title', 'x'),
              WireQuery.notEqual('title', 'y'),
            ]),
            WireQuery.equal('views', 1),
          ]),
        ),
      );
      expect(
        _author.where(_name.isNotIn(['Ann'])).toQuery(),
        Some(WireQuery.notEqual('author.name', 'Ann')),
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
        WireQuery.greaterThan('title', 'a'),
        WireQuery.lessThanEqual('title', 'k'),
        WireQuery.between('title', 'a', 'k'),
        WireQuery.notBetween('title', 'a', 'k'),
      ],
    );
    expect(_title.greaterThan('a'), isA<EventFilter<_Post>>());
  });

  test('an array column is asked whether it has a value', () {
    expect(filterQueries([_tags.isNull(), _tags.isNotNull()]), [
      WireQuery.isNull('tags'),
      WireQuery.isNotNull('tags'),
    ]);
  });

  group('the elements of an array are sent as the server keeps them:', () {
    test('an enum as its value', () {
      expect(
        filterQueries([
          _roles.contains(_Role.superUser),
          _roles.notContains(_Role.superUser),
          _roles.containsAny(_Role.values),
          _roles.containsAll(_Role.values),
        ]),
        [
          WireQuery.containsAny('roles', ['super-user']),
          WireQuery.notContains('roles', 'super-user'),
          WireQuery.containsAny('roles', ['admin', 'super-user']),
          WireQuery.containsAll('roles', ['admin', 'super-user']),
        ],
      );
    });

    test('a date in UTC', () {
      final date = DateTime.utc(2026, 12, 3, 10).toLocal();
      const sent = '2026-12-03T10:00:00.000+00:00';

      expect(
        filterQueries([
          _dates.contains(date),
          _dates.notContains(date),
          _dates.containsAny([date]),
          _dates.containsAll([date]),
        ]),
        [
          WireQuery.containsAny('dates', [sent]),
          WireQuery.notContains('dates', sent),
          WireQuery.containsAny('dates', [sent]),
          WireQuery.containsAll('dates', [sent]),
        ],
      );
    });

    test('text and numbers as they are', () {
      expect(
        filterQueries([
          _tags.contains('a'),
          const ListColumn<_Post, int>('sizes').containsAny([1, 2]),
        ]),
        [
          WireQuery.containsAny('tags', ['a']),
          WireQuery.containsAny('sizes', [1, 2]),
        ],
      );
    });
  });

  group('the related rows a read loads', () {
    test('are narrowed by one relationship query, after the select', () {
      expect(
        rowQueries<_Post, String>(
          select: const ['title', 'author.name'],
          where: [_title.equal('a')],
          related: [
            _author.rows(
              where: [_name.startsWith('A')],
              orderBy: [const StringColumn<_Author>('name').desc],
              limit: const Some(3),
            ),
          ],
        ),
        [
          WireQuery.select(['title', 'author.name']),
          WireQuery.relationship('author', [
            WireQuery.startsWith('name', 'A'),
            WireQuery.orderDesc('name'),
            WireQuery.limit(3),
          ]),
          WireQuery.equal('title', 'a'),
        ],
      );
    });

    test('send nothing when nothing narrows them: the server refuses an '
        'empty relationship query', () {
      expect(
        rowQueries<_Post, String>(
          select: const ['*'],
          related: [_author.rows()],
        ),
        [
          WireQuery.select(['*']),
        ],
      );
    });
  });

  group('a folder of a file', () {
    const folder = FolderColumn<Object, String>('folder');
    List<String> queries(Filter<Object> filter) => filterQueries([filter]);

    test('is compared as the server keeps it, with a slash at the end', () {
      expect(queries(folder.equal('covers')), [
        WireQuery.equal('folder', 'covers/'),
      ]);
      expect(queries(folder.equal('covers/')), [
        WireQuery.equal('folder', 'covers/'),
      ]);
      expect(queries(folder.isIn(['covers', ''])), [
        WireQuery.equal('folder', ['covers/', '']),
      ]);
      expect(folder.equal('covers').matches({'folder': 'covers/'}), isTrue);
      expect(folder.equal('').matches({'folder': 'covers/'}), isFalse);
    });

    test('matches with the folders inside it, and not with one whose name '
        'only starts the same', () {
      expect(queries(folder.within('covers')), [
        WireQuery.startsWith('folder', 'covers/'),
      ]);
    });

    test('the root with the folders inside it is every file', () {
      expect(queries(folder.within('')), isEmpty);
    });
  });
}
