// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'post_user_document.dart';

class PostUserDocumentMapper extends ClassMapperBase<PostUserDocument> {
  PostUserDocumentMapper._();

  static PostUserDocumentMapper? _instance;
  static PostUserDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = PostUserDocumentMapper._());
      MapperContainer.globals.useAll([
        EnumValueMapper(),
        ServerEnumMapper<AuthorGender>(AuthorGender.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'PostUserDocument';

  static AuthorId _$id(PostUserDocument v) => v.id;
  static const Field<PostUserDocument, AuthorId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static String _$name(PostUserDocument v) => v.name;
  static const Field<PostUserDocument, String> _f$name = Field('name', _$name);
  static EnumValue<AuthorGender> _$gender(PostUserDocument v) => v.gender;
  static const Field<PostUserDocument, EnumValue<AuthorGender>> _f$gender =
      Field('gender', _$gender);

  @override
  final MappableFields<PostUserDocument> fields = const {
    #id: _f$id,
    #name: _f$name,
    #gender: _f$gender,
  };

  static PostUserDocument _instantiate(DecodingData data) {
    return PostUserDocument(
      id: data.dec(_f$id),
      name: data.dec(_f$name),
      gender: data.dec(_f$gender),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static PostUserDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<PostUserDocument>(map);
  }

  static PostUserDocument fromJson(String json) {
    return ensureInitialized().decodeJson<PostUserDocument>(json);
  }
}

mixin PostUserDocumentMappable {
  String toJson() {
    return PostUserDocumentMapper.ensureInitialized()
        .encodeJson<PostUserDocument>(this as PostUserDocument);
  }

  Map<String, dynamic> toMap() {
    return PostUserDocumentMapper.ensureInitialized()
        .encodeMap<PostUserDocument>(this as PostUserDocument);
  }

  PostUserDocumentCopyWith<PostUserDocument, PostUserDocument, PostUserDocument>
  get copyWith =>
      _PostUserDocumentCopyWithImpl<PostUserDocument, PostUserDocument>(
        this as PostUserDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return PostUserDocumentMapper.ensureInitialized().stringifyValue(
      this as PostUserDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return PostUserDocumentMapper.ensureInitialized().equalsValue(
      this as PostUserDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return PostUserDocumentMapper.ensureInitialized().hashValue(
      this as PostUserDocument,
    );
  }
}

extension PostUserDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, PostUserDocument, $Out> {
  PostUserDocumentCopyWith<$R, PostUserDocument, $Out>
  get $asPostUserDocument =>
      $base.as((v, t, t2) => _PostUserDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class PostUserDocumentCopyWith<$R, $In extends PostUserDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({AuthorId? id, String? name, EnumValue<AuthorGender>? gender});
  PostUserDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _PostUserDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, PostUserDocument, $Out>
    implements PostUserDocumentCopyWith<$R, PostUserDocument, $Out> {
  _PostUserDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<PostUserDocument> $mapper =
      PostUserDocumentMapper.ensureInitialized();
  @override
  $R call({AuthorId? id, String? name, EnumValue<AuthorGender>? gender}) =>
      $apply(
        FieldCopyWithData({
          if (id != null) #id: id,
          if (name != null) #name: name,
          if (gender != null) #gender: gender,
        }),
      );
  @override
  PostUserDocument $make(CopyWithData data) => PostUserDocument(
    id: data.get(#id, or: $value.id),
    name: data.get(#name, or: $value.name),
    gender: data.get(#gender, or: $value.gender),
  );

  @override
  PostUserDocumentCopyWith<$R2, PostUserDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _PostUserDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

