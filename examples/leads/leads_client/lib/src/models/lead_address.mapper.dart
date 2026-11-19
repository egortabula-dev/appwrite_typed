// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'lead_address.dart';

class LeadAddressMapper extends ClassMapperBase<LeadAddress> {
  LeadAddressMapper._();

  static LeadAddressMapper? _instance;
  static LeadAddressMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LeadAddressMapper._());
      MapperContainer.globals.useAll([OptionMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'LeadAddress';

  static String _$city(LeadAddress v) => v.city;
  static const Field<LeadAddress, String> _f$city = Field('city', _$city);
  static Option<String> _$postalCode(LeadAddress v) => v.postalCode;
  static const Field<LeadAddress, Option<String>> _f$postalCode = Field(
    'postalCode',
    _$postalCode,
    key: r'postal_code',
    opt: true,
    def: const Option.none(),
  );
  static Map<String, dynamic> _$unknownKeys(LeadAddress v) => v.unknownKeys;
  static const Field<LeadAddress, Map<String, dynamic>> _f$unknownKeys = Field(
    'unknownKeys',
    _$unknownKeys,
    opt: true,
    def: const {},
  );

  @override
  final MappableFields<LeadAddress> fields = const {
    #city: _f$city,
    #postalCode: _f$postalCode,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const ChainedHook([
    OptionHook(),
    UnmappedPropertiesHook('unknownKeys'),
  ]);
  static LeadAddress _instantiate(DecodingData data) {
    return LeadAddress(
      city: data.dec(_f$city),
      postalCode: data.dec(_f$postalCode),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LeadAddress fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LeadAddress>(map);
  }

  static LeadAddress fromJson(String json) {
    return ensureInitialized().decodeJson<LeadAddress>(json);
  }
}

mixin LeadAddressMappable {
  String toJson() {
    return LeadAddressMapper.ensureInitialized().encodeJson<LeadAddress>(
      this as LeadAddress,
    );
  }

  Map<String, dynamic> toMap() {
    return LeadAddressMapper.ensureInitialized().encodeMap<LeadAddress>(
      this as LeadAddress,
    );
  }

  LeadAddressCopyWith<LeadAddress, LeadAddress, LeadAddress> get copyWith =>
      _LeadAddressCopyWithImpl<LeadAddress, LeadAddress>(
        this as LeadAddress,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LeadAddressMapper.ensureInitialized().stringifyValue(
      this as LeadAddress,
    );
  }

  @override
  bool operator ==(Object other) {
    return LeadAddressMapper.ensureInitialized().equalsValue(
      this as LeadAddress,
      other,
    );
  }

  @override
  int get hashCode {
    return LeadAddressMapper.ensureInitialized().hashValue(this as LeadAddress);
  }
}

extension LeadAddressValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LeadAddress, $Out> {
  LeadAddressCopyWith<$R, LeadAddress, $Out> get $asLeadAddress =>
      $base.as((v, t, t2) => _LeadAddressCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LeadAddressCopyWith<$R, $In extends LeadAddress, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({
    String? city,
    Option<String>? postalCode,
    Map<String, dynamic>? unknownKeys,
  });
  LeadAddressCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LeadAddressCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LeadAddress, $Out>
    implements LeadAddressCopyWith<$R, LeadAddress, $Out> {
  _LeadAddressCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LeadAddress> $mapper =
      LeadAddressMapper.ensureInitialized();
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys => MapCopyWith(
    $value.unknownKeys,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(unknownKeys: v),
  );
  @override
  $R call({
    String? city,
    Option<String>? postalCode,
    Map<String, dynamic>? unknownKeys,
  }) => $apply(
    FieldCopyWithData({
      if (city != null) #city: city,
      if (postalCode != null) #postalCode: postalCode,
      if (unknownKeys != null) #unknownKeys: unknownKeys,
    }),
  );
  @override
  LeadAddress $make(CopyWithData data) => LeadAddress(
    city: data.get(#city, or: $value.city),
    postalCode: data.get(#postalCode, or: $value.postalCode),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  LeadAddressCopyWith<$R2, LeadAddress, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LeadAddressCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

