// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'user_create_payload.dart';

class UserCreatePayloadMapper extends ClassMapperBase<UserCreatePayload> {
  UserCreatePayloadMapper._();

  static UserCreatePayloadMapper? _instance;
  static UserCreatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UserCreatePayloadMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        ServerEnumMapper<UserGender>(UserGender.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'UserCreatePayload';

  static UserGender _$gender(UserCreatePayload v) => v.gender;
  static const Field<UserCreatePayload, UserGender> _f$gender = Field(
    'gender',
    _$gender,
  );
  static String _$name(UserCreatePayload v) => v.name;
  static const Field<UserCreatePayload, String> _f$name = Field('name', _$name);
  static int _$age(UserCreatePayload v) => v.age;
  static const Field<UserCreatePayload, int> _f$age = Field('age', _$age);
  static bool _$hasKids(UserCreatePayload v) => v.hasKids;
  static const Field<UserCreatePayload, bool> _f$hasKids = Field(
    'hasKids',
    _$hasKids,
    key: r'has_kids',
  );
  static double _$height(UserCreatePayload v) => v.height;
  static const Field<UserCreatePayload, double> _f$height = Field(
    'height',
    _$height,
  );
  static int _$innNumber(UserCreatePayload v) => v.innNumber;
  static const Field<UserCreatePayload, int> _f$innNumber = Field(
    'innNumber',
    _$innNumber,
    key: r'inn_number',
  );
  static Option<String> _$email(UserCreatePayload v) => v.email;
  static const Field<UserCreatePayload, Option<String>> _f$email = Field(
    'email',
    _$email,
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$phoneNumber(UserCreatePayload v) => v.phoneNumber;
  static const Field<UserCreatePayload, Option<String>> _f$phoneNumber = Field(
    'phoneNumber',
    _$phoneNumber,
    key: r'phone_number',
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$bio(UserCreatePayload v) => v.bio;
  static const Field<UserCreatePayload, Option<String>> _f$bio = Field(
    'bio',
    _$bio,
    opt: true,
    def: const Option.none(),
  );
  static List<String> _$social(UserCreatePayload v) => v.social;
  static const Field<UserCreatePayload, List<String>> _f$social = Field(
    'social',
    _$social,
    opt: true,
    def: const [],
  );
  static Option<String> _$job(UserCreatePayload v) => v.job;
  static const Field<UserCreatePayload, Option<String>> _f$job = Field(
    'job',
    _$job,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<UserCreatePayload> fields = const {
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
  static UserCreatePayload _instantiate(DecodingData data) {
    return UserCreatePayload(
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
}

mixin UserCreatePayloadMappable {
  String toJson() {
    return UserCreatePayloadMapper.ensureInitialized()
        .encodeJson<UserCreatePayload>(this as UserCreatePayload);
  }

  Map<String, dynamic> toMap() {
    return UserCreatePayloadMapper.ensureInitialized()
        .encodeMap<UserCreatePayload>(this as UserCreatePayload);
  }

  UserCreatePayloadCopyWith<
    UserCreatePayload,
    UserCreatePayload,
    UserCreatePayload
  >
  get copyWith =>
      _UserCreatePayloadCopyWithImpl<UserCreatePayload, UserCreatePayload>(
        this as UserCreatePayload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return UserCreatePayloadMapper.ensureInitialized().stringifyValue(
      this as UserCreatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return UserCreatePayloadMapper.ensureInitialized().equalsValue(
      this as UserCreatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return UserCreatePayloadMapper.ensureInitialized().hashValue(
      this as UserCreatePayload,
    );
  }
}

extension UserCreatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, UserCreatePayload, $Out> {
  UserCreatePayloadCopyWith<$R, UserCreatePayload, $Out>
  get $asUserCreatePayload => $base.as(
    (v, t, t2) => _UserCreatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class UserCreatePayloadCopyWith<
  $R,
  $In extends UserCreatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get social;
  $R call({
    UserGender? gender,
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
  UserCreatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _UserCreatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, UserCreatePayload, $Out>
    implements UserCreatePayloadCopyWith<$R, UserCreatePayload, $Out> {
  _UserCreatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<UserCreatePayload> $mapper =
      UserCreatePayloadMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get social =>
      ListCopyWith(
        $value.social,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(social: v),
      );
  @override
  $R call({
    UserGender? gender,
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
  UserCreatePayload $make(CopyWithData data) => UserCreatePayload(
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
  UserCreatePayloadCopyWith<$R2, UserCreatePayload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _UserCreatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

