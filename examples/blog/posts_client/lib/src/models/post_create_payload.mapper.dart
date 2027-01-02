// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_create_payload.dart';

class PostCreatePayloadMapper extends ClassMapperBase<PostCreatePayload> {
  PostCreatePayloadMapper._();

  static PostCreatePayloadMapper? _instance;
  static PostCreatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostCreatePayloadMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        ServerEnumMapper<PostType>(PostType.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'PostCreatePayload';

  static String _$title(PostCreatePayload v) => v.title;
  static const Field<PostCreatePayload, String> _f$title = Field(
    'title',
    _$title,
  );
  static int _$views(PostCreatePayload v) => v.views;
  static const Field<PostCreatePayload, int> _f$views = Field('views', _$views);
  static int _$likes(PostCreatePayload v) => v.likes;
  static const Field<PostCreatePayload, int> _f$likes = Field('likes', _$likes);
  static PostType _$type(PostCreatePayload v) => v.type;
  static const Field<PostCreatePayload, PostType> _f$type = Field(
    'type',
    _$type,
  );
  static Option<String> _$body(PostCreatePayload v) => v.body;
  static const Field<PostCreatePayload, Option<String>> _f$body = Field(
    'body',
    _$body,
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$videoId(PostCreatePayload v) => v.videoId;
  static const Field<PostCreatePayload, Option<String>> _f$videoId = Field(
    'videoId',
    _$videoId,
    opt: true,
    def: const Option.none(),
  );
  static Option<PostImageId> _$imageId(PostCreatePayload v) => v.imageId;
  static const Field<PostCreatePayload, Option<PostImageId>> _f$imageId = Field(
    'imageId',
    _$imageId,
    opt: true,
    def: const Option.none(),
  );
  static Option<AuthorId> _$user(PostCreatePayload v) => v.user;
  static const Field<PostCreatePayload, Option<AuthorId>> _f$user = Field(
    'user',
    _$user,
    opt: true,
    def: const Option.none(),
  );
  static List<String> _$tags(PostCreatePayload v) => v.tags;
  static const Field<PostCreatePayload, List<String>> _f$tags = Field(
    'tags',
    _$tags,
    opt: true,
    def: const [],
  );
  static List<int> _$scores(PostCreatePayload v) => v.scores;
  static const Field<PostCreatePayload, List<int>> _f$scores = Field(
    'scores',
    _$scores,
    opt: true,
    def: const [],
  );
  static Option<bool> _$isPinned(PostCreatePayload v) => v.isPinned;
  static const Field<PostCreatePayload, Option<bool>> _f$isPinned = Field(
    'isPinned',
    _$isPinned,
    opt: true,
    def: const Option.none(),
  );
  static Option<DateTime> _$publishedAt(PostCreatePayload v) => v.publishedAt;
  static const Field<PostCreatePayload, Option<DateTime>> _f$publishedAt =
      Field('publishedAt', _$publishedAt, opt: true, def: const Option.none());
  static Option<double> _$rating(PostCreatePayload v) => v.rating;
  static const Field<PostCreatePayload, Option<double>> _f$rating = Field(
    'rating',
    _$rating,
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$subtitle(PostCreatePayload v) => v.subtitle;
  static const Field<PostCreatePayload, Option<String>> _f$subtitle = Field(
    'subtitle',
    _$subtitle,
    opt: true,
    def: const Option.none(),
  );
  static List<CommentId> _$comments(PostCreatePayload v) => v.comments;
  static const Field<PostCreatePayload, List<CommentId>> _f$comments = Field(
    'comments',
    _$comments,
    opt: true,
    def: const [],
  );
  static List<CommentDraft> _$newComments(PostCreatePayload v) => v.newComments;
  static const Field<PostCreatePayload, List<CommentDraft>> _f$newComments =
      Field(
        'newComments',
        _$newComments,
        opt: true,
        def: const [],
        hook: NotAColumnHook(),
      );

  @override
  final MappableFields<PostCreatePayload> fields = const {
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
    #comments: _f$comments,
    #newComments: _f$newComments,
  };

  @override
  final MappingHook hook = const OptionHook();
  static PostCreatePayload _instantiate(DecodingData data) {
    return PostCreatePayload(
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
      comments: data.dec(_f$comments),
      newComments: data.dec(_f$newComments),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin PostCreatePayloadMappable {
  String toJson() {
    return PostCreatePayloadMapper.ensureInitialized()
        .encodeJson<PostCreatePayload>(this as PostCreatePayload);
  }

  Map<String, dynamic> toMap() {
    return PostCreatePayloadMapper.ensureInitialized()
        .encodeMap<PostCreatePayload>(this as PostCreatePayload);
  }

  PostCreatePayloadCopyWith<
    PostCreatePayload,
    PostCreatePayload,
    PostCreatePayload
  >
  get copyWith =>
      _PostCreatePayloadCopyWithImpl<PostCreatePayload, PostCreatePayload>(
        this as PostCreatePayload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PostCreatePayloadMapper.ensureInitialized().stringifyValue(
      this as PostCreatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostCreatePayloadMapper.ensureInitialized().equalsValue(
      this as PostCreatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return PostCreatePayloadMapper.ensureInitialized().hashValue(
      this as PostCreatePayload,
    );
  }
}

extension PostCreatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostCreatePayload, $Out> {
  PostCreatePayloadCopyWith<$R, PostCreatePayload, $Out>
  get $asPostCreatePayload => $base.as(
    (v, t, t2) => _PostCreatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PostCreatePayloadCopyWith<
  $R,
  $In extends PostCreatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get tags;
  ListCopyWith<$R, int, ObjectCopyWith<$R, int, int>> get scores;
  ListCopyWith<$R, CommentId, ObjectCopyWith<$R, CommentId, CommentId>>
  get comments;
  ListCopyWith<$R, CommentDraft, ObjectCopyWith<$R, CommentDraft, CommentDraft>>
  get newComments;
  $R call({
    String? title,
    int? views,
    int? likes,
    PostType? type,
    Option<String>? body,
    Option<String>? videoId,
    Option<PostImageId>? imageId,
    Option<AuthorId>? user,
    List<String>? tags,
    List<int>? scores,
    Option<bool>? isPinned,
    Option<DateTime>? publishedAt,
    Option<double>? rating,
    Option<String>? subtitle,
    List<CommentId>? comments,
    List<CommentDraft>? newComments,
  });
  PostCreatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostCreatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostCreatePayload, $Out>
    implements PostCreatePayloadCopyWith<$R, PostCreatePayload, $Out> {
  _PostCreatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostCreatePayload> $mapper =
      PostCreatePayloadMapper.ensureInitialized();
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
  ListCopyWith<$R, CommentId, ObjectCopyWith<$R, CommentId, CommentId>>
  get comments => ListCopyWith(
    $value.comments,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(comments: v),
  );
  @override
  ListCopyWith<$R, CommentDraft, ObjectCopyWith<$R, CommentDraft, CommentDraft>>
  get newComments => ListCopyWith(
    $value.newComments,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(newComments: v),
  );
  @override
  $R call({
    String? title,
    int? views,
    int? likes,
    PostType? type,
    Option<String>? body,
    Option<String>? videoId,
    Option<PostImageId>? imageId,
    Option<AuthorId>? user,
    List<String>? tags,
    List<int>? scores,
    Option<bool>? isPinned,
    Option<DateTime>? publishedAt,
    Option<double>? rating,
    Option<String>? subtitle,
    List<CommentId>? comments,
    List<CommentDraft>? newComments,
  }) => $apply(
    FieldCopyWithData({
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
      if (comments != null) #comments: comments,
      if (newComments != null) #newComments: newComments,
    }),
  );
  @override
  PostCreatePayload $make(CopyWithData data) => PostCreatePayload(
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
    comments: data.get(#comments, or: $value.comments),
    newComments: data.get(#newComments, or: $value.newComments),
  );

  @override
  PostCreatePayloadCopyWith<$R2, PostCreatePayload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PostCreatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

