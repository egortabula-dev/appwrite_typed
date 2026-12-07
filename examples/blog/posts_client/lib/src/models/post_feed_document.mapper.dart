// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_feed_document.dart';

class PostFeedDocumentMapper extends ClassMapperBase<PostFeedDocument> {
  PostFeedDocumentMapper._();

  static PostFeedDocumentMapper? _instance;
  static PostFeedDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostFeedDocumentMapper._());
      MapperContainer.globals.useAll([OptionMapper()]);
      PostFeedUserDocumentMapper.ensureInitialized();
      PostFeedCommentsDocumentMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'PostFeedDocument';

  static PostId _$id(PostFeedDocument v) => v.id;
  static const Field<PostFeedDocument, PostId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(PostFeedDocument v) => v.createdAt;
  static const Field<PostFeedDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(PostFeedDocument v) => v.updatedAt;
  static const Field<PostFeedDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$title(PostFeedDocument v) => v.title;
  static const Field<PostFeedDocument, String> _f$title = Field(
    'title',
    _$title,
  );
  static Option<PostFeedUserDocument> _$user(PostFeedDocument v) => v.user;
  static const Field<PostFeedDocument, Option<PostFeedUserDocument>> _f$user =
      Field('user', _$user, opt: true, def: const Option.none());
  static List<PostFeedCommentsDocument> _$comments(PostFeedDocument v) =>
      v.comments;
  static const Field<PostFeedDocument, List<PostFeedCommentsDocument>>
  _f$comments = Field('comments', _$comments, opt: true, def: const []);

  @override
  final MappableFields<PostFeedDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #title: _f$title,
    #user: _f$user,
    #comments: _f$comments,
  };

  @override
  final MappingHook hook = const OptionHook();
  static PostFeedDocument _instantiate(DecodingData data) {
    return PostFeedDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      title: data.dec(_f$title),
      user: data.dec(_f$user),
      comments: data.dec(_f$comments),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostFeedDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostFeedDocument>(map);
  }

  static PostFeedDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostFeedDocument>(json);
  }
}

mixin PostFeedDocumentMappable {
  String toJson() {
    return PostFeedDocumentMapper.ensureInitialized()
        .encodeJson<PostFeedDocument>(this as PostFeedDocument);
  }

  Map<String, dynamic> toMap() {
    return PostFeedDocumentMapper.ensureInitialized()
        .encodeMap<PostFeedDocument>(this as PostFeedDocument);
  }

  PostFeedDocumentCopyWith<PostFeedDocument, PostFeedDocument, PostFeedDocument>
  get copyWith =>
      _PostFeedDocumentCopyWithImpl<PostFeedDocument, PostFeedDocument>(
        this as PostFeedDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PostFeedDocumentMapper.ensureInitialized().stringifyValue(
      this as PostFeedDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostFeedDocumentMapper.ensureInitialized().equalsValue(
      this as PostFeedDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostFeedDocumentMapper.ensureInitialized().hashValue(
      this as PostFeedDocument,
    );
  }
}

extension PostFeedDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostFeedDocument, $Out> {
  PostFeedDocumentCopyWith<$R, PostFeedDocument, $Out>
  get $asPostFeedDocument =>
      $base.as((v, t, t2) => _PostFeedDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class PostFeedDocumentCopyWith<$R, $In extends PostFeedDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<
    $R,
    PostFeedCommentsDocument,
    PostFeedCommentsDocumentCopyWith<
      $R,
      PostFeedCommentsDocument,
      PostFeedCommentsDocument
    >
  >
  get comments;
  $R call({
    PostId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    Option<PostFeedUserDocument>? user,
    List<PostFeedCommentsDocument>? comments,
  });
  PostFeedDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostFeedDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostFeedDocument, $Out>
    implements PostFeedDocumentCopyWith<$R, PostFeedDocument, $Out> {
  _PostFeedDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostFeedDocument> $mapper =
      PostFeedDocumentMapper.ensureInitialized();
  @override
  ListCopyWith<
    $R,
    PostFeedCommentsDocument,
    PostFeedCommentsDocumentCopyWith<
      $R,
      PostFeedCommentsDocument,
      PostFeedCommentsDocument
    >
  >
  get comments => ListCopyWith(
    $value.comments,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(comments: v),
  );
  @override
  $R call({
    PostId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    Option<PostFeedUserDocument>? user,
    List<PostFeedCommentsDocument>? comments,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (title != null) #title: title,
      if (user != null) #user: user,
      if (comments != null) #comments: comments,
    }),
  );
  @override
  PostFeedDocument $make(CopyWithData data) => PostFeedDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    title: data.get(#title, or: $value.title),
    user: data.get(#user, or: $value.user),
    comments: data.get(#comments, or: $value.comments),
  );

  @override
  PostFeedDocumentCopyWith<$R2, PostFeedDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PostFeedDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

