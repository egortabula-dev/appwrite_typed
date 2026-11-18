// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'author_gender.dart';

class AuthorGenderMapper extends EnumMapper<AuthorGender> {
  AuthorGenderMapper._();

  static AuthorGenderMapper? _instance;
  static AuthorGenderMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AuthorGenderMapper._());
    }
    return _instance!;
  }

  static AuthorGender fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  AuthorGender decode(dynamic value) {
    switch (value) {
      case 'male':
        return AuthorGender.male;
      case 'female':
        return AuthorGender.female;
      case 'other':
        return AuthorGender.other;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(AuthorGender self) {
    switch (self) {
      case AuthorGender.male:
        return 'male';
      case AuthorGender.female:
        return 'female';
      case AuthorGender.other:
        return 'other';
    }
  }
}

extension AuthorGenderMapperExtension on AuthorGender {
  dynamic toValue() {
    AuthorGenderMapper.ensureInitialized();
    return MapperContainer.globals.toValue<AuthorGender>(this);
  }
}

