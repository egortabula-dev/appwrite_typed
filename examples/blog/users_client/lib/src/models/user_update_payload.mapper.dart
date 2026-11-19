// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'user_update_payload.dart';

class UserUpdatePayloadMapper extends ClassMapperBase<UserUpdatePayload> {
  UserUpdatePayloadMapper._();

  static UserUpdatePayloadMapper? _instance;
  static UserUpdatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UserUpdatePayloadMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        ServerEnumMapper<UserGender>(UserGender.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'UserUpdatePayload';

  static Option<UserGender> _$gender(UserUpdatePayload v) => v.gender;
  static const Field<UserUpdatePayload, Option<UserGender>> _f$gender = Field(
    'gender',
    _$gender,
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$name(UserUpdatePayload v) => v.name;
  static const Field<UserUpdatePayload, Option<String>> _f$name = Field(
    'name',
    _$name,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<String>> _$email(UserUpdatePayload v) => v.email;
  static const Field<UserUpdatePayload, Option<Option<String>>> _f$email =
      Field('email', _$email, opt: true, def: const Option.none());
  static Option<Option<String>> _$phoneNumber(UserUpdatePayload v) =>
      v.phoneNumber;
  static const Field<UserUpdatePayload, Option<Option<String>>> _f$phoneNumber =
      Field(
        'phoneNumber',
        _$phoneNumber,
        key: r'phone_number',
        opt: true,
        def: const Option.none(),
      );
  static Option<Option<String>> _$bio(UserUpdatePayload v) => v.bio;
  static const Field<UserUpdatePayload, Option<Option<String>>> _f$bio = Field(
    'bio',
    _$bio,
    opt: true,
    def: const Option.none(),
  );
  static Option<int> _$age(UserUpdatePayload v) => v.age;
  static const Field<UserUpdatePayload, Option<int>> _f$age = Field(
    'age',
    _$age,
    opt: true,
    def: const Option.none(),
  );
  static Option<List<String>> _$social(UserUpdatePayload v) => v.social;
  static const Field<UserUpdatePayload, Option<List<String>>> _f$social = Field(
    'social',
    _$social,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<String>> _$job(UserUpdatePayload v) => v.job;
  static const Field<UserUpdatePayload, Option<Option<String>>> _f$job = Field(
    'job',
    _$job,
    opt: true,
    def: const Option.none(),
  );
  static Option<bool> _$hasKids(UserUpdatePayload v) => v.hasKids;
  static const Field<UserUpdatePayload, Option<bool>> _f$hasKids = Field(
    'hasKids',
    _$hasKids,
    key: r'has_kids',
    opt: true,
    def: const Option.none(),
  );
  static Option<double> _$height(UserUpdatePayload v) => v.height;
  static const Field<UserUpdatePayload, Option<double>> _f$height = Field(
    'height',
    _$height,
    opt: true,
    def: const Option.none(),
  );
  static Option<int> _$innNumber(UserUpdatePayload v) => v.innNumber;
  static const Field<UserUpdatePayload, Option<int>> _f$innNumber = Field(
    'innNumber',
    _$innNumber,
    key: r'inn_number',
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<UserUpdatePayload> fields = const {
    #gender: _f$gender,
    #name: _f$name,
    #email: _f$email,
    #phoneNumber: _f$phoneNumber,
    #bio: _f$bio,
    #age: _f$age,
    #social: _f$social,
    #job: _f$job,
    #hasKids: _f$hasKids,
    #height: _f$height,
    #innNumber: _f$innNumber,
  };

  @override
  final MappingHook hook = const OptionHook();
  static UserUpdatePayload _instantiate(DecodingData data) {
    return UserUpdatePayload(
      gender: data.dec(_f$gender),
      name: data.dec(_f$name),
      email: data.dec(_f$email),
      phoneNumber: data.dec(_f$phoneNumber),
      bio: data.dec(_f$bio),
      age: data.dec(_f$age),
      social: data.dec(_f$social),
      job: data.dec(_f$job),
      hasKids: data.dec(_f$hasKids),
      height: data.dec(_f$height),
      innNumber: data.dec(_f$innNumber),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin UserUpdatePayloadMappable {
  String toJson() {
    return UserUpdatePayloadMapper.ensureInitialized()
        .encodeJson<UserUpdatePayload>(this as UserUpdatePayload);
  }

  Map<String, dynamic> toMap() {
    return UserUpdatePayloadMapper.ensureInitialized()
        .encodeMap<UserUpdatePayload>(this as UserUpdatePayload);
  }

  UserUpdatePayloadCopyWith<
    UserUpdatePayload,
    UserUpdatePayload,
    UserUpdatePayload
  >
  get copyWith =>
      _UserUpdatePayloadCopyWithImpl<UserUpdatePayload, UserUpdatePayload>(
        this as UserUpdatePayload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return UserUpdatePayloadMapper.ensureInitialized().stringifyValue(
      this as UserUpdatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return UserUpdatePayloadMapper.ensureInitialized().equalsValue(
      this as UserUpdatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return UserUpdatePayloadMapper.ensureInitialized().hashValue(
      this as UserUpdatePayload,
    );
  }
}

extension UserUpdatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, UserUpdatePayload, $Out> {
  UserUpdatePayloadCopyWith<$R, UserUpdatePayload, $Out>
  get $asUserUpdatePayload => $base.as(
    (v, t, t2) => _UserUpdatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class UserUpdatePayloadCopyWith<
  $R,
  $In extends UserUpdatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    Option<UserGender>? gender,
    Option<String>? name,
    Option<Option<String>>? email,
    Option<Option<String>>? phoneNumber,
    Option<Option<String>>? bio,
    Option<int>? age,
    Option<List<String>>? social,
    Option<Option<String>>? job,
    Option<bool>? hasKids,
    Option<double>? height,
    Option<int>? innNumber,
  });
  UserUpdatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _UserUpdatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, UserUpdatePayload, $Out>
    implements UserUpdatePayloadCopyWith<$R, UserUpdatePayload, $Out> {
  _UserUpdatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<UserUpdatePayload> $mapper =
      UserUpdatePayloadMapper.ensureInitialized();
  @override
  $R call({
    Option<UserGender>? gender,
    Option<String>? name,
    Option<Option<String>>? email,
    Option<Option<String>>? phoneNumber,
    Option<Option<String>>? bio,
    Option<int>? age,
    Option<List<String>>? social,
    Option<Option<String>>? job,
    Option<bool>? hasKids,
    Option<double>? height,
    Option<int>? innNumber,
  }) => $apply(
    FieldCopyWithData({
      if (gender != null) #gender: gender,
      if (name != null) #name: name,
      if (email != null) #email: email,
      if (phoneNumber != null) #phoneNumber: phoneNumber,
      if (bio != null) #bio: bio,
      if (age != null) #age: age,
      if (social != null) #social: social,
      if (job != null) #job: job,
      if (hasKids != null) #hasKids: hasKids,
      if (height != null) #height: height,
      if (innNumber != null) #innNumber: innNumber,
    }),
  );
  @override
  UserUpdatePayload $make(CopyWithData data) => UserUpdatePayload(
    gender: data.get(#gender, or: $value.gender),
    name: data.get(#name, or: $value.name),
    email: data.get(#email, or: $value.email),
    phoneNumber: data.get(#phoneNumber, or: $value.phoneNumber),
    bio: data.get(#bio, or: $value.bio),
    age: data.get(#age, or: $value.age),
    social: data.get(#social, or: $value.social),
    job: data.get(#job, or: $value.job),
    hasKids: data.get(#hasKids, or: $value.hasKids),
    height: data.get(#height, or: $value.height),
    innNumber: data.get(#innNumber, or: $value.innNumber),
  );

  @override
  UserUpdatePayloadCopyWith<$R2, UserUpdatePayload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _UserUpdatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

