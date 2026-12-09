// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'auth_prefs.dart';

class AuthPrefsMapper extends ClassMapperBase<AuthPrefs> {
  AuthPrefsMapper._();

  static AuthPrefsMapper? _instance;
  static AuthPrefsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = AuthPrefsMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<AuthTheme>(AuthTheme.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'AuthPrefs';

  static EnumValue<AuthTheme> _$theme(AuthPrefs v) => v.theme;
  static const Field<AuthPrefs, EnumValue<AuthTheme>> _f$theme = Field(
    'theme',
    _$theme,
    opt: true,
    def: const KnownValue(AuthTheme.light),
  );
  static Option<String> _$locale(AuthPrefs v) => v.locale;
  static const Field<AuthPrefs, Option<String>> _f$locale = Field(
    'locale',
    _$locale,
    opt: true,
    def: const Option.none(),
  );
  static bool _$onboarded(AuthPrefs v) => v.onboarded;
  static const Field<AuthPrefs, bool> _f$onboarded = Field(
    'onboarded',
    _$onboarded,
    opt: true,
    def: false,
  );

  @override
  final MappableFields<AuthPrefs> fields = const {
    #theme: _f$theme,
    #locale: _f$locale,
    #onboarded: _f$onboarded,
  };

  @override
  final MappingHook hook = const OptionHook();
  static AuthPrefs _instantiate(DecodingData data) {
    return AuthPrefs(
      theme: data.dec(_f$theme),
      locale: data.dec(_f$locale),
      onboarded: data.dec(_f$onboarded),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static AuthPrefs fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<AuthPrefs>(map);
  }

  static AuthPrefs fromJson(String json) {
    return ensureInitialized().decodeJson<AuthPrefs>(json);
  }
}

mixin AuthPrefsMappable {
  String toJson() {
    return AuthPrefsMapper.ensureInitialized().encodeJson<AuthPrefs>(
      this as AuthPrefs,
    );
  }

  Map<String, dynamic> toMap() {
    return AuthPrefsMapper.ensureInitialized().encodeMap<AuthPrefs>(
      this as AuthPrefs,
    );
  }

  AuthPrefsCopyWith<AuthPrefs, AuthPrefs, AuthPrefs> get copyWith =>
      _AuthPrefsCopyWithImpl<AuthPrefs, AuthPrefs>(
        this as AuthPrefs,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return AuthPrefsMapper.ensureInitialized().stringifyValue(
      this as AuthPrefs,
    );
  }

  @override
  bool operator ==(Object other) {
    return AuthPrefsMapper.ensureInitialized().equalsValue(
      this as AuthPrefs,
      other,
    );
  }

  @override
  int get hashCode {
    return AuthPrefsMapper.ensureInitialized().hashValue(this as AuthPrefs);
  }
}

extension AuthPrefsValueCopy<$R, $Out> on ObjectCopyWith<$R, AuthPrefs, $Out> {
  AuthPrefsCopyWith<$R, AuthPrefs, $Out> get $asAuthPrefs =>
      $base.as((v, t, t2) => _AuthPrefsCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class AuthPrefsCopyWith<$R, $In extends AuthPrefs, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    EnumValue<AuthTheme>? theme,
    Option<String>? locale,
    bool? onboarded,
  });
  AuthPrefsCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _AuthPrefsCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, AuthPrefs, $Out>
    implements AuthPrefsCopyWith<$R, AuthPrefs, $Out> {
  _AuthPrefsCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<AuthPrefs> $mapper =
      AuthPrefsMapper.ensureInitialized();
  @override
  $R call({
    EnumValue<AuthTheme>? theme,
    Option<String>? locale,
    bool? onboarded,
  }) => $apply(
    FieldCopyWithData({
      if (theme != null) #theme: theme,
      if (locale != null) #locale: locale,
      if (onboarded != null) #onboarded: onboarded,
    }),
  );
  @override
  AuthPrefs $make(CopyWithData data) => AuthPrefs(
    theme: data.get(#theme, or: $value.theme),
    locale: data.get(#locale, or: $value.locale),
    onboarded: data.get(#onboarded, or: $value.onboarded),
  );

  @override
  AuthPrefsCopyWith<$R2, AuthPrefs, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _AuthPrefsCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

