import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/file_token_exceptions.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';

/// The id of a file token.
extension type const FileTokenId(String value) implements Object {}

/// A token that opens one file to whoever holds its [secret], with no
/// session and no permission of their own: put it in the link of the file,
/// as the `token` of `viewUrl` or `downloadUrl`. [I] is the type of the
/// file id.
final class FileToken<I> {
  /// Creates a [FileToken].
  const FileToken({
    required this.id,
    required this.bucketId,
    required this.fileId,
    required this.secret,
    required this.createdAt,
    this.expiresAt = const Option.none(),
    this.accessedAt = const Option.none(),
  });

  /// Reads a token from the map the SDK gives, `ResourceToken.toMap()`.
  ///
  /// The resource of a file token is `<bucket id>:<file id>`.
  static Either<MappingFailure, FileToken<I>> fromMap<I>(
    Map<String, dynamic> map,
    I Function(String id) toId,
  ) => Either.tryCatch(
    () {
      final resource = map['resourceId'] as String;
      final colon = resource.indexOf(':');
      if (colon < 0) {
        throw FormatException('Not a file of a bucket', resource);
      }
      return FileToken(
        id: FileTokenId(map[r'$id'] as String),
        bucketId: resource.substring(0, colon),
        fileId: toId(resource.substring(colon + 1)),
        secret: map['secret'] as String,
        createdAt: DateTime.parse(map[r'$createdAt'] as String),
        expiresAt: _date(map['expire']),
        accessedAt: _date(map['accessedAt']),
      );
    },
    (error, stackTrace) => MappingFailure(
      itemId: '${map[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The token id.
  final FileTokenId id;

  /// The bucket of the file.
  final String bucketId;

  /// The file the token opens.
  final I fileId;

  /// What opens the file: the `token` of its link.
  final String secret;

  /// When the token was made.
  final DateTime createdAt;

  /// When the token stops working; `None` when it never does.
  final Option<DateTime> expiresAt;

  /// When the token was last used. The server updates it at most once a
  /// day.
  final Option<DateTime> accessedAt;

  @override
  String toString() =>
      'FileToken(id: ${id.value}, fileId: $fileId, expiresAt: $expiresAt)';
}

Option<DateTime> _date(Object? raw) => switch (raw) {
  final String text when text.isNotEmpty => Option.of(DateTime.parse(text)),
  _ => const Option.none(),
};

/// The tokens of the files of one bucket, made with an API key.
///
/// The generated client of a bucket with the `tokens` operation wraps this
/// class; it also serves a bucket the spec does not know, given by its id.
final class FileTokens<I extends Object> {
  /// Creates the [FileTokens] of the bucket with [bucketId].
  // Private named parameters are Dart 3.12, newer than a server package.
  const FileTokens({
    required Tokens tokens,
    required String bucketId,
    required I Function(String id) toId,
  }) : _tokens = tokens,
       _bucketId = bucketId,
       _toId = toId;

  final Tokens _tokens;
  final String _bucketId;
  final I Function(String id) _toId;

  /// The most tokens one page holds.
  static const maximumPageSize = 5000;

  /// Reads the tokens of the file with [fileId], at most
  /// [maximumPageSize] of them.
  TaskEither<ListFileTokensException, PartialList<FileToken<I>>> list({
    required I fileId,
    bool total = true,
  }) =>
      TaskEither.tryCatch(
        () => _tokens.list(
          bucketId: _bucketId,
          fileId: _idOf(fileId),
          queries: [Query.limit(maximumPageSize)],
          total: total,
        ),
        listFileTokensExceptionOf,
      ).map(
        (page) => page.tokens
            .map(_read)
            .toPartialList(
              total: total ? Option.of(page.total) : const Option.none(),
              ids: [for (final token in page.tokens) token.$id],
              limit: maximumPageSize,
            ),
      );

  /// Makes a token for the file with [fileId]. It works until [expiresAt],
  /// or for ever without it.
  TaskEither<CreateFileTokenException, FileToken<I>> create({
    required I fileId,
    Option<DateTime> expiresAt = const Option.none(),
  }) => TaskEither.tryCatch(
    () => _tokens.createFileToken(
      bucketId: _bucketId,
      fileId: _idOf(fileId),
      expire: expiresAt.map(_wire).toNullable(),
    ),
    createFileTokenExceptionOf,
  ).chainEither((token) => _read(token).mapLeft(CreateFileTokenMalformed.new));

  /// Reads the token with [tokenId].
  TaskEither<GetFileTokenException, FileToken<I>> get(FileTokenId tokenId) =>
      TaskEither.tryCatch(
        () => _tokens.get(tokenId: tokenId.value),
        getFileTokenExceptionOf,
      ).chainEither((token) => _read(token).mapLeft(GetFileTokenMalformed.new));

  /// Sets when the token with [tokenId] stops working: at [expiresAt], or
  /// never without it.
  TaskEither<UpdateFileTokenException, FileToken<I>> update(
    FileTokenId tokenId, {
    Option<DateTime> expiresAt = const Option.none(),
  }) => TaskEither.tryCatch(
    () => _tokens.update(
      tokenId: tokenId.value,
      expire: expiresAt.map(_wire).toNullable(),
    ),
    updateFileTokenExceptionOf,
  ).chainEither((token) => _read(token).mapLeft(UpdateFileTokenMalformed.new));

  /// Deletes the token with [tokenId]: the links that carry it stop
  /// working.
  TaskEither<DeleteFileTokenException, Unit> delete(FileTokenId tokenId) =>
      TaskEither.tryCatch(() async {
        await _tokens.delete(tokenId: tokenId.value);
        return unit;
      }, deleteFileTokenExceptionOf);

  /// The id as the server takes it: generated ids are extension types over
  /// a string.
  String _idOf(I id) => id as String;

  static String _wire(DateTime at) => at.toUtc().toIso8601String();

  Either<MappingFailure, FileToken<I>> _read(models.ResourceToken token) =>
      FileToken.fromMap(token.toMap(), _toId);
}
