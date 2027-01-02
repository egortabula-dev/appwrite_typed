import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

const _core = 'package:appwrite_typed/appwrite_typed.dart';

/// What the type of a folder has besides the constants of the folders: its
/// own members and those of the text it is.
const _folderMembers = {
  'root', 'inside', //
  'allMatches', 'codeUnitAt', 'codeUnits', 'compareTo', 'contains',
  'endsWith', 'indexOf', 'isEmpty', 'isNotEmpty', 'lastIndexOf', 'length',
  'matchAsPrefix', 'padLeft', 'padRight', 'replaceAll', 'replaceAllMapped',
  'replaceFirst', 'replaceFirstMapped', 'replaceRange', 'runes', 'split',
  'splitMapJoin', 'startsWith', 'substring', 'toLowerCase', 'toUpperCase',
  'trim', 'trimLeft', 'trimRight', //
};

/// A storage bucket resolved to Dart names.
class BucketIR {
  /// Resolves [spec] against the settings of the bucket in the snapshot.
  BucketIR({required this.spec, required this.schema})
    : model = spec.modelName,
      plural = spec.plural ?? pascal(spec.id) {
    if (has('preview') && !schema.hasTransformations) {
      throw GenerationException(
        'Bucket `$id`: the spec lists `preview`, but image transformations '
        'are disabled on the bucket. Enable them on the server and pull the '
        'schema again, or remove `preview` from `operations`.',
        span: spec.span,
      );
    }
  }

  /// The bucket part of the spec.
  final BucketSpec spec;

  /// The settings of the bucket.
  final BucketSchema schema;

  /// The singular name of a file, such as `PostImage`.
  final String model;

  /// The plural name, such as `PostImages`.
  final String plural;

  /// The bucket id.
  String get id => schema.id;

  /// `PostImageId`.
  String get idType => '${model}Id';

  /// `PostImageFile`.
  String get fileType => '${model}File';

  /// `PostImageToken`.
  String get tokenType => '${model}Token';

  /// Whether the spec lists the folders of the bucket.
  bool get hasFolders => spec.folders.isNotEmpty;

  /// `PostImageFolder`, or plain text when the spec lists no folders.
  String get folderType => hasFolders ? '${model}Folder' : 'String';

  /// `PostImageFields`.
  String get fields => '${model}Fields';

  /// `PostImagesClient`.
  String get client => '${plural}Client';

  /// `post_image`.
  String get file => snake(model);

  /// `postImageId`.
  String get idParameter => '${camel(model)}Id';

  /// Whether the client offers [operation].
  bool has(String operation) => spec.operations.contains(operation);

  /// The names of the methods of the client.
  List<String> get methods => [
    if (has('upload')) 'upload$model',
    if (has('get')) 'get$model',
    if (has('list')) 'get$plural',
    if (has('update')) 'update$model',
    if (has('delete')) 'delete$model',
    if (has('download')) 'download$model',
    if (has('view')) 'view$model',
    if (has('preview')) 'preview$model',
    if (has('watch')) ...['watch$plural', 'watch$model'],
    if (has('tokens')) ...[
      'get${model}Tokens',
      'create${model}Token',
      'get${model}Token',
      'update${model}Token',
      'delete${model}Token',
    ],
    'viewUrl',
    'downloadUrl',
    if (schema.hasTransformations) 'previewUrl',
  ];

  /// `post_image_id.dart`.
  String emitId() =>
      '''
/// The id of a file in the `$id` bucket.
extension type const $idType(String value) implements Object {}
''';

  /// `post_image_folder.dart`.
  String emitFolder() {
    final constants = enumConstants(spec.folders, members: _folderMembers);
    return '''
/// A virtual folder of the `$id` bucket: one the spec lists, one [inside] it,
/// or [root].
///
/// It is the text the server keeps, with a slash at the end, so it can be
/// compared with the `folder` of a `$fileType`.
extension type const $folderType._(String _path) implements String {
  /// The folder at [path], whether the spec lists it or not.
  $folderType(String path)
    : this._(path.isEmpty || path.endsWith('/') ? path : '\$path/');

  /// The root of the bucket.
  static const root = $folderType._('');

${constants.entries.map((entry) => '''
${docComment('The folder `${entry.key}`.', indent: 2)}
  static const ${entry.value} = $folderType._(${literal(entry.key)});
''').join('\n')}
  /// The folders the spec lists, in its order.
  static const List<$folderType> values = [${constants.values.join(', ')}];

  /// The folder at [path] inside this one, such as one for each user.
  $folderType inside(String path) => $folderType('\$_path\$path');
}
''';
  }

