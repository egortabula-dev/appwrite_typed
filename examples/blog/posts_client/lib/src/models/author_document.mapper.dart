// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'author_document.dart';

class AuthorDocumentMapper extends ClassMapperBase<AuthorDocument> {
  AuthorDocumentMapper._();

  static AuthorDocumentMapper? _instance;
  static AuthorDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AuthorDocumentMapper._());
      MapperContainer.globals.useAll([OptionMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'AuthorDocument';

  static AuthorId _$id(AuthorDocument v) => v.id;
  static const Field<AuthorDocument, AuthorId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(AuthorDocument v) => v.createdAt;
  static const Field<AuthorDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(AuthorDocument v) => v.updatedAt;
  static const Field<AuthorDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$name(AuthorDocument v) => v.name;
  static const Field<AuthorDocument, String> _f$name = Field('name', _$name);
  static Option<String> _$bio(AuthorDocument v) => v.bio;
  static const Field<AuthorDocument, Option<String>> _f$bio = Field(
    'bio',
    _$bio,
    opt: true,
    def: const Option.none(),
  );
  static List<String> _$social(AuthorDocument v) => v.social;
  static const Field<AuthorDocument, List<String>> _f$social = Field(
    'social',
    _$social,
    opt: true,
    def: const [],
  );

  @override
  final MappableFields<AuthorDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #name: _f$name,
    #bio: _f$bio,
    #social: _f$social,
  };

  @override
  final MappingHook hook = const OptionHook();
  static AuthorDocument _instantiate(DecodingData data) {
    return AuthorDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      name: data.dec(_f$name),
      bio: data.dec(_f$bio),
      social: data.dec(_f$social),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static AuthorDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<AuthorDocument>(map);
  }

  static AuthorDocument fromJson(String json) {
    return ensureInitialized().decodeJson<AuthorDocument>(json);
  }
}

mixin AuthorDocumentMappable {
  String toJson() {
    return AuthorDocumentMapper.ensureInitialized().encodeJson<AuthorDocument>(
      this as AuthorDocument,
    );
  }

  Map<String, dynamic> toMap() {
    return AuthorDocumentMapper.ensureInitialized().encodeMap<AuthorDocument>(
      this as AuthorDocument,
    );
  }

  AuthorDocumentCopyWith<AuthorDocument, AuthorDocument, AuthorDocument>
  get copyWith => _AuthorDocumentCopyWithImpl<AuthorDocument, AuthorDocument>(
    this as AuthorDocument,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return AuthorDocumentMapper.ensureInitialized().stringifyValue(
      this as AuthorDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return AuthorDocumentMapper.ensureInitialized().equalsValue(
      this as AuthorDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return AuthorDocumentMapper.ensureInitialized().hashValue(
      this as AuthorDocument,
    );
  }
}

extension AuthorDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, AuthorDocument, $Out> {
  AuthorDocumentCopyWith<$R, AuthorDocument, $Out> get $asAuthorDocument =>
      $base.as((v, t, t2) => _AuthorDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class AuthorDocumentCopyWith<$R, $In extends AuthorDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get social;
  $R call({
    AuthorId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? name,
    Option<String>? bio,
    List<String>? social,
  });
  AuthorDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _AuthorDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, AuthorDocument, $Out>
    implements AuthorDocumentCopyWith<$R, AuthorDocument, $Out> {
  _AuthorDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<AuthorDocument> $mapper =
      AuthorDocumentMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get social =>
      ListCopyWith(
        $value.social,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(social: v),
      );
  @override
  $R call({
    AuthorId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? name,
    Option<String>? bio,
    List<String>? social,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (name != null) #name: name,
      if (bio != null) #bio: bio,
      if (social != null) #social: social,
    }),
  );
  @override
  AuthorDocument $make(CopyWithData data) => AuthorDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    name: data.get(#name, or: $value.name),
    bio: data.get(#bio, or: $value.bio),
    social: data.get(#social, or: $value.social),
  );

  @override
  AuthorDocumentCopyWith<$R2, AuthorDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _AuthorDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

