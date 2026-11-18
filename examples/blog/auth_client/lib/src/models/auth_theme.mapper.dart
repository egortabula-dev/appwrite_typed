// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'auth_theme.dart';

class AuthThemeMapper extends EnumMapper<AuthTheme> {
  AuthThemeMapper._();

  static AuthThemeMapper? _instance;
  static AuthThemeMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AuthThemeMapper._());
    }
    return _instance!;
  }

  static AuthTheme fromValue(dynamic value) {
    ensureInitialized();
    return MapperContainer.globals.fromValue(value);
  }

  @override
  AuthTheme decode(dynamic value) {
    switch (value) {
      case 'light':
        return AuthTheme.light;
      case 'dark':
        return AuthTheme.dark;
      default:
        throw MapperException.unknownEnumValue(value);
    }
  }

  @override
  dynamic encode(AuthTheme self) {
    switch (self) {
      case AuthTheme.light:
        return 'light';
      case AuthTheme.dark:
        return 'dark';
    }
  }
}

extension AuthThemeMapperExtension on AuthTheme {
  dynamic toValue() {
    AuthThemeMapper.ensureInitialized();
    return MapperContainer.globals.toValue<AuthTheme>(this);
  }
}

