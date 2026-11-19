// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'lead_create_payload.dart';

class LeadCreatePayloadMapper extends ClassMapperBase<LeadCreatePayload> {
  LeadCreatePayloadMapper._();

  static LeadCreatePayloadMapper? _instance;
  static LeadCreatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LeadCreatePayloadMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        DurationMapper(),
        UriMapper(),
      ]);
      LeadContactMapper.ensureInitialized();
      LeadSettingsMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'LeadCreatePayload';

  static String _$name(LeadCreatePayload v) => v.name;
  static const Field<LeadCreatePayload, String> _f$name = Field('name', _$name);
  static List<String> _$labels(LeadCreatePayload v) => v.labels;
  static const Field<LeadCreatePayload, List<String>> _f$labels = Field(
    'labels',
    _$labels,
    hook: JsonTextHook(),
  );
  static Option<List<LeadContact>> _$messengers(LeadCreatePayload v) =>
      v.messengers;
  static const Field<LeadCreatePayload, Option<List<LeadContact>>>
  _f$messengers = Field(
    'messengers',
    _$messengers,
    opt: true,
    def: const Option.none(),
    hook: JsonTextHook(),
  );
  static Option<LeadSettings> _$settings(LeadCreatePayload v) => v.settings;
  static const Field<LeadCreatePayload, Option<LeadSettings>> _f$settings =
      Field(
        'settings',
        _$settings,
        opt: true,
        def: const Option.none(),
        hook: JsonTextHook(),
      );
  static Option<Uri> _$website(LeadCreatePayload v) => v.website;
  static const Field<LeadCreatePayload, Option<Uri>> _f$website = Field(
    'website',
    _$website,
    opt: true,
    def: const Option.none(),
  );
  static Duration _$callLength(LeadCreatePayload v) => v.callLength;
  static const Field<LeadCreatePayload, Duration> _f$callLength = Field(
    'callLength',
    _$callLength,
    opt: true,
    def: Duration.zero,
    hook: DurationHook(DurationUnit.seconds),
  );

  @override
  final MappableFields<LeadCreatePayload> fields = const {
    #name: _f$name,
    #labels: _f$labels,
    #messengers: _f$messengers,
    #settings: _f$settings,
    #website: _f$website,
    #callLength: _f$callLength,
  };

  @override
  final MappingHook hook = const OptionHook();
  static LeadCreatePayload _instantiate(DecodingData data) {
    return LeadCreatePayload(
      name: data.dec(_f$name),
      labels: data.dec(_f$labels),
      messengers: data.dec(_f$messengers),
      settings: data.dec(_f$settings),
      website: data.dec(_f$website),
      callLength: data.dec(_f$callLength),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin LeadCreatePayloadMappable {
  String toJson() {
    return LeadCreatePayloadMapper.ensureInitialized()
        .encodeJson<LeadCreatePayload>(this as LeadCreatePayload);
  }

  Map<String, dynamic> toMap() {
    return LeadCreatePayloadMapper.ensureInitialized()
        .encodeMap<LeadCreatePayload>(this as LeadCreatePayload);
  }

  LeadCreatePayloadCopyWith<
    LeadCreatePayload,
    LeadCreatePayload,
    LeadCreatePayload
  >
  get copyWith =>
      _LeadCreatePayloadCopyWithImpl<LeadCreatePayload, LeadCreatePayload>(
        this as LeadCreatePayload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LeadCreatePayloadMapper.ensureInitialized().stringifyValue(
      this as LeadCreatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return LeadCreatePayloadMapper.ensureInitialized().equalsValue(
      this as LeadCreatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return LeadCreatePayloadMapper.ensureInitialized().hashValue(
      this as LeadCreatePayload,
    );
  }
}

extension LeadCreatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LeadCreatePayload, $Out> {
  LeadCreatePayloadCopyWith<$R, LeadCreatePayload, $Out>
  get $asLeadCreatePayload => $base.as(
    (v, t, t2) => _LeadCreatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class LeadCreatePayloadCopyWith<
  $R,
  $In extends LeadCreatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get labels;
  $R call({
    String? name,
    List<String>? labels,
    Option<List<LeadContact>>? messengers,
    Option<LeadSettings>? settings,
    Option<Uri>? website,
    Duration? callLength,
  });
  LeadCreatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _LeadCreatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LeadCreatePayload, $Out>
    implements LeadCreatePayloadCopyWith<$R, LeadCreatePayload, $Out> {
  _LeadCreatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LeadCreatePayload> $mapper =
      LeadCreatePayloadMapper.ensureInitialized();
  @override
  ListCopyWith<$R, String, ObjectCopyWith<$R, String, String>> get labels =>
      ListCopyWith(
        $value.labels,
        (v, t) => ObjectCopyWith(v, $identity, t),
        (v) => call(labels: v),
      );
  @override
  $R call({
    String? name,
    List<String>? labels,
    Option<List<LeadContact>>? messengers,
    Option<LeadSettings>? settings,
    Option<Uri>? website,
    Duration? callLength,
  }) => $apply(
    FieldCopyWithData({
      if (name != null) #name: name,
      if (labels != null) #labels: labels,
      if (messengers != null) #messengers: messengers,
      if (settings != null) #settings: settings,
      if (website != null) #website: website,
      if (callLength != null) #callLength: callLength,
    }),
  );
  @override
  LeadCreatePayload $make(CopyWithData data) => LeadCreatePayload(
    name: data.get(#name, or: $value.name),
    labels: data.get(#labels, or: $value.labels),
    messengers: data.get(#messengers, or: $value.messengers),
    settings: data.get(#settings, or: $value.settings),
    website: data.get(#website, or: $value.website),
    callLength: data.get(#callLength, or: $value.callLength),
  );

  @override
  LeadCreatePayloadCopyWith<$R2, LeadCreatePayload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LeadCreatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

