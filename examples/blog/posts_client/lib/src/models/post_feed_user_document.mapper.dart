// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_feed_user_document.dart';

class PostFeedUserDocumentMapper extends ClassMapperBase<PostFeedUserDocument> {
  PostFeedUserDocumentMapper._();

  static PostFeedUserDocumentMapper? _instance;
  static PostFeedUserDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostFeedUserDocumentMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'PostFeedUserDocument';

  static AuthorId _$id(PostFeedUserDocument v) => v.id;
  static const Field<PostFeedUserDocument, AuthorId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static String _$name(PostFeedUserDocument v) => v.name;
  static const Field<PostFeedUserDocument, String> _f$name = Field(
    'name',
    _$name,
  );

  @override
  final MappableFields<PostFeedUserDocument> fields = const {
    #id: _f$id,
    #name: _f$name,
  };

  static PostFeedUserDocument _instantiate(DecodingData data) {
    return PostFeedUserDocument(id: data.dec(_f$id), name: data.dec(_f$name));
  }

  @override
  final Function instantiate = _instantiate;

  static PostFeedUserDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostFeedUserDocument>(map);
  }

  static PostFeedUserDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostFeedUserDocument>(json);
  }
}

mixin PostFeedUserDocumentMappable {
  String toJson() {
    return PostFeedUserDocumentMapper.ensureInitialized()
        .encodeJson<PostFeedUserDocument>(this as PostFeedUserDocument);
  }

  Map<String, dynamic> toMap() {
    return PostFeedUserDocumentMapper.ensureInitialized()
        .encodeMap<PostFeedUserDocument>(this as PostFeedUserDocument);
  }

  PostFeedUserDocumentCopyWith<
    PostFeedUserDocument,
    PostFeedUserDocument,
    PostFeedUserDocument
  >
  get copyWith =>
      _PostFeedUserDocumentCopyWithImpl<
        PostFeedUserDocument,
        PostFeedUserDocument
      >(this as PostFeedUserDocument, $identity, $identity);
  @override
  String toString() {
    return PostFeedUserDocumentMapper.ensureInitialized().stringifyValue(
      this as PostFeedUserDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostFeedUserDocumentMapper.ensureInitialized().equalsValue(
      this as PostFeedUserDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostFeedUserDocumentMapper.ensureInitialized().hashValue(
      this as PostFeedUserDocument,
    );
  }
}

extension PostFeedUserDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostFeedUserDocument, $Out> {
  PostFeedUserDocumentCopyWith<$R, PostFeedUserDocument, $Out>
  get $asPostFeedUserDocument => $base.as(
    (v, t, t2) => _PostFeedUserDocumentCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PostFeedUserDocumentCopyWith<
  $R,
  $In extends PostFeedUserDocument,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({AuthorId? id, String? name});
  PostFeedUserDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostFeedUserDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostFeedUserDocument, $Out>
    implements PostFeedUserDocumentCopyWith<$R, PostFeedUserDocument, $Out> {
  _PostFeedUserDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostFeedUserDocument> $mapper =
      PostFeedUserDocumentMapper.ensureInitialized();
  @override
  $R call({AuthorId? id, String? name}) => $apply(
    FieldCopyWithData({if (id != null) #id: id, if (name != null) #name: name}),
  );
  @override
  PostFeedUserDocument $make(CopyWithData data) => PostFeedUserDocument(
    id: data.get(#id, or: $value.id),
    name: data.get(#name, or: $value.name),
  );

  @override
  PostFeedUserDocumentCopyWith<$R2, PostFeedUserDocument, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _PostFeedUserDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

