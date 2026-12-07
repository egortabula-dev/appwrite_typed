// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'comment_create_payload.dart';

class CommentCreatePayloadMapper extends ClassMapperBase<CommentCreatePayload> {
  CommentCreatePayloadMapper._();

  static CommentCreatePayloadMapper? _instance;
  static CommentCreatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CommentCreatePayloadMapper._());
      MapperContainer.globals.useAll([OptionMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'CommentCreatePayload';

  static String _$text(CommentCreatePayload v) => v.text;
  static const Field<CommentCreatePayload, String> _f$text = Field(
    'text',
    _$text,
  );
  static Option<int> _$rating(CommentCreatePayload v) => v.rating;
  static const Field<CommentCreatePayload, Option<int>> _f$rating = Field(
    'rating',
    _$rating,
    opt: true,
    def: const Option.none(),
  );
  static Option<PostId> _$post(CommentCreatePayload v) => v.post;
  static const Field<CommentCreatePayload, Option<PostId>> _f$post = Field(
    'post',
    _$post,
    opt: true,
    def: const Option.none(),
  );
  static Option<AuthorId> _$user(CommentCreatePayload v) => v.user;
  static const Field<CommentCreatePayload, Option<AuthorId>> _f$user = Field(
    'user',
    _$user,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<CommentCreatePayload> fields = const {
    #text: _f$text,
    #rating: _f$rating,
    #post: _f$post,
    #user: _f$user,
  };

  @override
  final MappingHook hook = const OptionHook();
  static CommentCreatePayload _instantiate(DecodingData data) {
    return CommentCreatePayload(
      text: data.dec(_f$text),
      rating: data.dec(_f$rating),
      post: data.dec(_f$post),
      user: data.dec(_f$user),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin CommentCreatePayloadMappable {
  String toJson() {
    return CommentCreatePayloadMapper.ensureInitialized()
        .encodeJson<CommentCreatePayload>(this as CommentCreatePayload);
  }

  Map<String, dynamic> toMap() {
    return CommentCreatePayloadMapper.ensureInitialized()
        .encodeMap<CommentCreatePayload>(this as CommentCreatePayload);
  }

  CommentCreatePayloadCopyWith<
    CommentCreatePayload,
    CommentCreatePayload,
    CommentCreatePayload
  >
  get copyWith =>
      _CommentCreatePayloadCopyWithImpl<
        CommentCreatePayload,
        CommentCreatePayload
      >(this as CommentCreatePayload, $identity, $identity);
  @override
  String toString() {
    return CommentCreatePayloadMapper.ensureInitialized().stringifyValue(
      this as CommentCreatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return CommentCreatePayloadMapper.ensureInitialized().equalsValue(
      this as CommentCreatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return CommentCreatePayloadMapper.ensureInitialized().hashValue(
      this as CommentCreatePayload,
    );
  }
}

extension CommentCreatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, CommentCreatePayload, $Out> {
  CommentCreatePayloadCopyWith<$R, CommentCreatePayload, $Out>
  get $asCommentCreatePayload => $base.as(
    (v, t, t2) => _CommentCreatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class CommentCreatePayloadCopyWith<
  $R,
  $In extends CommentCreatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    String? text,
    Option<int>? rating,
    Option<PostId>? post,
    Option<AuthorId>? user,
  });
  CommentCreatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _CommentCreatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, CommentCreatePayload, $Out>
    implements CommentCreatePayloadCopyWith<$R, CommentCreatePayload, $Out> {
  _CommentCreatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<CommentCreatePayload> $mapper =
      CommentCreatePayloadMapper.ensureInitialized();
  @override
  $R call({
    String? text,
    Option<int>? rating,
    Option<PostId>? post,
    Option<AuthorId>? user,
  }) => $apply(
    FieldCopyWithData({
      if (text != null) #text: text,
      if (rating != null) #rating: rating,
      if (post != null) #post: post,
      if (user != null) #user: user,
    }),
  );
  @override
  CommentCreatePayload $make(CopyWithData data) => CommentCreatePayload(
    text: data.get(#text, or: $value.text),
    rating: data.get(#rating, or: $value.rating),
    post: data.get(#post, or: $value.post),
    user: data.get(#user, or: $value.user),
  );

  @override
  CommentCreatePayloadCopyWith<$R2, CommentCreatePayload, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _CommentCreatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

