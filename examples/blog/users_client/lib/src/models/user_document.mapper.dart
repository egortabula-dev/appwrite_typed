// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'user_document.dart';

class UserDocumentMapper extends ClassMapperBase<UserDocument> {
  UserDocumentMapper._();

  static UserDocumentMapper? _instance;
  static UserDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UserDocumentMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<UserGender>(UserGender.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'UserDocument';

  static UserId _$id(UserDocument v) => v.id;
  static const Field<UserDocument, UserId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(UserDocument v) => v.createdAt;
  static const Field<UserDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(UserDocument v) => v.updatedAt;
  static const Field<UserDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static EnumValue<UserGender> _$gender(UserDocument v) => v.gender;
  static const Field<UserDocument, EnumValue<UserGender>> _f$gender = Field(
    'gender',
    _$gender,
  );
  static String _$name(UserDocument v) => v.name;
  static const Field<UserDocument, String> _f$name = Field('name', _$name);
  static int _$age(UserDocument v) => v.age;
  static const Field<UserDocument, int> _f$age = Field('age', _$age);
  static bool _$hasKids(UserDocument v) => v.hasKids;
  static const Field<UserDocument, bool> _f$hasKids = Field(
    'hasKids',
    _$hasKids,
    key: r'has_kids',
  );
  static double _$height(UserDocument v) => v.height;
  static const Field<UserDocument, double> _f$height = Field(
    'height',
    _$height,
  );
  static int _$innNumber(UserDocument v) => v.innNumber;
  static const Field<UserDocument, int> _f$innNumber = Field(
    'innNumber',
    _$innNumber,
    key: r'inn_number',
  );
  static Option<String> _$email(UserDocument v) => v.email;
  static const Field<UserDocument, Option<String>> _f$email = Field(
    'email',
    _$email,
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$phoneNumber(UserDocument v) => v.phoneNumber;
  static const Field<UserDocument, Option<String>> _f$phoneNumber = Field(
    'phoneNumber',
    _$phoneNumber,
    key: r'phone_number',
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$bio(UserDocument v) => v.bio;
  static const Field<UserDocument, Option<String>> _f$bio = Field(
    'bio',
    _$bio,
    opt: true,
    def: const Option.none(),
  );
  static List<String> _$social(UserDocument v) => v.social;
  static const Field<UserDocument, List<String>> _f$social = Field(
    'social',
    _$social,
    opt: true,
    def: const [],
  );
  static Option<String> _$job(UserDocument v) => v.job;
  static const Field<UserDocument, Option<String>> _f$job = Field(
    'job',
    _$job,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<UserDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #gender: _f$gender,
    #name: _f$name,
    #age: _f$age,
    #hasKids: _f$hasKids,
    #height: _f$height,
    #innNumber: _f$innNumber,
    #email: _f$email,
    #phoneNumber: _f$phoneNumber,
    #bio: _f$bio,
    #social: _f$social,
    #job: _f$job,
  };

  @override
  final MappingHook hook = const OptionHook();
  static UserDocument _instantiate(DecodingData data) {
    return UserDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      gender: data.dec(_f$gender),
      name: data.dec(_f$name),
      age: data.dec(_f$age),
      hasKids: data.dec(_f$hasKids),
      height: data.dec(_f$height),
      innNumber: data.dec(_f$innNumber),
      email: data.dec(_f$email),
      phoneNumber: data.dec(_f$phoneNumber),
      bio: data.dec(_f$bio),
      social: data.dec(_f$social),
      job: data.dec(_f$job),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static UserDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<UserDocument>(map);
  }

  static UserDocument fromJson(String json) {
    return ensureInitialized().decodeJson<UserDocument>(json);
  }
}

mixin UserDocumentMappable {
  String toJson() {
    return UserDocumentMapper.ensureInitialized().encodeJson<UserDocument>(
      this as UserDocument,
    );
  }

  Map<String, dynamic> toMap() {
    return UserDocumentMapper.ensureInitialized().encodeMap<UserDocument>(
      this as UserDocument,
    );
  }

  UserDocumentCopyWith<UserDocument, UserDocument, UserDocument> get copyWith =>
      _UserDocumentCopyWithImpl<UserDocument, UserDocument>(
        this as UserDocument,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return UserDocumentMapper.ensureInitialized().stringifyValue(
      this as UserDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return UserDocumentMapper.ensureInitialized().equalsValue(
      this as UserDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return UserDocumentMapper.ensureInitialized().hashValue(
      this as UserDocument,
    );
  }
}

extension UserDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, UserDocument, $Out> {
  UserDocumentCopyWith<$R, UserDocument, $Out> get $asUserDocument =>
      $base.as((v, t, t2) => _UserDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class UserDocumentCopyWith<$R, $In extends UserDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get social;
  $R call({
    UserId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    EnumValue<UserGender>? gender,
    String? name,
    int? age,
    bool? hasKids,
    double? height,
    int? innNumber,
    Option<String>? email,
    Option<String>? phoneNumber,
    Option<String>? bio,
    List<String>? social,
    Option<String>? job,
  });
  UserDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _UserDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, UserDocument, $Out>
    implements UserDocumentCopyWith<$R, UserDocument, $Out> {
  _UserDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<UserDocument> $mapper =
      UserDocumentMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get social =>
      ListCopyWith(
        $value.social,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(social: v),
      );
  @override
  $R call({
    UserId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    EnumValue<UserGender>? gender,
    String? name,
    int? age,
    bool? hasKids,
    double? height,
    int? innNumber,
    Option<String>? email,
    Option<String>? phoneNumber,
    Option<String>? bio,
    List<String>? social,
    Option<String>? job,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (gender != null) #gender: gender,
      if (name != null) #name: name,
      if (age != null) #age: age,
      if (hasKids != null) #hasKids: hasKids,
      if (height != null) #height: height,
      if (innNumber != null) #innNumber: innNumber,
      if (email != null) #email: email,
      if (phoneNumber != null) #phoneNumber: phoneNumber,
      if (bio != null) #bio: bio,
      if (social != null) #social: social,
      if (job != null) #job: job,
    }),
  );
  @override
  UserDocument $make(CopyWithData data) => UserDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    gender: data.get(#gender, or: $value.gender),
    name: data.get(#name, or: $value.name),
    age: data.get(#age, or: $value.age),
    hasKids: data.get(#hasKids, or: $value.hasKids),
    height: data.get(#height, or: $value.height),
    innNumber: data.get(#innNumber, or: $value.innNumber),
    email: data.get(#email, or: $value.email),
    phoneNumber: data.get(#phoneNumber, or: $value.phoneNumber),
    bio: data.get(#bio, or: $value.bio),
    social: data.get(#social, or: $value.social),
    job: data.get(#job, or: $value.job),
  );

  @override
  UserDocumentCopyWith<$R2, UserDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _UserDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

