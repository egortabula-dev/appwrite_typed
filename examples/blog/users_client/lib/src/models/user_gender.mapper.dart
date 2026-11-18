// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'user_gender.dart';

class UserGenderMapper extends EnumMapper<UserGender> {
  UserGenderMapper._();

  static UserGenderMapper? _instance;
  static UserGenderMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = UserGenderMapper._());
    }
    return _instance!;
  }

  static UserGender fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  UserGender decode(dynamic value) {
    switch (value) {
      case 'male':
        return UserGender.male;
      case 'female':
        return UserGender.female;
      case 'other':
        return UserGender.other;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(UserGender self) {
    switch (self) {
      case UserGender.male:
        return 'male';
      case UserGender.female:
        return 'female';
      case UserGender.other:
        return 'other';
    }
  }
}

extension UserGenderMapperExtension on UserGender {
  dynamic toValue() {
    UserGenderMapper.ensureInitialized();
    return MapperContainer.globals.toValue<UserGender>(this);
  }
}

