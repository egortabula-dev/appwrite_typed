import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

void main() {
  group('onlyRow', () {
    const broken = MappingFailure(
      itemId: 'a1',
      error: 'no name',
      stackTrace: StackTrace.empty,
    );

    Future<Either<Object, Option<int>>> read(
      Either<Object, PartialList<int>> page,
    ) => onlyRow(
      TaskEither.fromEither(page),
      onMalformed: (failure) => failure,
    ).run();

    PartialList<int> page({
      List<int> items = const [],
      List<MappingFailure> failures = const [],
    }) => PartialList(items: items, failures: failures, total: const None());

    test('gives the row, or none for an empty page', () async {
      expect(
        await read(Right(page(items: [1]))),
        const Right<Object, Option<int>>(Some(1)),
      );
      expect(
        await read(Right(page())),
        const Right<Object, Option<int>>(None()),
      );
    });

    test('fails on a row that does not decode: it is there', () async {
      expect(
        await read(Right(page(failures: [broken]))),
        const Left<Object, Option<int>>(broken),
      );
    });

    test('fails as the page does', () async {
      expect(
        await read(const Left('offline')),
        const Left<Object, Option<int>>('offline'),
      );
    });
  });

  group('readOrCreate', () {
    /// What was asked for, in order.
    late List<String> calls;

    /// Answers the reads with [reads] in turn and the create with [created].
    Future<Either<String, String>> run(
      List<Either<String, Option<String>>> reads, {
      Either<String, String> created = const Right('created'),
    }) {
      calls = [];
      final left = reads.iterator;
      return readOrCreate<String, String>(
        read: TaskEither(() async {
          calls.add('read');
          expect(left.moveNext(), isTrue, reason: 'one read too many');
          return left.current;
        }),
        create: TaskEither(() async {
          calls.add('create');
          return created;
        }),
        isTaken: (failure) => failure == 'taken',
      ).run();
    }

    test('gives the row that is there and creates nothing', () async {
      expect(
        await run(const [Right(Some('old'))]),
        const Right<String, String>('old'),
      );
      expect(calls, ['read']);
    });

    test('creates the row when there is none', () async {
      expect(
        await run(const [Right(None())]),
        const Right<String, String>('created'),
      );
      expect(calls, ['read', 'create']);
    });

    test('reads the row another caller has just created', () async {
      expect(
        await run(const [
          Right(None()),
          Right(Some('theirs')),
        ], created: const Left('taken')),
        const Right<String, String>('theirs'),
      );
      expect(calls, ['read', 'create', 'read']);
    });

    test(
      'fails as the create did when there is still nothing to read',
      () async {
        expect(
          await run(const [
            Right(None()),
            Right(None()),
          ], created: const Left('taken')),
          const Left<String, String>('taken'),
        );
      },
    );

    test('does not read again after another failure', () async {
      expect(
        await run(const [Right(None())], created: const Left('offline')),
        const Left<String, String>('offline'),
      );
      expect(calls, ['read', 'create']);
    });

    test('does not create when it could not read', () async {
      expect(
        await run(const [Left('offline')]),
        const Left<String, String>('offline'),
      );
      expect(calls, ['read']);
    });
  });
}
