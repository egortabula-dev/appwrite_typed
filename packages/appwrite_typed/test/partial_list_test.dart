import 'package:appwrite_typed/appwrite_typed.dart';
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
}
