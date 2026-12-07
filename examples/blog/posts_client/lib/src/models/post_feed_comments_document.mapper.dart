// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_feed_comments_document.dart';

class PostFeedCommentsDocumentMapper
    extends ClassMapperBase<PostFeedCommentsDocument> {
  PostFeedCommentsDocumentMapper._();

  static PostFeedCommentsDocumentMapper? _instance;
  static PostFeedCommentsDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = PostFeedCommentsDocumentMapper._(),
      );
      MapperContainer.globals.useAll([OptionMapper()]);
      PostFeedCommentsUserDocumentMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'PostFeedCommentsDocument';

  static CommentId _$id(PostFeedCommentsDocument v) => v.id;
  static const Field<PostFeedCommentsDocument, CommentId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static String _$text(PostFeedCommentsDocument v) => v.text;
  static const Field<PostFeedCommentsDocument, String> _f$text = Field(
    'text',
    _$text,
  );
  static Option<int> _$rating(PostFeedCommentsDocument v) => v.rating;
  static const Field<PostFeedCommentsDocument, Option<int>> _f$rating = Field(
    'rating',
    _$rating,
    opt: true,
    def: const Option.none(),
  );
  static Option<PostFeedCommentsUserDocument> _$user(
    PostFeedCommentsDocument v,
  ) => v.user;
  static const Field<
    PostFeedCommentsDocument,
    Option<PostFeedCommentsUserDocument>
  >
  _f$user = Field('user', _$user, opt: true, def: const Option.none());

  @override
  final MappableFields<PostFeedCommentsDocument> fields = const {
    #id: _f$id,
    #text: _f$text,
    #rating: _f$rating,
    #user: _f$user,
  };

  @override
  final MappingHook hook = const OptionHook();
  static PostFeedCommentsDocument _instantiate(DecodingData data) {
    return PostFeedCommentsDocument(
      id: data.dec(_f$id),
      text: data.dec(_f$text),
      rating: data.dec(_f$rating),
      user: data.dec(_f$user),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostFeedCommentsDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostFeedCommentsDocument>(map);
  }

  static PostFeedCommentsDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostFeedCommentsDocument>(json);
  }
}

mixin PostFeedCommentsDocumentMappable {
  String toJson() {
    return PostFeedCommentsDocumentMapper.ensureInitialized()
        .encodeJson<PostFeedCommentsDocument>(this as PostFeedCommentsDocument);
  }

  Map<String, dynamic> toMap() {
    return PostFeedCommentsDocumentMapper.ensureInitialized()
        .encodeMap<PostFeedCommentsDocument>(this as PostFeedCommentsDocument);
  }

  PostFeedCommentsDocumentCopyWith<
    PostFeedCommentsDocument,
    PostFeedCommentsDocument,
    PostFeedCommentsDocument
  >
  get copyWith =>
      _PostFeedCommentsDocumentCopyWithImpl<
        PostFeedCommentsDocument,
        PostFeedCommentsDocument
      >(this as PostFeedCommentsDocument, $identity, $identity);
  @override
  String toString() {
    return PostFeedCommentsDocumentMapper.ensureInitialized().stringifyValue(
      this as PostFeedCommentsDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostFeedCommentsDocumentMapper.ensureInitialized().equalsValue(
      this as PostFeedCommentsDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostFeedCommentsDocumentMapper.ensureInitialized().hashValue(
      this as PostFeedCommentsDocument,
    );
  }
}

extension PostFeedCommentsDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostFeedCommentsDocument, $Out> {
  PostFeedCommentsDocumentCopyWith<$R, PostFeedCommentsDocument, $Out>
  get $asPostFeedCommentsDocument => $base.as(
    (v, t, t2) => _PostFeedCommentsDocumentCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PostFeedCommentsDocumentCopyWith<
  $R,
  $In extends PostFeedCommentsDocument,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    CommentId? id,
    String? text,
    Option<int>? rating,
    Option<PostFeedCommentsUserDocument>? user,
  });
  PostFeedCommentsDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostFeedCommentsDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostFeedCommentsDocument, $Out>
    implements
        PostFeedCommentsDocumentCopyWith<$R, PostFeedCommentsDocument, $Out> {
  _PostFeedCommentsDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostFeedCommentsDocument> $mapper =
      PostFeedCommentsDocumentMapper.ensureInitialized();
  @override
  $R call({
    CommentId? id,
    String? text,
    Option<int>? rating,
    Option<PostFeedCommentsUserDocument>? user,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (text != null) #text: text,
      if (rating != null) #rating: rating,
      if (user != null) #user: user,
    }),
  );
  @override
  PostFeedCommentsDocument $make(CopyWithData data) => PostFeedCommentsDocument(
    id: data.get(#id, or: $value.id),
    text: data.get(#text, or: $value.text),
    rating: data.get(#rating, or: $value.rating),
    user: data.get(#user, or: $value.user),
  );

  @override
  PostFeedCommentsDocumentCopyWith<$R2, PostFeedCommentsDocument, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _PostFeedCommentsDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

