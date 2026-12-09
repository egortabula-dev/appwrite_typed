import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

extension type const _FileId(String value) implements Object {}

Map<String, dynamic> _token({String expire = ''}) => {
  r'$id': 't1',
  r'$createdAt': '2026-12-09T10:00:00.000+00:00',
  'resourceId': 'images:f1',
  'resourceType': 'files',
  'expire': expire,
  'secret': 'secret-jwt',
  'accessedAt': '',
};

class _FakeTokens implements Tokens {
  final calls = <String>[];

  @override
  Future<models.ResourceToken> createFileToken({
    required String bucketId,
    required String fileId,
    String? expire,
  }) async {
    calls.add('create $bucketId $fileId $expire');
    return models.ResourceToken.fromMap(_token(expire: expire ?? ''));
  }

  @override
  Future<models.ResourceTokenList> list({
    required String bucketId,
    required String fileId,
    List<String>? queries,
    bool? total,
  }) async {
    calls.add('list $bucketId $fileId ${queries?.length}');
    return models.ResourceTokenList.fromMap({
      'total': 1,
      'tokens': [_token()],
    });
  }

  @override
  Future<models.ResourceToken> update({
    required String tokenId,
    String? expire,
  }) async {
    calls.add('update $tokenId $expire');
    return models.ResourceToken.fromMap(_token(expire: expire ?? ''));
  }

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

FileTokens<_FileId> _client(_FakeTokens tokens) =>
    FileTokens(tokens: tokens, bucketId: 'images', toId: _FileId.new);

void main() {
  test('a token knows its bucket and its file, and hides its secret', () async {
    // Arrange
    final tokens = _FakeTokens();

    // Act
    final token = await _client(tokens)
        .create(
          fileId: const _FileId('f1'),
          expiresAt: Some(DateTime.utc(2030)),
        )
        .run();

    // Assert
    final made = token.getOrElse((failure) => fail('$failure'));
    expect(made.id, const FileTokenId('t1'));
    expect(made.bucketId, 'images');
    expect(made.fileId, const _FileId('f1'));
    expect(made.expiresAt, Some(DateTime.utc(2030)));
    expect(made.accessedAt, const None());
    expect('$made', isNot(contains('secret-jwt')));
    expect(tokens.calls, ['create images f1 2030-01-01T00:00:00.000Z']);
  });

  test('lists the tokens of a file, and takes the expiry back', () async {
    // Arrange
    final tokens = _FakeTokens();
    final client = _client(tokens);

    // Act
    final page = await client.list(fileId: const _FileId('f1')).run();
    final never = await client.update(const FileTokenId('t1')).run();

    // Assert
    expect(
      page.map((list) => list.items.single.expiresAt).toNullable(),
      const None(),
    );
    expect(never.map((token) => token.expiresAt).toNullable(), const None());
    expect(tokens.calls, ['list images f1 1', 'update t1 null']);
  });

  test('a missing token, file or bucket is not found', () {
    expect(
      getFileTokenExceptionOf(
        AppwriteException('No', 404, 'token_not_found'),
        StackTrace.current,
      ),
      isA<GetFileTokenNotFound>(),
    );
    for (final type in ['storage_file_not_found', 'storage_bucket_not_found']) {
      expect(
        createFileTokenExceptionOf(
          AppwriteException('No', 404, type),
          StackTrace.current,
        ),
        isA<CreateFileTokenNotFound>(),
        reason: type,
      );
    }
    expect(
      updateFileTokenExceptionOf(
        AppwriteException('Past', 400, 'general_argument_invalid'),
        StackTrace.current,
      ),
      isA<UpdateFileTokenRejected>(),
    );
  });
}
