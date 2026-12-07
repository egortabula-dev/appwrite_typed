// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_update_payload.dart';

class PostUpdatePayloadMapper extends ClassMapperBase<PostUpdatePayload> {
  PostUpdatePayloadMapper._();

  static PostUpdatePayloadMapper? _instance;
  static PostUpdatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostUpdatePayloadMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        ServerEnumMapper<PostType>(PostType.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'PostUpdatePayload';

  static Option<String> _$title(PostUpdatePayload v) => v.title;
  static const Field<PostUpdatePayload, Option<String>> _f$title = Field(
    'title',
    _$title,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<String>> _$body(PostUpdatePayload v) => v.body;
  static const Field<PostUpdatePayload, Option<Option<String>>> _f$body = Field(
    'body',
    _$body,
    opt: true,
    def: const Option.none(),
  );
  static Option<int> _$views(PostUpdatePayload v) => v.views;
  static const Field<PostUpdatePayload, Option<int>> _f$views = Field(
    'views',
    _$views,
    opt: true,
    def: const Option.none(),
  );
  static Option<int> _$likes(PostUpdatePayload v) => v.likes;
  static const Field<PostUpdatePayload, Option<int>> _f$likes = Field(
    'likes',
    _$likes,
    opt: true,
    def: const Option.none(),
  );
  static Option<PostType> _$type(PostUpdatePayload v) => v.type;
  static const Field<PostUpdatePayload, Option<PostType>> _f$type = Field(
    'type',
    _$type,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<String>> _$videoId(PostUpdatePayload v) => v.videoId;
  static const Field<PostUpdatePayload, Option<Option<String>>> _f$videoId =
      Field('videoId', _$videoId, opt: true, def: const Option.none());
  static Option<Option<PostImageId>> _$imageId(PostUpdatePayload v) =>
      v.imageId;
  static const Field<PostUpdatePayload, Option<Option<PostImageId>>>
  _f$imageId = Field('imageId', _$imageId, opt: true, def: const Option.none());
  static Option<Option<AuthorId>> _$user(PostUpdatePayload v) => v.user;
  static const Field<PostUpdatePayload, Option<Option<AuthorId>>> _f$user =
      Field('user', _$user, opt: true, def: const Option.none());
  static Option<List<String>> _$tags(PostUpdatePayload v) => v.tags;
  static const Field<PostUpdatePayload, Option<List<String>>> _f$tags = Field(
    'tags',
    _$tags,
    opt: true,
    def: const Option.none(),
  );
  static Option<List<int>> _$scores(PostUpdatePayload v) => v.scores;
  static const Field<PostUpdatePayload, Option<List<int>>> _f$scores = Field(
    'scores',
    _$scores,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<bool>> _$isPinned(PostUpdatePayload v) => v.isPinned;
  static const Field<PostUpdatePayload, Option<Option<bool>>> _f$isPinned =
      Field('isPinned', _$isPinned, opt: true, def: const Option.none());
  static Option<Option<DateTime>> _$publishedAt(PostUpdatePayload v) =>
      v.publishedAt;
  static const Field<PostUpdatePayload, Option<Option<DateTime>>>
  _f$publishedAt = Field(
    'publishedAt',
    _$publishedAt,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<double>> _$rating(PostUpdatePayload v) => v.rating;
  static const Field<PostUpdatePayload, Option<Option<double>>> _f$rating =
      Field('rating', _$rating, opt: true, def: const Option.none());
  static Option<Option<String>> _$subtitle(PostUpdatePayload v) => v.subtitle;
  static const Field<PostUpdatePayload, Option<Option<String>>> _f$subtitle =
      Field('subtitle', _$subtitle, opt: true, def: const Option.none());
  static Option<List<CommentId>> _$comments(PostUpdatePayload v) => v.comments;
  static const Field<PostUpdatePayload, Option<List<CommentId>>> _f$comments =
      Field('comments', _$comments, opt: true, def: const Option.none());

  @override
  final MappableFields<PostUpdatePayload> fields = const {
    #title: _f$title,
    #body: _f$body,
    #views: _f$views,
    #likes: _f$likes,
    #type: _f$type,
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
  };

  @override
  final MappingHook hook = const OptionHook();
  static PostUpdatePayload _instantiate(DecodingData data) {
    return PostUpdatePayload(
      title: data.dec(_f$title),
      body: data.dec(_f$body),
      views: data.dec(_f$views),
      likes: data.dec(_f$likes),
      type: data.dec(_f$type),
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
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin PostUpdatePayloadMappable {
  String toJson() {
    return PostUpdatePayloadMapper.ensureInitialized()
        .encodeJson<PostUpdatePayload>(this as PostUpdatePayload);
  }

  Map<String, dynamic> toMap() {
    return PostUpdatePayloadMapper.ensureInitialized()
        .encodeMap<PostUpdatePayload>(this as PostUpdatePayload);
  }

  PostUpdatePayloadCopyWith<
    PostUpdatePayload,
    PostUpdatePayload,
    PostUpdatePayload
  >
  get copyWith =>
      _PostUpdatePayloadCopyWithImpl<PostUpdatePayload, PostUpdatePayload>(
        this as PostUpdatePayload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PostUpdatePayloadMapper.ensureInitialized().stringifyValue(
      this as PostUpdatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostUpdatePayloadMapper.ensureInitialized().equalsValue(
      this as PostUpdatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return PostUpdatePayloadMapper.ensureInitialized().hashValue(
      this as PostUpdatePayload,
    );
  }
}

extension PostUpdatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostUpdatePayload, $Out> {
  PostUpdatePayloadCopyWith<$R, PostUpdatePayload, $Out>
  get $asPostUpdatePayload => $base.as(
    (v, t, t2) => _PostUpdatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PostUpdatePayloadCopyWith<
  $R,
  $In extends PostUpdatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    Option<String>? title,
    Option<Option<String>>? body,
    Option<int>? views,
    Option<int>? likes,
    Option<PostType>? type,
    Option<Option<String>>? videoId,
    Option<Option<PostImageId>>? imageId,
    Option<Option<AuthorId>>? user,
    Option<List<String>>? tags,
    Option<List<int>>? scores,
    Option<Option<bool>>? isPinned,
    Option<Option<DateTime>>? publishedAt,
    Option<Option<double>>? rating,
    Option<Option<String>>? subtitle,
    Option<List<CommentId>>? comments,
  });
  PostUpdatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostUpdatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostUpdatePayload, $Out>
    implements PostUpdatePayloadCopyWith<$R, PostUpdatePayload, $Out> {
  _PostUpdatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostUpdatePayload> $mapper =
      PostUpdatePayloadMapper.ensureInitialized();
  @override
  $R call({
    Option<String>? title,
    Option<Option<String>>? body,
    Option<int>? views,
    Option<int>? likes,
    Option<PostType>? type,
    Option<Option<String>>? videoId,
    Option<Option<PostImageId>>? imageId,
    Option<Option<AuthorId>>? user,
    Option<List<String>>? tags,
    Option<List<int>>? scores,
    Option<Option<bool>>? isPinned,
    Option<Option<DateTime>>? publishedAt,
    Option<Option<double>>? rating,
    Option<Option<String>>? subtitle,
    Option<List<CommentId>>? comments,
  }) => $apply(
    FieldCopyWithData({
      if (title != null) #title: title,
      if (body != null) #body: body,
      if (views != null) #views: views,
      if (likes != null) #likes: likes,
      if (type != null) #type: type,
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
    }),
  );
  @override
  PostUpdatePayload $make(CopyWithData data) => PostUpdatePayload(
    title: data.get(#title, or: $value.title),
    body: data.get(#body, or: $value.body),
    views: data.get(#views, or: $value.views),
    likes: data.get(#likes, or: $value.likes),
    type: data.get(#type, or: $value.type),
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
  );

  @override
  PostUpdatePayloadCopyWith<$R2, PostUpdatePayload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PostUpdatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

