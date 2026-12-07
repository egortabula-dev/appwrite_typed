// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'comment_user_document.dart';

class CommentUserDocumentMapper extends ClassMapperBase<CommentUserDocument> {
  CommentUserDocumentMapper._();

  static CommentUserDocumentMapper? _instance;
  static CommentUserDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CommentUserDocumentMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'CommentUserDocument';

  static AuthorId _$id(CommentUserDocument v) => v.id;
  static const Field<CommentUserDocument, AuthorId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static String _$name(CommentUserDocument v) => v.name;
  static const Field<CommentUserDocument, String> _f$name = Field(
    'name',
    _$name,
  );

  @override
  final MappableFields<CommentUserDocument> fields = const {
    #id: _f$id,
    #name: _f$name,
  };

  static CommentUserDocument _instantiate(DecodingData data) {
    return CommentUserDocument(id: data.dec(_f$id), name: data.dec(_f$name));
  }

  @override
  final Function instantiate = _instantiate;

  static CommentUserDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<CommentUserDocument>(map);
  }

  static CommentUserDocument fromJson(String json) {
    return ensureInitialized().decodeJson<CommentUserDocument>(json);
  }
}

mixin CommentUserDocumentMappable {
  String toJson() {
    return CommentUserDocumentMapper.ensureInitialized()
        .encodeJson<CommentUserDocument>(this as CommentUserDocument);
  }

  Map<String, dynamic> toMap() {
    return CommentUserDocumentMapper.ensureInitialized()
        .encodeMap<CommentUserDocument>(this as CommentUserDocument);
  }

  CommentUserDocumentCopyWith<
    CommentUserDocument,
    CommentUserDocument,
    CommentUserDocument
  >
  get copyWith =>
      _CommentUserDocumentCopyWithImpl<
        CommentUserDocument,
        CommentUserDocument
      >(this as CommentUserDocument, $identity, $identity);
  @override
  String toString() {
    return CommentUserDocumentMapper.ensureInitialized().stringifyValue(
      this as CommentUserDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return CommentUserDocumentMapper.ensureInitialized().equalsValue(
      this as CommentUserDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return CommentUserDocumentMapper.ensureInitialized().hashValue(
      this as CommentUserDocument,
    );
  }
}

extension CommentUserDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, CommentUserDocument, $Out> {
  CommentUserDocumentCopyWith<$R, CommentUserDocument, $Out>
  get $asCommentUserDocument => $base.as(
    (v, t, t2) => _CommentUserDocumentCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class CommentUserDocumentCopyWith<
  $R,
  $In extends CommentUserDocument,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({AuthorId? id, String? name});
  CommentUserDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _CommentUserDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, CommentUserDocument, $Out>
    implements CommentUserDocumentCopyWith<$R, CommentUserDocument, $Out> {
  _CommentUserDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<CommentUserDocument> $mapper =
      CommentUserDocumentMapper.ensureInitialized();
  @override
  $R call({AuthorId? id, String? name}) => $apply(
    FieldCopyWithData({if (id != null) #id: id, if (name != null) #name: name}),
  );
  @override
  CommentUserDocument $make(CopyWithData data) => CommentUserDocument(
    id: data.get(#id, or: $value.id),
    name: data.get(#name, or: $value.name),
  );

  @override
  CommentUserDocumentCopyWith<$R2, CommentUserDocument, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _CommentUserDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

