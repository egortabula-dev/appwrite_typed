// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_event_document.dart';

class PostEventDocumentMapper extends ClassMapperBase<PostEventDocument> {
  PostEventDocumentMapper._();

  static PostEventDocumentMapper? _instance;
  static PostEventDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostEventDocumentMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<PostType>(PostType.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'PostEventDocument';

  static PostId _$id(PostEventDocument v) => v.id;
  static const Field<PostEventDocument, PostId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(PostEventDocument v) => v.createdAt;
  static const Field<PostEventDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(PostEventDocument v) => v.updatedAt;
  static const Field<PostEventDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$title(PostEventDocument v) => v.title;
  static const Field<PostEventDocument, String> _f$title = Field(
    'title',
    _$title,
  );
  static int _$views(PostEventDocument v) => v.views;
  static const Field<PostEventDocument, int> _f$views = Field('views', _$views);
  static int _$likes(PostEventDocument v) => v.likes;
  static const Field<PostEventDocument, int> _f$likes = Field('likes', _$likes);
  static EnumValue<PostType> _$type(PostEventDocument v) => v.type;
  static const Field<PostEventDocument, EnumValue<PostType>> _f$type = Field(
    'type',
    _$type,
  );
  static Option<String> _$body(PostEventDocument v) => v.body;
  static const Field<PostEventDocument, Option<String>> _f$body = Field(
    'body',
    _$body,
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$videoId(PostEventDocument v) => v.videoId;
  static const Field<PostEventDocument, Option<String>> _f$videoId = Field(
    'videoId',
    _$videoId,
    opt: true,
    def: const Option.none(),
  );
  static Option<PostImageId> _$imageId(PostEventDocument v) => v.imageId;
  static const Field<PostEventDocument, Option<PostImageId>> _f$imageId = Field(
    'imageId',
    _$imageId,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<PostEventDocument> fields = const {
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
  };

  @override
  final MappingHook hook = const OptionHook();
  static PostEventDocument _instantiate(DecodingData data) {
    return PostEventDocument(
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
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostEventDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostEventDocument>(map);
  }

  static PostEventDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostEventDocument>(json);
  }
}

mixin PostEventDocumentMappable {
  String toJson() {
    return PostEventDocumentMapper.ensureInitialized()
        .encodeJson<PostEventDocument>(this as PostEventDocument);
  }

  Map<String, dynamic> toMap() {
    return PostEventDocumentMapper.ensureInitialized()
        .encodeMap<PostEventDocument>(this as PostEventDocument);
  }

  PostEventDocumentCopyWith<
    PostEventDocument,
    PostEventDocument,
    PostEventDocument
  >
  get copyWith =>
      _PostEventDocumentCopyWithImpl<PostEventDocument, PostEventDocument>(
        this as PostEventDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PostEventDocumentMapper.ensureInitialized().stringifyValue(
      this as PostEventDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostEventDocumentMapper.ensureInitialized().equalsValue(
      this as PostEventDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostEventDocumentMapper.ensureInitialized().hashValue(
      this as PostEventDocument,
    );
  }
}

extension PostEventDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostEventDocument, $Out> {
  PostEventDocumentCopyWith<$R, PostEventDocument, $Out>
  get $asPostEventDocument => $base.as(
    (v, t, t2) => _PostEventDocumentCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PostEventDocumentCopyWith<
  $R,
  $In extends PostEventDocument,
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
    EnumValue<PostType>? type,
    Option<String>? body,
    Option<String>? videoId,
    Option<PostImageId>? imageId,
  });
  PostEventDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostEventDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostEventDocument, $Out>
    implements PostEventDocumentCopyWith<$R, PostEventDocument, $Out> {
  _PostEventDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostEventDocument> $mapper =
      PostEventDocumentMapper.ensureInitialized();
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
    }),
  );
  @override
  PostEventDocument $make(CopyWithData data) => PostEventDocument(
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
  );

  @override
  PostEventDocumentCopyWith<$R2, PostEventDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PostEventDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

