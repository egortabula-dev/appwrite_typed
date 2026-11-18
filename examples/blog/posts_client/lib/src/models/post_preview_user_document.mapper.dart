// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_preview_user_document.dart';

class PostPreviewUserDocumentMapper
    extends ClassMapperBase<PostPreviewUserDocument> {
  PostPreviewUserDocumentMapper._();

  static PostPreviewUserDocumentMapper? _instance;
  static PostPreviewUserDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = PostPreviewUserDocumentMapper._(),
      );
    }
    return _instance!;
  }

  @override
  final String id = 'PostPreviewUserDocument';

  static AuthorId _$id(PostPreviewUserDocument v) => v.id;
  static const Field<PostPreviewUserDocument, AuthorId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static String _$name(PostPreviewUserDocument v) => v.name;
  static const Field<PostPreviewUserDocument, String> _f$name = Field(
    'name',
    _$name,
  );

  @override
  final MappableFields<PostPreviewUserDocument> fields = const {
    #id: _f$id,
    #name: _f$name,
  };

  static PostPreviewUserDocument _instantiate(DecodingData data) {
    return PostPreviewUserDocument(
      id: data.dec(_f$id),
      name: data.dec(_f$name),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostPreviewUserDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostPreviewUserDocument>(map);
  }

  static PostPreviewUserDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostPreviewUserDocument>(json);
  }
}

mixin PostPreviewUserDocumentMappable {
  String toJson() {
    return PostPreviewUserDocumentMapper.ensureInitialized()
        .encodeJson<PostPreviewUserDocument>(this as PostPreviewUserDocument);
  }

  Map<String, dynamic> toMap() {
    return PostPreviewUserDocumentMapper.ensureInitialized()
        .encodeMap<PostPreviewUserDocument>(this as PostPreviewUserDocument);
  }

  PostPreviewUserDocumentCopyWith<
    PostPreviewUserDocument,
    PostPreviewUserDocument,
    PostPreviewUserDocument
  >
  get copyWith =>
      _PostPreviewUserDocumentCopyWithImpl<
        PostPreviewUserDocument,
        PostPreviewUserDocument
      >(this as PostPreviewUserDocument, $identity, $identity);
  @override
  String toString() {
    return PostPreviewUserDocumentMapper.ensureInitialized().stringifyValue(
      this as PostPreviewUserDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostPreviewUserDocumentMapper.ensureInitialized().equalsValue(
      this as PostPreviewUserDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostPreviewUserDocumentMapper.ensureInitialized().hashValue(
      this as PostPreviewUserDocument,
    );
  }
}

extension PostPreviewUserDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostPreviewUserDocument, $Out> {
  PostPreviewUserDocumentCopyWith<$R, PostPreviewUserDocument, $Out>
  get $asPostPreviewUserDocument => $base.as(
    (v, t, t2) => _PostPreviewUserDocumentCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PostPreviewUserDocumentCopyWith<
  $R,
  $In extends PostPreviewUserDocument,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({AuthorId? id, String? name});
  PostPreviewUserDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostPreviewUserDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostPreviewUserDocument, $Out>
    implements
        PostPreviewUserDocumentCopyWith<$R, PostPreviewUserDocument, $Out> {
  _PostPreviewUserDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostPreviewUserDocument> $mapper =
      PostPreviewUserDocumentMapper.ensureInitialized();
  @override
  $R call({AuthorId? id, String? name}) => $apply(
    FieldCopyWithData({if (id != null) #id: id, if (name != null) #name: name}),
  );
  @override
  PostPreviewUserDocument $make(CopyWithData data) => PostPreviewUserDocument(
    id: data.get(#id, or: $value.id),
    name: data.get(#name, or: $value.name),
  );

  @override
  PostPreviewUserDocumentCopyWith<$R2, PostPreviewUserDocument, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _PostPreviewUserDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

