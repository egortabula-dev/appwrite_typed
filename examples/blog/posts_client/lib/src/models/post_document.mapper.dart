// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_document.dart';

class PostDocumentMapper extends ClassMapperBase<PostDocument> {
  PostDocumentMapper._();

  static PostDocumentMapper? _instance;
  static PostDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostDocumentMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<PostType>(PostType.values),
      ]);
      PostUserDocumentMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'PostDocument';

  static PostId _$id(PostDocument v) => v.id;
  static const Field<PostDocument, PostId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(PostDocument v) => v.createdAt;
  static const Field<PostDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(PostDocument v) => v.updatedAt;
  static const Field<PostDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$title(PostDocument v) => v.title;
  static const Field<PostDocument, String> _f$title = Field('title', _$title);
  static int _$views(PostDocument v) => v.views;
  static const Field<PostDocument, int> _f$views = Field('views', _$views);
  static int _$likes(PostDocument v) => v.likes;
  static const Field<PostDocument, int> _f$likes = Field('likes', _$likes);
  static EnumValue<PostType> _$type(PostDocument v) => v.type;
  static const Field<PostDocument, EnumValue<PostType>> _f$type = Field(
    'type',
    _$type,
  );
  static Option<String> _$body(PostDocument v) => v.body;
  static const Field<PostDocument, Option<String>> _f$body = Field(
    'body',
    _$body,
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$videoId(PostDocument v) => v.videoId;
  static const Field<PostDocument, Option<String>> _f$videoId = Field(
    'videoId',
    _$videoId,
    opt: true,
    def: const Option.none(),
  );
  static Option<PostImageId> _$imageId(PostDocument v) => v.imageId;
  static const Field<PostDocument, Option<PostImageId>> _f$imageId = Field(
    'imageId',
    _$imageId,
    opt: true,
    def: const Option.none(),
  );
  static Option<PostUserDocument> _$user(PostDocument v) => v.user;
  static const Field<PostDocument, Option<PostUserDocument>> _f$user = Field(
    'user',
    _$user,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<PostDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #title: _f$title,
    #views: _f$views,
    #likes: _f$likes,
    #type: _f$type,
    #body: _f$body,
    #videoId: _f$videoId,
    #imageId: _f$imageId,
    #user: _f$user,
  };

  @override
  final MappingHook hook = const OptionHook();
  static PostDocument _instantiate(DecodingData data) {
    return PostDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      title: data.dec(_f$title),
      views: data.dec(_f$views),
      likes: data.dec(_f$likes),
      type: data.dec(_f$type),
      body: data.dec(_f$body),
      videoId: data.dec(_f$videoId),
      imageId: data.dec(_f$imageId),
      user: data.dec(_f$user),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostDocument>(map);
  }

  static PostDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostDocument>(json);
  }
}

mixin PostDocumentMappable {
  String toJson() {
    return PostDocumentMapper.ensureInitialized().encodeJson<PostDocument>(
      this as PostDocument,
    );
  }

  Map<String, dynamic> toMap() {
    return PostDocumentMapper.ensureInitialized().encodeMap<PostDocument>(
      this as PostDocument,
    );
  }

  PostDocumentCopyWith<PostDocument, PostDocument, PostDocument> get copyWith =>
      _PostDocumentCopyWithImpl<PostDocument, PostDocument>(
        this as PostDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PostDocumentMapper.ensureInitialized().stringifyValue(
      this as PostDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostDocumentMapper.ensureInitialized().equalsValue(
      this as PostDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostDocumentMapper.ensureInitialized().hashValue(
      this as PostDocument,
    );
  }
}

extension PostDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostDocument, $Out> {
  PostDocumentCopyWith<$R, PostDocument, $Out> get $asPostDocument =>
      $base.as((v, t, t2) => _PostDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class PostDocumentCopyWith<$R, $In extends PostDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    PostId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    int? views,
    int? likes,
    EnumValue<PostType>? type,
    Option<String>? body,
    Option<String>? videoId,
    Option<PostImageId>? imageId,
    Option<PostUserDocument>? user,
  });
  PostDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _PostDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostDocument, $Out>
    implements PostDocumentCopyWith<$R, PostDocument, $Out> {
  _PostDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostDocument> $mapper =
      PostDocumentMapper.ensureInitialized();
  @override
  $R call({
    PostId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? title,
    int? views,
    int? likes,
    EnumValue<PostType>? type,
    Option<String>? body,
    Option<String>? videoId,
    Option<PostImageId>? imageId,
    Option<PostUserDocument>? user,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (title != null) #title: title,
      if (views != null) #views: views,
      if (likes != null) #likes: likes,
      if (type != null) #type: type,
      if (body != null) #body: body,
      if (videoId != null) #videoId: videoId,
      if (imageId != null) #imageId: imageId,
      if (user != null) #user: user,
    }),
  );
  @override
  PostDocument $make(CopyWithData data) => PostDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    title: data.get(#title, or: $value.title),
    views: data.get(#views, or: $value.views),
    likes: data.get(#likes, or: $value.likes),
    type: data.get(#type, or: $value.type),
    body: data.get(#body, or: $value.body),
    videoId: data.get(#videoId, or: $value.videoId),
    imageId: data.get(#imageId, or: $value.imageId),
    user: data.get(#user, or: $value.user),
  );

  @override
  PostDocumentCopyWith<$R2, PostDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PostDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

