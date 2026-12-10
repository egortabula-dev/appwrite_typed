import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

/// Records the arguments of `deleteExecution`, and answers it or throws
/// [error].
class _Functions implements Functions {
  _Functions({this.error});

  final Object? error;
  Map<Symbol, Object?>? deleted;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #deleteExecution) {
      return super.noSuchMethod(invocation);
    }
    deleted = invocation.namedArguments;
    if (error case final error?) return Future<Never>.error(error);
    return Future<dynamic>.value();
  }
}

void main() {
  group('delete', () {
    test('deletes the execution of the function', () async {
      // Arrange
      final functions = _Functions();

      // Act
      final result = await FunctionExecutions(
        functions,
        functionId: 'reports',
      ).delete(const ExecutionId('e1')).run();

      // Assert
      expect(result, const Right<DeleteExecutionException, Unit>(unit));
      expect(functions.deleted, {#functionId: 'reports', #executionId: 'e1'});
    });

    for (final (error, matcher) in [
      (
        AppwriteException('No', 404, 'execution_not_found'),
        isA<DeleteExecutionNotFound>(),
      ),
      (
        AppwriteException('No', 404, 'function_not_found'),
        isA<DeleteExecutionNotFound>(),
      ),
      (
        AppwriteException('No', 401, 'general_unauthorized_scope'),
        isA<DeleteExecutionForbidden>(),
      ),
      (
        AppwriteException('Busy', 400, 'execution_in_progress'),
        isA<DeleteExecutionRejected>().having(
          (failure) => failure.message,
          'message',
          const Some('Busy'),
        ),
      ),
      (AppwriteException('', 429), isA<DeleteExecutionRateLimited>()),
      (
        AppwriteException('Down', 503, '', ''),
        isA<DeleteExecutionServerError>().having(
          (failure) => failure.statusCode,
          'statusCode',
          503,
        ),
      ),
      (
        AppwriteException('SocketException: Connection refused'),
        isA<DeleteExecutionNoConnection>(),
      ),
      (StateError('odd'), isA<DeleteExecutionUnexpected>()),
    ]) {
      test(
        'makes ${error.runtimeType} ${matcher.describe(StringDescription())}',
        () async {
          // Act
          final result = await FunctionExecutions(
            _Functions(error: error),
            functionId: 'reports',
          ).delete(const ExecutionId('e1')).run();

          // Assert
          expect(result.getLeft().toNullable(), matcher);
        },
      );
    }
  });
}
