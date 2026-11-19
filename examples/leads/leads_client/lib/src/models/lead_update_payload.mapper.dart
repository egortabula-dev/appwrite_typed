// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'lead_update_payload.dart';

class LeadUpdatePayloadMapper extends ClassMapperBase<LeadUpdatePayload> {
  LeadUpdatePayloadMapper._();

  static LeadUpdatePayloadMapper? _instance;
  static LeadUpdatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LeadUpdatePayloadMapper._());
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
  final String id = 'LeadUpdatePayload';

  static Option<String> _$name(LeadUpdatePayload v) => v.name;
  static const Field<LeadUpdatePayload, Option<String>> _f$name = Field(
    'name',
    _$name,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<List<LeadContact>>> _$messengers(LeadUpdatePayload v) =>
      v.messengers;
  static const Field<LeadUpdatePayload, Option<Option<List<LeadContact>>>>
  _f$messengers = Field(
    'messengers',
    _$messengers,
    opt: true,
    def: const Option.none(),
    hook: JsonTextHook(),
  );
  static Option<Option<LeadSettings>> _$settings(LeadUpdatePayload v) =>
      v.settings;
  static const Field<LeadUpdatePayload, Option<Option<LeadSettings>>>
  _f$settings = Field(
    'settings',
    _$settings,
    opt: true,
    def: const Option.none(),
    hook: JsonTextHook(),
  );
  static Option<List<String>> _$labels(LeadUpdatePayload v) => v.labels;
  static const Field<LeadUpdatePayload, Option<List<String>>> _f$labels = Field(
    'labels',
    _$labels,
    opt: true,
    def: const Option.none(),
    hook: JsonTextHook(),
  );
  static Option<Option<Uri>> _$website(LeadUpdatePayload v) => v.website;
  static const Field<LeadUpdatePayload, Option<Option<Uri>>> _f$website = Field(
    'website',
    _$website,
    opt: true,
    def: const Option.none(),
  );
  static Option<Duration> _$callLength(LeadUpdatePayload v) => v.callLength;
  static const Field<LeadUpdatePayload, Option<Duration>> _f$callLength = Field(
    'callLength',
    _$callLength,
    opt: true,
    def: const Option.none(),
    hook: DurationHook(DurationUnit.seconds),
  );

  @override
  final MappableFields<LeadUpdatePayload> fields = const {
    #name: _f$name,
    #messengers: _f$messengers,
    #settings: _f$settings,
    #labels: _f$labels,
    #website: _f$website,
    #callLength: _f$callLength,
  };

  @override
  final MappingHook hook = const OptionHook();
  static LeadUpdatePayload _instantiate(DecodingData data) {
    return LeadUpdatePayload(
      name: data.dec(_f$name),
      messengers: data.dec(_f$messengers),
      settings: data.dec(_f$settings),
      labels: data.dec(_f$labels),
      website: data.dec(_f$website),
      callLength: data.dec(_f$callLength),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin LeadUpdatePayloadMappable {
  String toJson() {
    return LeadUpdatePayloadMapper.ensureInitialized()
        .encodeJson<LeadUpdatePayload>(this as LeadUpdatePayload);
  }

  Map<String, dynamic> toMap() {
    return LeadUpdatePayloadMapper.ensureInitialized()
        .encodeMap<LeadUpdatePayload>(this as LeadUpdatePayload);
  }

  LeadUpdatePayloadCopyWith<
    LeadUpdatePayload,
    LeadUpdatePayload,
    LeadUpdatePayload
  >
  get copyWith =>
      _LeadUpdatePayloadCopyWithImpl<LeadUpdatePayload, LeadUpdatePayload>(
        this as LeadUpdatePayload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LeadUpdatePayloadMapper.ensureInitialized().stringifyValue(
      this as LeadUpdatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return LeadUpdatePayloadMapper.ensureInitialized().equalsValue(
      this as LeadUpdatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return LeadUpdatePayloadMapper.ensureInitialized().hashValue(
      this as LeadUpdatePayload,
    );
  }
}

extension LeadUpdatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LeadUpdatePayload, $Out> {
  LeadUpdatePayloadCopyWith<$R, LeadUpdatePayload, $Out>
  get $asLeadUpdatePayload => $base.as(
    (v, t, t2) => _LeadUpdatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class LeadUpdatePayloadCopyWith<
  $R,
  $In extends LeadUpdatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    Option<String>? name,
    Option<Option<List<LeadContact>>>? messengers,
    Option<Option<LeadSettings>>? settings,
    Option<List<String>>? labels,
    Option<Option<Uri>>? website,
    Option<Duration>? callLength,
  });
  LeadUpdatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _LeadUpdatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LeadUpdatePayload, $Out>
    implements LeadUpdatePayloadCopyWith<$R, LeadUpdatePayload, $Out> {
  _LeadUpdatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LeadUpdatePayload> $mapper =
      LeadUpdatePayloadMapper.ensureInitialized();
  @override
  $R call({
    Option<String>? name,
    Option<Option<List<LeadContact>>>? messengers,
    Option<Option<LeadSettings>>? settings,
    Option<List<String>>? labels,
    Option<Option<Uri>>? website,
    Option<Duration>? callLength,
  }) => $apply(
    FieldCopyWithData({
      if (name != null) #name: name,
      if (messengers != null) #messengers: messengers,
      if (settings != null) #settings: settings,
      if (labels != null) #labels: labels,
      if (website != null) #website: website,
      if (callLength != null) #callLength: callLength,
    }),
  );
  @override
  LeadUpdatePayload $make(CopyWithData data) => LeadUpdatePayload(
    name: data.get(#name, or: $value.name),
    messengers: data.get(#messengers, or: $value.messengers),
    settings: data.get(#settings, or: $value.settings),
    labels: data.get(#labels, or: $value.labels),
    website: data.get(#website, or: $value.website),
    callLength: data.get(#callLength, or: $value.callLength),
  );

  @override
  LeadUpdatePayloadCopyWith<$R2, LeadUpdatePayload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LeadUpdatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

