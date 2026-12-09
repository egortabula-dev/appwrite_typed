import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/bucket_exceptions.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';

/// A bucket of the project and its settings.
final class StorageBucket {
  /// Creates a [StorageBucket].
  const StorageBucket({
    required this.id,
    required this.name,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
    required this.permissions,
    required this.fileSecurity,
    required this.enabled,
    required this.maximumFileSize,
    required this.allowedExtensions,
    required this.compression,
    required this.encryption,
    required this.antivirus,
    required this.transformations,
    required this.stripMetadata,
    required this.totalSize,
  });

  /// Reads a bucket from the map the SDK gives, `Bucket.toMap()`.
  static Either<MappingFailure, StorageBucket> fromMap(
    Map<String, dynamic> map,
  ) => Either.tryCatch(
    () => StorageBucket(
      id: map[r'$id'] as String,
      name: map['name'] as String,
      description: map['description'] as String? ?? '',
      createdAt: DateTime.parse(map[r'$createdAt'] as String),
      updatedAt: DateTime.parse(map[r'$updatedAt'] as String),
      permissions: [
        for (final permission in map[r'$permissions'] as List? ?? const [])
          '$permission',
      ],
      fileSecurity: map['fileSecurity'] as bool,
      enabled: map['enabled'] as bool,
      maximumFileSize: (map['maximumFileSize'] as num).toInt(),
      allowedExtensions: [
        for (final extension in map['allowedFileExtensions'] as List? ?? [])
          '$extension',
      ],
      compression: enums.Compression.values.firstWhere(
        (known) => known.value == map['compression'],
        orElse: () =>
            throw FormatException('Unknown compression', map['compression']),
      ),
      encryption: map['encryption'] as bool,
      antivirus: map['antivirus'] as bool,
      transformations: map['transformations'] as bool,
      stripMetadata: map['stripMetadata'] as bool? ?? false,
      totalSize: (map['totalSize'] as num? ?? 0).toInt(),
    ),
    (error, stackTrace) => MappingFailure(
      itemId: '${map[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The bucket id.
  final String id;

  /// The name of the bucket.
  final String name;

  /// What the bucket is for; empty when it was not said.
  final String description;

  /// When the bucket was created.
  final DateTime createdAt;

  /// When the bucket was last changed.
  final DateTime updatedAt;

  /// The permissions of the bucket, for every file in it.
  final List<String> permissions;

  /// Whether the permissions of each file count as well as those of the
  /// bucket.
  final bool fileSecurity;

  /// Whether the bucket can be used. A disabled bucket refuses every request
  /// but those made with an API key.
  final bool enabled;

  /// The largest file the bucket accepts, in bytes.
  final int maximumFileSize;

  /// The extensions the bucket accepts, lower case; empty when any will do.
  final List<String> allowedExtensions;

  /// How the files are compressed on the disk.
  final enums.Compression compression;

  /// Whether the files are encrypted on the disk.
  final bool encryption;

  /// Whether the files are checked for viruses.
  final bool antivirus;

  /// Whether the server renders previews of images.
  final bool transformations;

  /// Whether the server removes the metadata of uploaded images.
  final bool stripMetadata;

  /// The size of all the files of the bucket, in bytes.
  final int totalSize;

  @override
  String toString() => 'StorageBucket(id: $id, name: $name)';
}

/// The buckets of the project, managed with an API key: making one for each
/// customer, changing the limits of one, removing one.
///
/// The files of a bucket are read and written with `BucketFiles`, or with
/// the client the generator makes for a bucket of the spec.
final class ProjectBuckets {
  /// Creates a [ProjectBuckets] over [storage].
  // Private named parameters are Dart 3.12, newer than a server package.
  const ProjectBuckets({required Storage storage}) : _storage = storage;

  final Storage _storage;

  /// Reads the bucket with [id].
  TaskEither<GetBucketException, StorageBucket> get(String id) =>
      TaskEither.tryCatch(
        () => _storage.getBucket(bucketId: id),
        getBucketExceptionOf,
      ).chainEither((bucket) => _read(bucket).mapLeft(GetBucketMalformed.new));

  /// Reads a page of buckets.
  ///
  /// [search] looks for the text in the names and the ids. [limit] is the
  /// size of the page, 25 unless set; the next page starts after the
  /// [PartialList.nextRowId] of this one, given as [after].
  TaskEither<ListBucketsException, PartialList<StorageBucket>> list({
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<String> after = const Option.none(),
    bool total = true,
  }) =>
      TaskEither.tryCatch(
        () => _storage.listBuckets(
          queries: [
            Query.limit(limit),
            if (after case Some(:final value)) Query.cursorAfter(value),
          ],
          search: search.toNullable(),
          total: total,
        ),
        listBucketsExceptionOf,
      ).map(
        (page) => page.buckets
            .map(_read)
            .toPartialList(
              total: total ? Option.of(page.total) : const Option.none(),
              ids: [for (final bucket in page.buckets) bucket.$id],
              limit: limit,
            ),
      );

  /// Creates a bucket named [name]. Without [id] the server picks one.
  ///
  /// A setting left out takes the default of the server: enabled, no file
  /// security, the largest size the server allows, any extension, no
  /// compression, encryption, antivirus and previews on.
  TaskEither<CreateBucketException, StorageBucket> create({
    required String name,
    Option<String> id = const Option.none(),
    Option<String> description = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
    Option<bool> fileSecurity = const Option.none(),
    Option<bool> enabled = const Option.none(),
    Option<int> maximumFileSize = const Option.none(),
    Option<List<String>> allowedExtensions = const Option.none(),
    Option<enums.Compression> compression = const Option.none(),
    Option<bool> encryption = const Option.none(),
    Option<bool> antivirus = const Option.none(),
    Option<bool> transformations = const Option.none(),
    Option<bool> stripMetadata = const Option.none(),
  }) => TaskEither.tryCatch(
    () => _storage.createBucket(
      bucketId: id.getOrElse(ID.unique),
      name: name,
      description: description.toNullable(),
      permissions: permissions.toNullable(),
      fileSecurity: fileSecurity.toNullable(),
      enabled: enabled.toNullable(),
      maximumFileSize: maximumFileSize.toNullable(),
      allowedFileExtensions: allowedExtensions.toNullable(),
      compression: compression.toNullable(),
      encryption: encryption.toNullable(),
      antivirus: antivirus.toNullable(),
      transformations: transformations.toNullable(),
      stripMetadata: stripMetadata.toNullable(),
    ),
    createBucketExceptionOf,
  ).chainEither((bucket) => _read(bucket).mapLeft(CreateBucketMalformed.new));

  /// Changes the settings given of the bucket with [id]; the others stay.
  ///
  /// The server replaces every setting at once and puts back the default of
  /// one it is not sent, so this reads the bucket first and sends what it
  /// has with the changes. A change made by someone else in between is lost.
  TaskEither<UpdateBucketException, StorageBucket> update(
    String id, {
    Option<String> name = const Option.none(),
    Option<String> description = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
    Option<bool> fileSecurity = const Option.none(),
    Option<bool> enabled = const Option.none(),
    Option<int> maximumFileSize = const Option.none(),
    Option<List<String>> allowedExtensions = const Option.none(),
    Option<enums.Compression> compression = const Option.none(),
    Option<bool> encryption = const Option.none(),
    Option<bool> antivirus = const Option.none(),
    Option<bool> transformations = const Option.none(),
    Option<bool> stripMetadata = const Option.none(),
  }) =>
      TaskEither.tryCatch(
            () => _storage.getBucket(bucketId: id),
            updateBucketExceptionOf,
          )
          .chainEither(
            (bucket) => _read(bucket).mapLeft(UpdateBucketMalformed.new),
          )
          .flatMap(
            (current) => TaskEither.tryCatch(
              () => _storage.updateBucket(
                bucketId: id,
                name: name.getOrElse(() => current.name),
                description: description.getOrElse(() => current.description),
                permissions: permissions.getOrElse(() => current.permissions),
                fileSecurity: fileSecurity.getOrElse(
                  () => current.fileSecurity,
                ),
                enabled: enabled.getOrElse(() => current.enabled),
                maximumFileSize: maximumFileSize.getOrElse(
                  () => current.maximumFileSize,
                ),
                allowedFileExtensions: allowedExtensions.getOrElse(
                  () => current.allowedExtensions,
                ),
                compression: compression.getOrElse(() => current.compression),
                encryption: encryption.getOrElse(() => current.encryption),
                antivirus: antivirus.getOrElse(() => current.antivirus),
                transformations: transformations.getOrElse(
                  () => current.transformations,
                ),
                stripMetadata: stripMetadata.getOrElse(
                  () => current.stripMetadata,
                ),
              ),
              updateBucketExceptionOf,
            ),
          )
          .chainEither(
            (bucket) => _read(bucket).mapLeft(UpdateBucketMalformed.new),
          );

  /// Deletes the bucket with [id] and every file in it.
  TaskEither<DeleteBucketException, Unit> delete(String id) =>
      TaskEither.tryCatch(() async {
        await _storage.deleteBucket(bucketId: id);
        return unit;
      }, deleteBucketExceptionOf);

  static Either<MappingFailure, StorageBucket> _read(models.Bucket bucket) =>
      StorageBucket.fromMap(bucket.toMap());
}