  /// `post_image_file.dart`.
  String emitFile(String package) =>
      '''
${imports({_core, 'package:$package/src/models/${file}_id.dart', if (hasFolders) 'package:$package/src/models/${file}_folder.dart'})}

/// The description of a file of the `$id` bucket.
typedef $fileType = StoredFile<$idType>;
${has('tokens') ? '''
/// A token that opens a file of the `$id` bucket without a session.
typedef $tokenType = FileToken<$idType>;
''' : ''}
/// Typed references to what the files of the `$id` bucket can be filtered
/// and sorted by.
abstract final class $fields {
  /// The file id.
  static const id = IdColumn<$fileType, $idType>();

  /// When the file was uploaded.
  static const createdAt = DateTimeColumn<$fileType>(r'\$createdAt');

  /// When the file was last changed.
  static const updatedAt = DateTimeColumn<$fileType>(r'\$updatedAt');

  /// The file name.
  static const name = StringColumn<$fileType>('name');

  /// The virtual folder of the file.
  static const folder = FolderColumn<$fileType, $folderType>('folder');

  /// The MIME type the server detected.
  static const mimeType = StringColumn<$fileType>('mimeType');

  /// The size of the file as it was uploaded, in bytes.
  static const size = NumColumn<$fileType, int>('sizeOriginal');

  /// The MD5 hash of the content.
  static const signature = StringColumn<$fileType>('signature');
}
''';

