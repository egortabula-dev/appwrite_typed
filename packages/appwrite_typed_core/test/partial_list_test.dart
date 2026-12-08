import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

Either<MappingFailure, String> _failed(String id) => Left(
  MappingFailure(itemId: id, error: 'bad', stackTrace: StackTrace.empty),
);

void main() {
  group('toPartialList', () {
    test('gives the cursors of a page that came full', () {
      // Act
      final page = <Either<MappingFailure, String>>[
        const Right('a'),
        const Right('b'),
      ].toPartialList(total: const None(), ids: ['1', '2'], limit: 2);

      // Assert
      expect(page.nextRowId, const Some('2'));
      expect(page.previousRowId, const Some('1'));
    });

    test('points the cursor at the last row even when it did not decode', () {
      // Act
      final page = [
        const Right<MappingFailure, String>('a'),
        _failed('2'),
      ].toPartialList(total: const None(), ids: ['1', '2'], limit: 2);

      // Assert
      expect(page.items, ['a']);
      expect(page.nextRowId, const Some('2'));
    });

    test('gives no cursor for a page shorter than the limit', () {
      // Act
      final page = <Either<MappingFailure, String>>[
        const Right('a'),
      ].toPartialList(total: const None(), ids: ['1'], limit: 2);

      // Assert
      expect(page.nextRowId, const None());
      expect(page.previousRowId, const None());
    });

    test('gives no cursor for an empty page or when no ids are passed', () {
      expect(
        <Either<MappingFailure, String>>[]
            .toPartialList(total: const None(), limit: 2)
            .nextRowId,
        const None(),
      );
      expect(
        <Either<MappingFailure, String>>[
          const Right('a'),
        ].toPartialList(total: const None()).nextRowId,
        const None(),
      );
    });
  });

  group('a page', () {
    PartialList<String> page({
      List<String> items = const ['a', 'b'],
      List<MappingFailure> failures = const [],
      Option<int> total = const Some(2),
      Option<String> next = const None(),
      Option<String> previous = const None(),
    }) => PartialList(
      items: [...items],
      failures: [...failures],
      total: total,
      nextRowId: next,
      previousRowId: previous,
    );

    test('is equal to another with the same rows', () {
      expect(page(), page());
      expect(page().hashCode, page().hashCode);
    });

    test('differs by its rows, their order and everything else', () {
      for (final other in [
        page(items: ['a']),
        page(items: ['b', 'a']),
        page(
          failures: [
            const MappingFailure(
              itemId: 'c',
              error: 'bad',
              stackTrace: StackTrace.empty,
            ),
          ],
        ),
        page(total: const None()),
        page(next: const Some('b')),
        page(previous: const Some('a')),
      ]) {
        expect(page(), isNot(other));
      }
    });

    test('made of rows alone is complete, counted and the only one', () {
      expect(PartialList.of(const ['a', 'b']), page());
      expect(PartialList.of(const <String>[]).total, const Some(0));
    });
  });

  group('a failure', () {
    MappingFailure failure({String itemId = '1', Object error = 'bad'}) =>
        MappingFailure(
          itemId: itemId,
          error: error,
          stackTrace: StackTrace.current,
        );

    test('is equal to another of the same row with the same message', () {
      expect(
        failure(error: Exception('bad')),
        failure(error: Exception('bad')),
      );
      expect(
        failure(error: Exception('bad')).hashCode,
        failure(error: Exception('bad')).hashCode,
      );
    });

    test('differs by the row, the message and the kind of the error', () {
      expect(failure(), isNot(failure(itemId: '2')));
      expect(failure(), isNot(failure(error: 'worse')));
      expect(
        failure(error: Exception('bad')),
        isNot(failure(error: 'Exception: bad')),
      );
    });
  });
}
