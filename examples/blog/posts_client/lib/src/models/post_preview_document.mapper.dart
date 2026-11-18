// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_preview_document.dart';

class PostPreviewDocumentMapper extends ClassMapperBase<PostPreviewDocument> {
  PostPreviewDocumentMapper._();

  static PostPreviewDocumentMapper? _instance;
  static PostPreviewDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostPreviewDocumentMapper._());
      MapperContainer.globals.useAll([OptionMapper()]);
      PostPreviewUserDocumentMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'PostPreviewDocument';

  static PostId _$id(PostPreviewDocument v) => v.id;
  static const Field<PostPreviewDocument, PostId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(PostPreviewDocument v) => v.createdAt;
  static const Field<PostPreviewDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(PostPreviewDocument v) => v.updatedAt;
  static const Field<PostPreviewDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$title(PostPreviewDocument v) => v.title;
  static const Field<PostPreviewDocument, String> _f$title = Field(
    'title',
    _$title,
  );
  static int _$views(PostPreviewDocument v) => v.views;
  static const Field<PostPreviewDocument, int> _f$views = Field(
    'views',
    _$views,
  );
  static int _$likes(PostPreviewDocument v) => v.likes;
  static const Field<PostPreviewDocument, int> _f$likes = Field(
    'likes',
    _$likes,
  );
  static Option<PostPreviewUserDocument> _$user(PostPreviewDocument v) =>
      v.user;
  static const Field<PostPreviewDocument, Option<PostPreviewUserDocument>>
  _f$user = Field('user', _$user, opt: true, def: const Option.none());

  @override
  final MappableFields<PostPreviewDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #title: _f$title,
    #views: _f$views,
    #likes: _f$likes,
    #user: _f$user,
  };

  @override
  final MappingHook hook = const OptionHook();
  static PostPreviewDocument _instantiate(DecodingData data) {
    return PostPreviewDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      title: data.dec(_f$title),
      views: data.dec(_f$views),
      likes: data.dec(_f$likes),
      user: data.dec(_f$user),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostPreviewDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostPreviewDocument>(map);
  }

  static PostPreviewDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostPreviewDocument>(json);
  }
}

mixin PostPreviewDocumentMappable {
  String toJson() {
    return PostPreviewDocumentMapper.ensureInitialized()
        .encodeJson<PostPreviewDocument>(this as PostPreviewDocument);
  }

  Map<String, dynamic> toMap() {
    return PostPreviewDocumentMapper.ensureInitialized()
        .encodeMap<PostPreviewDocument>(this as PostPreviewDocument);
  }

  PostPreviewDocumentCopyWith<
    PostPreviewDocument,
    PostPreviewDocument,
    PostPreviewDocument
  >
  get copyWith =>
      _PostPreviewDocumentCopyWithImpl<
        PostPreviewDocument,
        PostPreviewDocument
      >(this as PostPreviewDocument, $identity, $identity);
  @override
  String toString() {
    return PostPreviewDocumentMapper.ensureInitialized().stringifyValue(
      this as PostPreviewDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostPreviewDocumentMapper.ensureInitialized().equalsValue(
      this as PostPreviewDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostPreviewDocumentMapper.ensureInitialized().hashValue(
      this as PostPreviewDocument,
    );
  }
}

extension PostPreviewDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostPreviewDocument, $Out> {
  PostPreviewDocumentCopyWith<$R, PostPreviewDocument, $Out>
  get $asPostPreviewDocument => $base.as(
    (v, t, t2) => _PostPreviewDocumentCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PostPreviewDocumentCopyWith<
  $R,
  $In extends PostPreviewDocument,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    PostId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    int? views,
    int? likes,
    Option<PostPreviewUserDocument>? user,
  });
  PostPreviewDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostPreviewDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostPreviewDocument, $Out>
    implements PostPreviewDocumentCopyWith<$R, PostPreviewDocument, $Out> {
  _PostPreviewDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostPreviewDocument> $mapper =
      PostPreviewDocumentMapper.ensureInitialized();
  @override
  $R call({
    PostId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    int? views,
    int? likes,
    Option<PostPreviewUserDocument>? user,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (title != null) #title: title,
      if (views != null) #views: views,
      if (likes != null) #likes: likes,
      if (user != null) #user: user,
    }),
  );
  @override
  PostPreviewDocument $make(CopyWithData data) => PostPreviewDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    title: data.get(#title, or: $value.title),
    views: data.get(#views, or: $value.views),
    likes: data.get(#likes, or: $value.likes),
    user: data.get(#user, or: $value.user),
  );

  @override
  PostPreviewDocumentCopyWith<$R2, PostPreviewDocument, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _PostPreviewDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

