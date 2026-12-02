import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

/// A table of [count] rows read [limit] at a time; the rows in [broken] do
/// not decode. [asked] collects the cursors of the requests.
PageFetch<String, int> _table(
  int count, {
  required int limit,
  required List<Option<String>> asked,
  Set<int> broken = const {},
  Set<int> failingRequests = const {},
}) => (cursor) {
  asked.add(cursor);
  if (failingRequests.contains(asked.length)) {
    return TaskEither.left('request ${asked.length} failed');
  }
  final start = cursor.match(() => 0, (id) => int.parse(id) + 1);
  final ids = [for (var i = start; i < count && i < start + limit; i++) i];
  return TaskEither.right(
    [
      for (final id in ids)
        broken.contains(id)
            ? Either<MappingFailure, int>.left(
                MappingFailure(
                  itemId: '$id',
                  error: 'broken',
                  stackTrace: StackTrace.empty,
                ),
              )
            : Either<MappingFailure, int>.right(id),
    ].toPartialList(
      total: const Option.none(),
      ids: [for (final id in ids) '$id'],
      limit: limit,
    ),
  );
};

void main() {
  group('pages', () {
    test('reads page after page by the cursor of the one before, to the '
        'page that came short', () async {
      final asked = <Option<String>>[];

      final read = await pages(_table(5, limit: 2, asked: asked)).toList();

      expect(asked, [const None(), const Some('1'), const Some('3')]);
      expect(
        [for (final page in read) page.match((_) => null, (p) => p.items)],
        [
          [0, 1],
          [2, 3],
          [4],
        ],
      );
    });

    test('a last page that came full is followed by an empty one', () async {
      final asked = <Option<String>>[];

      final read = await pages(_table(4, limit: 2, asked: asked)).toList();

      expect(asked, hasLength(3));
      expect(read.last.match((_) => null, (p) => p.items), isEmpty);
    });

    test('stops after the first failure and gives it', () async {
      final asked = <Option<String>>[];

      final read = await pages(
        _table(9, limit: 2, asked: asked, failingRequests: {2}),
      ).toList();

      expect(asked, hasLength(2));
      expect(
        read.last,
        const Left<String, PartialList<int>>('request 2 failed'),
      );
    });

    test('stops after maxPages', () async {
      final asked = <Option<String>>[];

      final read = await pages(
        _table(9, limit: 2, asked: asked),
        maxPages: const Some(2),
      ).toList();

      expect(read, hasLength(2));
      expect(asked, hasLength(2));
    });

    test('keeps a row that does not decode in its page and goes on', () async {
      final read = await pages(
        _table(3, limit: 2, asked: [], broken: {1}),
      ).toList();

      expect(read, hasLength(2));
      expect(
        read.first.match((_) => null, (p) => p.failures.single.itemId),
        '1',
      );
    });

    test('asks for a page only when the listener takes it', () async {
      final asked = <Option<String>>[];

      await pages(_table(9, limit: 2, asked: asked)).first;

      expect(asked, hasLength(1));
    });
  });

  group('everyRow', () {
    test('gives the rows of all the pages as one list', () async {
      final result = await everyRow(
        _table(5, limit: 2, asked: []),
        onMalformed: (failure) => 'malformed ${failure.itemId}',
      ).run();

      expect(result.match((failure) => failure, (rows) => rows), [
        0,
        1,
        2,
        3,
        4,
      ]);
    });

    test('an empty table is an empty list', () async {
      final result = await everyRow(
        _table(0, limit: 2, asked: []),
        onMalformed: (failure) => 'malformed',
      ).run();

      expect(result.match((failure) => failure, (rows) => rows), isEmpty);
    });

    test('the first row that does not decode fails the whole list, and no '
        'page is read after it', () async {
      final asked = <Option<String>>[];

      final result = await everyRow(
        _table(9, limit: 2, asked: asked, broken: {3, 7}),
        onMalformed: (failure) => 'malformed ${failure.itemId}',
      ).run();

      expect(result, const Left<String, List<int>>('malformed 3'));
      expect(asked, hasLength(2));
    });

    test('a failure of a page fails the whole list', () async {
      final result = await everyRow(
        _table(9, limit: 2, asked: [], failingRequests: {3}),
        onMalformed: (failure) => 'malformed',
      ).run();

      expect(result, const Left<String, List<int>>('request 3 failed'));
    });
  });
}
