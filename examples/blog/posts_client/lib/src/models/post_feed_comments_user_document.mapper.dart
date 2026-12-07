// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_feed_comments_user_document.dart';

class PostFeedCommentsUserDocumentMapper
    extends ClassMapperBase<PostFeedCommentsUserDocument> {
  PostFeedCommentsUserDocumentMapper._();

  static PostFeedCommentsUserDocumentMapper? _instance;
  static PostFeedCommentsUserDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = PostFeedCommentsUserDocumentMapper._(),
      );
    }
    return _instance!;
  }

  @override
  final String id = 'PostFeedCommentsUserDocument';

  static AuthorId _$id(PostFeedCommentsUserDocument v) => v.id;
  static const Field<PostFeedCommentsUserDocument, AuthorId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static String _$name(PostFeedCommentsUserDocument v) => v.name;
  static const Field<PostFeedCommentsUserDocument, String> _f$name = Field(
    'name',
    _$name,
  );

  @override
  final MappableFields<PostFeedCommentsUserDocument> fields = const {
    #id: _f$id,
    #name: _f$name,
  };

  static PostFeedCommentsUserDocument _instantiate(DecodingData data) {
    return PostFeedCommentsUserDocument(
      id: data.dec(_f$id),
      name: data.dec(_f$name),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostFeedCommentsUserDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostFeedCommentsUserDocument>(map);
  }

  static PostFeedCommentsUserDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostFeedCommentsUserDocument>(json);
  }
}

mixin PostFeedCommentsUserDocumentMappable {
  String toJson() {
    return PostFeedCommentsUserDocumentMapper.ensureInitialized()
        .encodeJson<PostFeedCommentsUserDocument>(
          this as PostFeedCommentsUserDocument,
        );
  }

  Map<String, dynamic> toMap() {
    return PostFeedCommentsUserDocumentMapper.ensureInitialized()
        .encodeMap<PostFeedCommentsUserDocument>(
          this as PostFeedCommentsUserDocument,
        );
  }

  PostFeedCommentsUserDocumentCopyWith<
    PostFeedCommentsUserDocument,
    PostFeedCommentsUserDocument,
    PostFeedCommentsUserDocument
  >
  get copyWith =>
      _PostFeedCommentsUserDocumentCopyWithImpl<
        PostFeedCommentsUserDocument,
        PostFeedCommentsUserDocument
      >(this as PostFeedCommentsUserDocument, $identity, $identity);
  @override
  String toString() {
    return PostFeedCommentsUserDocumentMapper.ensureInitialized()
        .stringifyValue(this as PostFeedCommentsUserDocument);
  }

  @override
  bool operator ==(Object other) {
    return PostFeedCommentsUserDocumentMapper.ensureInitialized().equalsValue(
      this as PostFeedCommentsUserDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostFeedCommentsUserDocumentMapper.ensureInitialized().hashValue(
      this as PostFeedCommentsUserDocument,
    );
  }
}

extension PostFeedCommentsUserDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostFeedCommentsUserDocument, $Out> {
  PostFeedCommentsUserDocumentCopyWith<$R, PostFeedCommentsUserDocument, $Out>
  get $asPostFeedCommentsUserDocument => $base.as(
    (v, t, t2) => _PostFeedCommentsUserDocumentCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PostFeedCommentsUserDocumentCopyWith<
  $R,
  $In extends PostFeedCommentsUserDocument,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({AuthorId? id, String? name});
  PostFeedCommentsUserDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostFeedCommentsUserDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostFeedCommentsUserDocument, $Out>
    implements
        PostFeedCommentsUserDocumentCopyWith<
          $R,
          PostFeedCommentsUserDocument,
          $Out
        > {
  _PostFeedCommentsUserDocumentCopyWithImpl(
    super.value,
    super.then,
    super.then2,
  );

  @override
  late final ClassMapperBase<PostFeedCommentsUserDocument> $mapper =
      PostFeedCommentsUserDocumentMapper.ensureInitialized();
  @override
  $R call({AuthorId? id, String? name}) => $apply(
    FieldCopyWithData({if (id != null) #id: id, if (name != null) #name: name}),
  );
  @override
  PostFeedCommentsUserDocument $make(CopyWithData data) =>
      PostFeedCommentsUserDocument(
        id: data.get(#id, or: $value.id),
        name: data.get(#name, or: $value.name),
      );

  @override
  PostFeedCommentsUserDocumentCopyWith<$R2, PostFeedCommentsUserDocument, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _PostFeedCommentsUserDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

