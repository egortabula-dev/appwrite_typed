import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/schema.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

const _core = 'package:appwrite_typed/appwrite_typed.dart';

/// The members of the fields class of a collection besides the keys of its
/// metadata.
const _ownFields = {'id', 'createdAt', 'updatedAt'};

/// A collection of VectorsDB resolved to Dart names, against its settings
/// in the snapshot and the struct of its metadata.
class VectorIR {
  /// Resolves [spec] against [schema] and [metadata].
  VectorIR({required this.spec, required this.schema, required this.metadata}) {
    for (final field in metadata.fields) {
      if (_ownFields.contains(field.name)) {
        throw GenerationException(
          'Vector collection `$id`: the field `${field.name}` of struct '
          '`${metadata.name}` would take the name of a field every document '
          'has. Give it another `name` in the struct.',
          span: spec.span,
        );
      }
    }
  }

  /// The collection part of the spec.
  final VectorCollectionSpec spec;

  /// The settings of the collection.
  final VectorCollectionSchema schema;

  /// The struct of the metadata.
  final StructIR metadata;

  /// The collection id.
  String get id => spec.id;

  /// The singular name of a document, such as `Note`.
  String get model => spec.modelName;

  /// `NoteId`.
  String get idType => '${model}Id';

  /// `NoteDocument`.
  String get documentType => '${model}Document';

  /// `NoteFields`.
  String get fields => '${model}Fields';

  /// `NotesClient`.
  String get client => '${pascal(id)}Client';

  /// The file of the client, without the extension.
  String get file => snake(client);

  /// The reference to [field] of the metadata in the fields class.
  String _field(StructFieldIR field) {
    final type = field.spec.isList || field.struct != null
        ? 'MetadataField<$documentType>'
        : field.isEnum
        ? 'MetadataValue<$documentType, ${field.enumName}>'
        : switch (field.spec.type) {
            'string' => 'MetadataText<$documentType>',
            final scalar => 'MetadataValue<$documentType, ${_scalars[scalar]}>',
          };
    return '''
  /// `metadata.${field.key}`.
  static const ${field.name} = $type(${literal(field.key)});''';
  }

  /// The bulk writes of a server client.
  String get _bulk =>
      '''


  final int _bulkBatchSize;

  /// Writes and deletes many documents in one request each: up to
  /// `bulkBatchSize` documents a call, 100 unless the client was given
  /// another.
  VectorBulk<$idType, ${metadata.name}> get bulk =>
      VectorBulk(this, batchSize: _bulkBatchSize);''';

  static const _scalars = {'int': 'int', 'double': 'double', 'bool': 'bool'};

  /// The library of the collection: its id, its document, its fields and
  /// its client. A client on the [server] also writes in bulk.
  String emit(String package, {bool server = false}) =>
      '''
${imports({'package:appwrite/appwrite.dart', _core, 'package:$package/src/models/models.dart'})}

${docComment('The id of a document of the `$id` collection of VectorsDB.')}
extension type const $idType(String value) implements Object {}

${docComment('A document of the `$id` collection of VectorsDB: a vector of ${schema.dimension} values and [${metadata.name}].')}
typedef $documentType = VectorDocument<$idType, ${metadata.name}>;

${docComment('Typed references to what the documents of the `$id` collection can be filtered and sorted by.')}
///
/// The keys of the metadata filter by equality, text and presence: the
/// server neither compares them by order nor sorts by them.
abstract final class $fields {
  /// The document id.
  static const id = IdColumn<$documentType, $idType>();

  /// When the document was created.
  static const createdAt = DateTimeColumn<$documentType>(r'\$createdAt');

  /// When the document was last changed.
  static const updatedAt = DateTimeColumn<$documentType>(r'\$updatedAt');

${metadata.fields.map(_field).join('\n\n')}
}

${docComment('Client for the `$id` collection of the VectorsDB database `${spec.database}`: vectors of ${schema.dimension} values, with [${metadata.name}].')}
///
/// Search it with `nearest`; filter by [$fields].
final class $client extends VectorCollection<$idType, ${metadata.name}> {
  /// Creates ${article(client)} [$client].
  $client({
    required VectorsDB vectorsDB,${server ? '\n    int bulkBatchSize = defaultBulkBatchSize,' : ''}
    super.observer,
    super.timeout,
    super.retry,
  }) : ${server ? '_bulkBatchSize = bulkBatchSize,\n       ' : ''}super(
         store: VectorsDBStore(vectorsDB),
         databaseId: ${literal(spec.database)},
         collectionId: ${literal(id)},
         dimension: ${schema.dimension},
         toId: $idType.new,
         fromMetadata: ${metadata.name}.fromMap,
         toMetadata: (metadata) => metadata.toMap(),
         client: ${literal(client)},
       );${server ? _bulk : ''}
}
''';
}
