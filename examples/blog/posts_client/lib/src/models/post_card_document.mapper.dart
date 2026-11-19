// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_card_document.dart';

class PostCardDocumentMapper extends ClassMapperBase<PostCardDocument> {
  PostCardDocumentMapper._();

  static PostCardDocumentMapper? _instance;
  static PostCardDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostCardDocumentMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<PostType>(PostType.values),
      ]);
      PostCardUserDocumentMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'PostCardDocument';

  static PostId _$id(PostCardDocument v) => v.id;
  static const Field<PostCardDocument, PostId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(PostCardDocument v) => v.createdAt;
  static const Field<PostCardDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(PostCardDocument v) => v.updatedAt;
  static const Field<PostCardDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$title(PostCardDocument v) => v.title;
  static const Field<PostCardDocument, String> _f$title = Field(
    'title',
    _$title,
  );
  static int _$views(PostCardDocument v) => v.views;
  static const Field<PostCardDocument, int> _f$views = Field('views', _$views);
  static int _$likes(PostCardDocument v) => v.likes;
  static const Field<PostCardDocument, int> _f$likes = Field('likes', _$likes);
  static EnumValue<PostType> _$type(PostCardDocument v) => v.type;
  static const Field<PostCardDocument, EnumValue<PostType>> _f$type = Field(
    'type',
    _$type,
  );
  static Option<String> _$body(PostCardDocument v) => v.body;
  static const Field<PostCardDocument, Option<String>> _f$body = Field(
    'body',
    _$body,
    opt: true,
    def: const Option.none(),
  );
  static Option<PostCardUserDocument> _$user(PostCardDocument v) => v.user;
  static const Field<PostCardDocument, Option<PostCardUserDocument>> _f$user =
      Field('user', _$user, opt: true, def: const Option.none());

  @override
  final MappableFields<PostCardDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #title: _f$title,
    #views: _f$views,
    #likes: _f$likes,
    #type: _f$type,
    #body: _f$body,
    #user: _f$user,
  };

  @override
  final MappingHook hook = const OptionHook();
  static PostCardDocument _instantiate(DecodingData data) {
    return PostCardDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      title: data.dec(_f$title),
      views: data.dec(_f$views),
      likes: data.dec(_f$likes),
      type: data.dec(_f$type),
      body: data.dec(_f$body),
      user: data.dec(_f$user),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostCardDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostCardDocument>(map);
  }

  static PostCardDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostCardDocument>(json);
  }
}

mixin PostCardDocumentMappable {
  String toJson() {
    return PostCardDocumentMapper.ensureInitialized()
        .encodeJson<PostCardDocument>(this as PostCardDocument);
  }

  Map<String, dynamic> toMap() {
    return PostCardDocumentMapper.ensureInitialized()
        .encodeMap<PostCardDocument>(this as PostCardDocument);
  }

  PostCardDocumentCopyWith<PostCardDocument, PostCardDocument, PostCardDocument>
  get copyWith =>
      _PostCardDocumentCopyWithImpl<PostCardDocument, PostCardDocument>(
        this as PostCardDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PostCardDocumentMapper.ensureInitialized().stringifyValue(
      this as PostCardDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostCardDocumentMapper.ensureInitialized().equalsValue(
      this as PostCardDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostCardDocumentMapper.ensureInitialized().hashValue(
      this as PostCardDocument,
    );
  }
}

extension PostCardDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostCardDocument, $Out> {
  PostCardDocumentCopyWith<$R, PostCardDocument, $Out>
  get $asPostCardDocument =>
      $base.as((v, t, t2) => _PostCardDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class PostCardDocumentCopyWith<$R, $In extends PostCardDocument, $Out>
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
    Option<PostCardUserDocument>? user,
  });
  PostCardDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostCardDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostCardDocument, $Out>
    implements PostCardDocumentCopyWith<$R, PostCardDocument, $Out> {
  _PostCardDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostCardDocument> $mapper =
      PostCardDocumentMapper.ensureInitialized();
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
    Option<PostCardUserDocument>? user,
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
      if (user != null) #user: user,
    }),
  );
  @override
  PostCardDocument $make(CopyWithData data) => PostCardDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    title: data.get(#title, or: $value.title),
    views: data.get(#views, or: $value.views),
    likes: data.get(#likes, or: $value.likes),
    type: data.get(#type, or: $value.type),
    body: data.get(#body, or: $value.body),
    user: data.get(#user, or: $value.user),
  );

  @override
  PostCardDocumentCopyWith<$R2, PostCardDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PostCardDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

