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
  static List<String> _$tags(PostDocument v) => v.tags;
  static const Field<PostDocument, List<String>> _f$tags = Field(
    'tags',
    _$tags,
    opt: true,
    def: const [],
  );
  static List<int> _$scores(PostDocument v) => v.scores;
  static const Field<PostDocument, List<int>> _f$scores = Field(
    'scores',
    _$scores,
    opt: true,
    def: const [],
  );
  static Option<bool> _$isPinned(PostDocument v) => v.isPinned;
  static const Field<PostDocument, Option<bool>> _f$isPinned = Field(
    'isPinned',
    _$isPinned,
    opt: true,
    def: const Option.none(),
  );
  static Option<DateTime> _$publishedAt(PostDocument v) => v.publishedAt;
  static const Field<PostDocument, Option<DateTime>> _f$publishedAt = Field(
    'publishedAt',
    _$publishedAt,
    opt: true,
    def: const Option.none(),
  );
  static Option<double> _$rating(PostDocument v) => v.rating;
  static const Field<PostDocument, Option<double>> _f$rating = Field(
    'rating',
    _$rating,
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$subtitle(PostDocument v) => v.subtitle;
  static const Field<PostDocument, Option<String>> _f$subtitle = Field(
    'subtitle',
    _$subtitle,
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
    #tags: _f$tags,
    #scores: _f$scores,
    #isPinned: _f$isPinned,
    #publishedAt: _f$publishedAt,
    #rating: _f$rating,
    #subtitle: _f$subtitle,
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
      tags: data.dec(_f$tags),
      scores: data.dec(_f$scores),
      isPinned: data.dec(_f$isPinned),
      publishedAt: data.dec(_f$publishedAt),
      rating: data.dec(_f$rating),
      subtitle: data.dec(_f$subtitle),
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
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get tags;
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get scores;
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
    List<String>? tags,
    List<int>? scores,
    Option<bool>? isPinned,
    Option<DateTime>? publishedAt,
    Option<double>? rating,
    Option<String>? subtitle,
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
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get tags =>
      ListCopyWith(
        $value.tags,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(tags: v),
      );
  @override
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get scores =>
      ListCopyWith(
        $value.scores,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(scores: v),
      );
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
    List<String>? tags,
    List<int>? scores,
    Option<bool>? isPinned,
    Option<DateTime>? publishedAt,
    Option<double>? rating,
    Option<String>? subtitle,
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
      if (tags != null) #tags: tags,
      if (scores != null) #scores: scores,
      if (isPinned != null) #isPinned: isPinned,
      if (publishedAt != null) #publishedAt: publishedAt,
      if (rating != null) #rating: rating,
      if (subtitle != null) #subtitle: subtitle,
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
    tags: data.get(#tags, or: $value.tags),
    scores: data.get(#scores, or: $value.scores),
    isPinned: data.get(#isPinned, or: $value.isPinned),
    publishedAt: data.get(#publishedAt, or: $value.publishedAt),
    rating: data.get(#rating, or: $value.rating),
    subtitle: data.get(#subtitle, or: $value.subtitle),
  );

  @override
  PostDocumentCopyWith<$R2, PostDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PostDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

