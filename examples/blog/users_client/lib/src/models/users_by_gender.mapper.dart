// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'users_by_gender.dart';

class UsersByGenderMapper extends ClassMapperBase<UsersByGender> {
  UsersByGenderMapper._();

  static UsersByGenderMapper? _instance;
  static UsersByGenderMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UsersByGenderMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<UserGender>(UserGender.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'UsersByGender';

  static EnumValue<UserGender> _$gender(UsersByGender v) => v.gender;
  static const Field<UsersByGender, EnumValue<UserGender>> _f$gender = Field(
    'gender',
    _$gender,
  );
  static int _$count(UsersByGender v) => v.count;
  static const Field<UsersByGender, int> _f$count = Field('count', _$count);
  static Option<double> _$averageAge(UsersByGender v) => v.averageAge;
  static const Field<UsersByGender, Option<double>> _f$averageAge = Field(
    'averageAge',
    _$averageAge,
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<UsersByGender> fields = const {
    #gender: _f$gender,
    #count: _f$count,
    #averageAge: _f$averageAge,
  };

  @override
  final MappingHook hook = const OptionHook();
  static UsersByGender _instantiate(DecodingData data) {
    return UsersByGender(
      gender: data.dec(_f$gender),
      count: data.dec(_f$count),
      averageAge: data.dec(_f$averageAge),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static UsersByGender fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<UsersByGender>(map);
  }

  static UsersByGender fromJson(String json) {
    return ensureInitialized().decodeJson<UsersByGender>(json);
  }
}

mixin UsersByGenderMappable {
  String toJson() {
    return UsersByGenderMapper.ensureInitialized().encodeJson<UsersByGender>(
      this as UsersByGender,
    );
  }

  Map<String, dynamic> toMap() {
    return UsersByGenderMapper.ensureInitialized().encodeMap<UsersByGender>(
      this as UsersByGender,
    );
  }

  UsersByGenderCopyWith<UsersByGender, UsersByGender, UsersByGender>
  get copyWith => _UsersByGenderCopyWithImpl<UsersByGender, UsersByGender>(
    this as UsersByGender,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return UsersByGenderMapper.ensureInitialized().stringifyValue(
      this as UsersByGender,
    );
  }

  @override
  bool operator ==(Object other) {
    return UsersByGenderMapper.ensureInitialized().equalsValue(
      this as UsersByGender,
      other,
    );
  }

  @override
  int get hashCode {
    return UsersByGenderMapper.ensureInitialized().hashValue(
      this as UsersByGender,
    );
  }
}

extension UsersByGenderValueCopy<$R, $Out>
    on ObjectCopyWith<$R, UsersByGender, $Out> {
  UsersByGenderCopyWith<$R, UsersByGender, $Out> get $asUsersByGender =>
      $base.as((v, t, t2) => _UsersByGenderCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class UsersByGenderCopyWith<$R, $In extends UsersByGender, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    EnumValue<UserGender>? gender,
    int? count,
    Option<double>? averageAge,
  });
  UsersByGenderCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _UsersByGenderCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, UsersByGender, $Out>
    implements UsersByGenderCopyWith<$R, UsersByGender, $Out> {
  _UsersByGenderCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<UsersByGender> $mapper =
      UsersByGenderMapper.ensureInitialized();
  @override
  $R call({
    EnumValue<UserGender>? gender,
    int? count,
    Option<double>? averageAge,
  }) => $apply(
    FieldCopyWithData({
      if (gender != null) #gender: gender,
      if (count != null) #count: count,
      if (averageAge != null) #averageAge: averageAge,
    }),
  );
  @override
  UsersByGender $make(CopyWithData data) => UsersByGender(
    gender: data.get(#gender, or: $value.gender),
    count: data.get(#count, or: $value.count),
    averageAge: data.get(#averageAge, or: $value.averageAge),
  );

  @override
  UsersByGenderCopyWith<$R2, UsersByGender, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _UsersByGenderCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

