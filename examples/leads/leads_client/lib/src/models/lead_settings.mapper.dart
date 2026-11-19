// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'lead_settings.dart';

class LeadSettingsMapper extends ClassMapperBase<LeadSettings> {
  LeadSettingsMapper._();

  static LeadSettingsMapper? _instance;
  static LeadSettingsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LeadSettingsMapper._());
      MapperContainer.globals.useAll([OptionMapper()]);
      LeadAddressMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LeadSettings';

  static bool _$notify(LeadSettings v) => v.notify;
  static const Field<LeadSettings, bool> _f$notify = Field(
    'notify',
    _$notify,
    opt: true,
    def: true,
  );
  static List<String> _$channels(LeadSettings v) => v.channels;
  static const Field<LeadSettings, List<String>> _f$channels = Field(
    'channels',
    _$channels,
    opt: true,
    def: const [],
  );
  static Option<LeadAddress> _$address(LeadSettings v) => v.address;
  static const Field<LeadSettings, Option<LeadAddress>> _f$address = Field(
    'address',
    _$address,
    opt: true,
    def: const Option.none(),
  );
  static Map<String, dynamic> _$unknownKeys(LeadSettings v) => v.unknownKeys;
  static const Field<LeadSettings, Map<String, dynamic>> _f$unknownKeys = Field(
    'unknownKeys',
    _$unknownKeys,
    opt: true,
    def: const {},
  );

  @override
  final MappableFields<LeadSettings> fields = const {
    #notify: _f$notify,
    #channels: _f$channels,
    #address: _f$address,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const ChainedHook([
    OptionHook(),
    UnmappedPropertiesHook('unknownKeys'),
  ]);
  static LeadSettings _instantiate(DecodingData data) {
    return LeadSettings(
      notify: data.dec(_f$notify),
      channels: data.dec(_f$channels),
      address: data.dec(_f$address),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LeadSettings fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LeadSettings>(map);
  }

  static LeadSettings fromJson(String json) {
    return ensureInitialized().decodeJson<LeadSettings>(json);
  }
}

mixin LeadSettingsMappable {
  String toJson() {
    return LeadSettingsMapper.ensureInitialized().encodeJson<LeadSettings>(
      this as LeadSettings,
    );
  }

  Map<String, dynamic> toMap() {
    return LeadSettingsMapper.ensureInitialized().encodeMap<LeadSettings>(
      this as LeadSettings,
    );
  }

  LeadSettingsCopyWith<LeadSettings, LeadSettings, LeadSettings> get copyWith =>
      _LeadSettingsCopyWithImpl<LeadSettings, LeadSettings>(
        this as LeadSettings,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LeadSettingsMapper.ensureInitialized().stringifyValue(
      this as LeadSettings,
    );
  }

  @override
  bool operator ==(Object other) {
    return LeadSettingsMapper.ensureInitialized().equalsValue(
      this as LeadSettings,
      other,
    );
  }

  @override
  int get hashCode {
    return LeadSettingsMapper.ensureInitialized().hashValue(
      this as LeadSettings,
    );
  }
}

extension LeadSettingsValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LeadSettings, $Out> {
  LeadSettingsCopyWith<$R, LeadSettings, $Out> get $asLeadSettings =>
      $base.as((v, t, t2) => _LeadSettingsCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LeadSettingsCopyWith<$R, $In extends LeadSettings, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get channels;
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({
    bool? notify,
    List<String>? channels,
    Option<LeadAddress>? address,
    Map<String, dynamic>? unknownKeys,
  });
  LeadSettingsCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LeadSettingsCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LeadSettings, $Out>
    implements LeadSettingsCopyWith<$R, LeadSettings, $Out> {
  _LeadSettingsCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LeadSettings> $mapper =
      LeadSettingsMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get channels =>
      ListCopyWith(
        $value.channels,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(channels: v),
      );
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys => MapCopyWith(
    $value.unknownKeys,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(unknownKeys: v),
  );
  @override
  $R call({
    bool? notify,
    List<String>? channels,
    Option<LeadAddress>? address,
    Map<String, dynamic>? unknownKeys,
  }) => $apply(
    FieldCopyWithData({
      if (notify != null) #notify: notify,
      if (channels != null) #channels: channels,
      if (address != null) #address: address,
      if (unknownKeys != null) #unknownKeys: unknownKeys,
    }),
  );
  @override
  LeadSettings $make(CopyWithData data) => LeadSettings(
    notify: data.get(#notify, or: $value.notify),
    channels: data.get(#channels, or: $value.channels),
    address: data.get(#address, or: $value.address),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  LeadSettingsCopyWith<$R2, LeadSettings, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LeadSettingsCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