  /// `post_images_client.dart`.
  String emitClient(String package) {
    final noun = words(model);
    final nouns = words(plural);
    final policy = spec.permissions;
    final policyParameters = [
      for (final MapEntry(key: parameter, value: type)
          in policy?.types.entries ?? const <MapEntry<String, String>>[])
        'required $type $parameter,',
    ].join('\n');
    final uploadPermissions = policy == null
        ? 'Option<List<String>> permissions = const Option.none(),'
        : '';
    final uploadArgument = policy == null
        ? 'permissions: permissions,'
        : 'permissions: Option.of(${policy.expression}),';
    final uploadDoc = policy == null
        ? ''
        : '\n  ///\n  /// The file gets the permissions the spec sets for '
              'this bucket.';
    final limit = schema.maximumFileSize;
    final extensions = schema.allowedFileExtensions;
    final limits = [
      if (limit != null && limit > 0)
        'A file can be at most $limit bytes.'
      else
        'The bucket sets no limit of its own on the size of a file.',
      if (extensions.isEmpty)
        'Any extension is accepted.'
      else
        'Accepted extensions: ${extensions.join(', ')}.',
    ].join(' ');
    const linkDoc = '''
  ///
  /// Nothing is requested. The link carries no session: it opens for whoever
  /// can read the file as a guest, or with a file [token].''';
    final methods = [
      if (has('upload'))
        '''
  /// Uploads [file] as ${article(noun)} $noun, into the virtual [folder]
  /// when it is given${hasFolders ? '' : ', such as `covers/`'}.
  ///
  /// The extension is checked against the bucket before anything is sent,
  /// and so is the size when the file is given as bytes. Pass [$idParameter]
  /// to make a retry safe: a repeated call then fails with
  /// [UploadFileAlreadyExists] instead of uploading a duplicate.
  ///
  /// A file over 5 MB goes in chunks. When its upload was interrupted, the
  /// same call with the same [$idParameter] sends only what the server does
  /// not have; if the file is already there whole, it is returned. An id
  /// that was made up is in the failure: [UploadFileException.fileId].$uploadDoc
  TaskEither<UploadFileException, $fileType> upload$model({
    required InputFile file,
    $policyParameters
    Option<$idType> $idParameter = const Option.none(),
    $uploadPermissions
    Option<$folderType> folder = const Option.none(),
    Option<void Function(UploadProgress progress)> onProgress =
        const Option.none(),
  }) => _files.upload(
    file: file,
    fileId: $idParameter,
    $uploadArgument
    folder: folder,
    onProgress: onProgress,
    timeout: _transferTimeout,
  );
''',
      if (has('get'))
        '''
  /// Reads the description of the $noun with [$idParameter].
  TaskEither<GetFileException, $fileType> get$model({
    required $idType $idParameter,
  }) => _files.get(fileId: $idParameter);
''',
      if (has('list'))
        '''
  /// Reads a page of the $nouns matching every filter in [where].
  ///
  /// [search] looks for the text in the file names.
  TaskEither<GetFilesException, PartialList<$fileType>> get$plural({
    List<Filter<$fileType>> where = const [],
    List<Sort<$fileType>> orderBy = const [],
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<int> offset = const Option.none(),
    Option<$idType> cursorAfter = const Option.none(),
    Option<$idType> cursorBefore = const Option.none(),
    bool countTotal = true,
  }) => _files.list(
    where: where,
    orderBy: orderBy,
    search: search,
    limit: limit,
    offset: offset,
    cursorAfter: cursorAfter,
    cursorBefore: cursorBefore,
    countTotal: countTotal,
  );

  /// Reads every page of the $nouns matching every filter in [where], one
  /// after another, [pageSize] files at a time.
  ///
  /// The stream ends after the last page, after the first failure, or
  /// after [maxPages] pages. A page is asked for only when the listener is
  /// ready for it. The server is not asked to count the files, and the time
  /// limit of the client is that of each page.
  Stream<Either<GetFilesException, PartialList<$fileType>>> getAll$plural({
    List<Filter<$fileType>> where = const [],
    List<Sort<$fileType>> orderBy = const [],
    Option<String> search = const Option.none(),
    int pageSize = defaultPageSize,
    Option<int> maxPages = const Option.none(),
  }) => pages(
    (cursor) => _files.list(
      where: where,
      orderBy: orderBy,
      search: search,
      limit: pageSize,
      cursorAfter: cursor.map($idType.new),
      countTotal: false,
    ).timedOut(_timeout, GetFilesTimedOut.new),
    maxPages: maxPages,
  );
''',
      if (has('update'))
        '''
  /// Renames the $noun with [$idParameter], replaces its permissions, or
  /// both.
  TaskEither<UpdateFileException, $fileType> update$model({
    required $idType $idParameter,
    Option<String> name = const Option.none(),
    Option<List<String>> permissions = const Option.none(),
  }) => _files.update(
    fileId: $idParameter,
    name: name,
    permissions: permissions,
  );
''',
      if (has('delete'))
        '''
  /// Deletes the $noun with [$idParameter].
  TaskEither<DeleteFileException, Unit> delete$model({
    required $idType $idParameter,
  }) => _files.delete(fileId: $idParameter);
''',
      if (has('download'))
        '''
  /// Reads the content of the $noun with [$idParameter], as a browser would
  /// save it.
  TaskEither<ReadFileException, Uint8List> download$model({
    required $idType $idParameter,
    Option<String> token = const Option.none(),
  }) => _files.download(fileId: $idParameter, token: token);
''',
      if (has('view'))
        '''
  /// Reads the content of the $noun with [$idParameter], as a browser would
  /// show it.
  TaskEither<ReadFileException, Uint8List> view$model({
    required $idType $idParameter,
    Option<String> token = const Option.none(),
  }) => _files.view(fileId: $idParameter, token: token);
''',
      if (has('preview'))
        '''
  /// Reads a rendered preview of the $noun with [$idParameter].
  TaskEither<ReadFileException, Uint8List> preview$model({
    required $idType $idParameter,
    ImagePreview preview = const ImagePreview(),
    Option<String> token = const Option.none(),
  }) => _files.preview(
    fileId: $idParameter,
    preview: preview,
    token: token,
  );
''',
      if (has('watch')) ...[
        '''
  /// Watches the $nouns: emits an event every time one is uploaded,
  /// changed or deleted.
  ///
  /// [where] narrows the events on the server to the files matching every
  /// filter. Only the filters realtime understands are accepted: see
  /// [EventFilter].
  ///
  /// The subscription opens when the stream is listened to and closes when
  /// the listener cancels. Failures arrive as values: the stream itself
  /// never emits an error. When the connection is lost the stream gives
  /// [WatchNoConnection] and goes on; once it is back it gives
  /// [FileEventsMissed]: read again what the screen shows.
  Stream<FileEventResult<$idType>> watch$plural({
    List<EventFilter<$fileType>> where = const [],
  }) => _files.watch(realtime: _realtime, where: where);
''',
        '''
  /// Watches the $noun with [$idParameter]: emits an event every time it is
  /// changed or deleted.
  ///
  /// The subscription opens when the stream is listened to and closes when
  /// the listener cancels. Failures arrive as values: the stream itself
  /// never emits an error. When the connection is lost the stream gives
  /// [WatchNoConnection] and goes on; once it is back it gives
  /// [FileEventsMissed]: read again what the screen shows.
  Stream<FileEventResult<$idType>> watch$model({
    required $idType $idParameter,
  }) => _files.watch(realtime: _realtime, fileId: Option.of($idParameter));
''',
      ],
      if (has('tokens')) ...[
        '''
  /// Reads the tokens of the $noun with [$idParameter].
  TaskEither<ListFileTokensException, PartialList<$tokenType>>
  get${model}Tokens({required $idType $idParameter}) =>
      _tokens.list(fileId: $idParameter);
''',
        '''
  /// Makes a token that opens the $noun with [$idParameter] to whoever
  /// holds it, until [expiresAt] or for ever. Put its `secret` in the
  /// `token` of [viewUrl] or [downloadUrl].
  TaskEither<CreateFileTokenException, $tokenType> create${model}Token({
    required $idType $idParameter,
    Option<DateTime> expiresAt = const Option.none(),
  }) => _tokens.create(fileId: $idParameter, expiresAt: expiresAt);
''',
        '''
  /// Reads the token with [tokenId].
  TaskEither<GetFileTokenException, $tokenType> get${model}Token({
    required FileTokenId tokenId,
  }) => _tokens.get(tokenId);
''',
        '''
  /// Sets when the token with [tokenId] stops working: at [expiresAt], or
  /// never without it.
  TaskEither<UpdateFileTokenException, $tokenType> update${model}Token({
    required FileTokenId tokenId,
    Option<DateTime> expiresAt = const Option.none(),
  }) => _tokens.update(tokenId, expiresAt: expiresAt);
''',
        '''
  /// Deletes the token with [tokenId]. Deleting the $noun does not delete
  /// its tokens.
  TaskEither<DeleteFileTokenException, Unit> delete${model}Token({
    required FileTokenId tokenId,
  }) => _tokens.delete(tokenId);
''',
      ],
      '''
  /// The direct link that shows the $noun with [$idParameter]: an address
  /// for `Image.network`, a player or a browser.
$linkDoc
  Uri viewUrl({
    required $idType $idParameter,
    Option<String> token = const Option.none(),
  }) => _files.url(
    fileId: $idParameter,
    link: FileLink.view,
    token: token,
  );
''',
      '''
  /// The direct link that saves the $noun with [$idParameter] as a file.
$linkDoc
  Uri downloadUrl({
    required $idType $idParameter,
    Option<String> token = const Option.none(),
  }) => _files.url(
    fileId: $idParameter,
    link: FileLink.download,
    token: token,
  );
''',
      if (schema.hasTransformations)
        '''
  /// The direct link to a rendered preview of the $noun with
  /// [$idParameter].
$linkDoc
  Uri previewUrl({
    required $idType $idParameter,
    ImagePreview preview = const ImagePreview(),
    Option<String> token = const Option.none(),
  }) => _files.url(
    fileId: $idParameter,
    link: FileLink.preview,
    preview: preview,
    token: token,
  );
''',
    ];
    final readsBytes = has('download') || has('view') || has('preview');
    final uris = {
      if (readsBytes) 'dart:typed_data',
      'package:appwrite/appwrite.dart',
      _core,
      'package:fpdart/fpdart.dart',
      'package:$package/src/models/models.dart',
    };
    return '''
${imports(uris)}

/// Client for the files of the `$id` bucket.
///
${docComment(limits)}
class $client {
  /// Creates ${article(client)} [$client].
  $client({
    required Storage storage,${has('watch') ? '\n    required this._realtime,' : ''}${has('tokens') ? '\n    required Tokens tokens,' : ''}
  }) : ${has('tokens') ? '_tokens = FileTokens(tokens: tokens, bucketId: bucketId, toId: $idType.new),\n      ' : ''}_files = BucketFiles(
        storage: storage,
        bucketId: bucketId,
        toId: $idType.new,
        ${limit != null && limit > 0 ? 'maximumFileSize: const Option.of(maximumFileSize),' : ''}
        ${extensions.isEmpty ? '' : 'allowedExtensions: allowedExtensions,'}
      );

  /// The id of the bucket.
  static const bucketId = ${literal(id)};

  /// The largest file the bucket accepts, in bytes; 0 when the bucket sets
  /// no limit of its own.
  static const maximumFileSize = ${limit ?? 0};

  /// The extensions the bucket accepts, lower case and without the dot;
  /// empty when any will do.
  static const allowedExtensions = <String>[${extensions.map(literal).join(', ')}];

  final BucketFiles<$idType> _files;
  ${has('tokens') ? 'final FileTokens<$idType> _tokens;' : ''}
  ${has('watch') ? 'final Realtime _realtime;' : ''}

${methods.join('\n')}
}
''';
  }
}
