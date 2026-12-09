import 'package:appwrite_typed_core/src/file_exceptions.dart';
import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// The description of a file kept in a bucket. [I] is the type of its id.
final class StoredFile<I> {
  /// Creates a [StoredFile].
  const StoredFile({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.size,
    required this.signature,
    required this.createdAt,
    required this.updatedAt,
    required this.permissions,
    this.folder = '',
  });

  /// Reads a file from the map the SDK gives, `File.toMap()`. A failure
  /// when a date cannot be read.
  static Either<MappingFailure, StoredFile<I>> fromMap<I>(
    Map<String, dynamic> map,
    I Function(String id) toId,
  ) => Either.tryCatch(
    () => StoredFile(
      id: toId(map[r'$id'] as String),
      name: map['name'] as String,
      folder: map['folder'] as String? ?? '',
      mimeType: map['mimeType'] as String,
      size: (map['sizeOriginal'] as num).toInt(),
      signature: map['signature'] as String,
      createdAt: DateTime.parse(map[r'$createdAt'] as String),
      updatedAt: DateTime.parse(map[r'$updatedAt'] as String),
      permissions: [
        for (final permission in map[r'$permissions'] as List? ?? const [])
          '$permission',
      ],
    ),
    (error, stackTrace) => MappingFailure(
      itemId: '${map[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The file id.
  final I id;

  /// The file name.
  final String name;

  /// The virtual folder of the file, with a trailing slash; empty for the
  /// root of the bucket.
  final String folder;

  /// The MIME type the server detected.
  final String mimeType;

  /// The size of the file as it was uploaded, in bytes.
  final int size;

  /// The MD5 hash of the content.
  final String signature;

  /// When the file was uploaded.
  final DateTime createdAt;

  /// When the file was last changed.
  final DateTime updatedAt;

  /// The permissions of the file.
  final List<String> permissions;

  @override
  String toString() =>
      'StoredFile(id: $id, name: $name, mimeType: $mimeType, size: $size)';
}

/// What a link to a file gives.
enum FileLink {
  /// The file as it is, shown in place by a browser.
  view,

  /// The file as an attachment a browser saves.
  download,

  /// A rendered preview of an image file.
  preview,
}

/// Builds the direct link to a file of the project at [endpoint]: the
/// address a browser, a player or `Image.network` opens. [preview] is the
/// query of a preview, used when [link] is [FileLink.preview].
///
/// The link carries no session. Whoever opens it reads the file as a guest,
/// so it works when the file is readable by anyone, or when [token] holds a
/// file token that grants access.
Uri fileUrlOf({
  required String endpoint,
  required String project,
  required String bucketId,
  required String fileId,
  required FileLink link,
  Map<String, String> preview = const {},
  Option<String> token = const Option.none(),
}) => switch (Uri.parse(endpoint)) {
  final base => base.replace(
    pathSegments: [
      ...base.pathSegments.where((segment) => segment.isNotEmpty),
      'storage',
      'buckets',
      bucketId,
      'files',
      fileId,
      link.name,
    ],
    queryParameters: {
      'project': project,
      if (link == FileLink.preview) ...preview,
      if (token case Some(:final value)) 'token': value,
    },
  ),
};

/// Why a bucket refuses a file before it is sent: its extension is not
/// among [allowedExtensions], or its [size] is over [maximumFileSize].
///
/// [allowedExtensions] are lower case; empty lets any through. Without a
/// [fileName] the extension is not checked, and without a [size] neither is
/// the size.
Option<UploadFileException> refusedUpload({
  required Option<String> fileName,
  required Option<int> size,
  List<String> allowedExtensions = const [],
  Option<int> maximumFileSize = const Option.none(),
}) {
  if (allowedExtensions.isNotEmpty) {
    if (fileName case Some(value: final name)) {
      final extension = _extensionOf(name);
      if (!allowedExtensions.contains(extension)) {
        return Option.of(UploadFileExtensionNotAllowed(extension));
      }
    }
  }
  if ((maximumFileSize, size) case (
    Some(value: final limit),
    Some(value: final bytes),
  ) when bytes > limit) {
    return Option.of(UploadFileTooLarge(maximumFileSize));
  }
  return const Option.none();
}

String _extensionOf(String name) => switch (name.lastIndexOf('.')) {
  -1 => '',
  final dot => name.substring(dot + 1).toLowerCase(),
};
