// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_card_user_document.dart';

class PostCardUserDocumentMapper extends ClassMapperBase<PostCardUserDocument> {
  PostCardUserDocumentMapper._();

  static PostCardUserDocumentMapper? _instance;
  static PostCardUserDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostCardUserDocumentMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<AuthorGender>(AuthorGender.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'PostCardUserDocument';

  static AuthorId _$id(PostCardUserDocument v) => v.id;
  static const Field<PostCardUserDocument, AuthorId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(PostCardUserDocument v) => v.createdAt;
  static const Field<PostCardUserDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static String _$name(PostCardUserDocument v) => v.name;
  static const Field<PostCardUserDocument, String> _f$name = Field(
    'name',
    _$name,
  );
  static EnumValue<AuthorGender> _$gender(PostCardUserDocument v) => v.gender;
  static const Field<PostCardUserDocument, EnumValue<AuthorGender>> _f$gender =
      Field('gender', _$gender);
  static Option<String> _$bio(PostCardUserDocument v) => v.bio;
  static const Field<PostCardUserDocument, Option<String>> _f$bio = Field(
    'bio',
    _$bio,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<PostCardUserDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #name: _f$name,
    #gender: _f$gender,
    #bio: _f$bio,
  };

  @override
  final MappingHook hook = const OptionHook();
  static PostCardUserDocument _instantiate(DecodingData data) {
    return PostCardUserDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      name: data.dec(_f$name),
      gender: data.dec(_f$gender),
      bio: data.dec(_f$bio),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostCardUserDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostCardUserDocument>(map);
  }

  static PostCardUserDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostCardUserDocument>(json);
  }
}

mixin PostCardUserDocumentMappable {
  String toJson() {
    return PostCardUserDocumentMapper.ensureInitialized()
        .encodeJson<PostCardUserDocument>(this as PostCardUserDocument);
  }

  Map<String, dynamic> toMap() {
    return PostCardUserDocumentMapper.ensureInitialized()
        .encodeMap<PostCardUserDocument>(this as PostCardUserDocument);
  }

  PostCardUserDocumentCopyWith<
    PostCardUserDocument,
    PostCardUserDocument,
    PostCardUserDocument
  >
  get copyWith =>
      _PostCardUserDocumentCopyWithImpl<
        PostCardUserDocument,
        PostCardUserDocument
      >(this as PostCardUserDocument, $identity, $identity);
  @override
  String toString() {
    return PostCardUserDocumentMapper.ensureInitialized().stringifyValue(
      this as PostCardUserDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostCardUserDocumentMapper.ensureInitialized().equalsValue(
      this as PostCardUserDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostCardUserDocumentMapper.ensureInitialized().hashValue(
      this as PostCardUserDocument,
    );
  }
}

extension PostCardUserDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostCardUserDocument, $Out> {
  PostCardUserDocumentCopyWith<$R, PostCardUserDocument, $Out>
  get $asPostCardUserDocument => $base.as(
    (v, t, t2) => _PostCardUserDocumentCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class PostCardUserDocumentCopyWith<
  $R,
  $In extends PostCardUserDocument,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    AuthorId? id,
    DateTime? createdAt,
    String? name,
    EnumValue<AuthorGender>? gender,
    Option<String>? bio,
  });
  PostCardUserDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostCardUserDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostCardUserDocument, $Out>
    implements PostCardUserDocumentCopyWith<$R, PostCardUserDocument, $Out> {
  _PostCardUserDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostCardUserDocument> $mapper =
      PostCardUserDocumentMapper.ensureInitialized();
  @override
  $R call({
    AuthorId? id,
    DateTime? createdAt,
    String? name,
    EnumValue<AuthorGender>? gender,
    Option<String>? bio,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (name != null) #name: name,
      if (gender != null) #gender: gender,
      if (bio != null) #bio: bio,
    }),
  );
  @override
  PostCardUserDocument $make(CopyWithData data) => PostCardUserDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    name: data.get(#name, or: $value.name),
    gender: data.get(#gender, or: $value.gender),
    bio: data.get(#bio, or: $value.bio),
  );

  @override
  PostCardUserDocumentCopyWith<$R2, PostCardUserDocument, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _PostCardUserDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

