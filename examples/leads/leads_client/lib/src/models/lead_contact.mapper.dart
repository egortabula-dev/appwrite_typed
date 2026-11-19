// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'lead_contact.dart';

class LeadContactMapper extends ClassMapperBase<LeadContact> {
  LeadContactMapper._();

  static LeadContactMapper? _instance;
  static LeadContactMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = LeadContactMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<LeadContactType>(LeadContactType.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'LeadContact';

  static EnumValue<LeadContactType> _$type(LeadContact v) => v.type;
  static const Field<LeadContact, EnumValue<LeadContactType>> _f$type = Field(
    'type',
    _$type,
  );
  static String _$value(LeadContact v) => v.value;
  static const Field<LeadContact, String> _f$value = Field('value', _$value);
  static Option<String> _$note(LeadContact v) => v.note;
  static const Field<LeadContact, Option<String>> _f$note = Field(
    'note',
    _$note,
    opt: true,
    def: const Option.none(),
  );
  static bool _$isDefault(LeadContact v) => v.isDefault;
  static const Field<LeadContact, bool> _f$isDefault = Field(
    'isDefault',
    _$isDefault,
    key: r'default',
    opt: true,
    def: false,
  );
  static Map<String, dynamic> _$unknownKeys(LeadContact v) => v.unknownKeys;
  static const Field<LeadContact, Map<String, dynamic>> _f$unknownKeys = Field(
    'unknownKeys',
    _$unknownKeys,
    opt: true,
    def: const {},
  );

  @override
  final MappableFields<LeadContact> fields = const {
    #type: _f$type,
    #value: _f$value,
    #note: _f$note,
    #isDefault: _f$isDefault,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const ChainedHook([
    OptionHook(),
    UnmappedPropertiesHook('unknownKeys'),
  ]);
  static LeadContact _instantiate(DecodingData data) {
    return LeadContact(
      type: data.dec(_f$type),
      value: data.dec(_f$value),
      note: data.dec(_f$note),
      isDefault: data.dec(_f$isDefault),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static LeadContact fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<LeadContact>(map);
  }

  static LeadContact fromJson(String json) {
    return ensureInitialized().decodeJson<LeadContact>(json);
  }
}

mixin LeadContactMappable {
  String toJson() {
    return LeadContactMapper.ensureInitialized().encodeJson<LeadContact>(
      this as LeadContact,
    );
  }

  Map<String, dynamic> toMap() {
    return LeadContactMapper.ensureInitialized().encodeMap<LeadContact>(
      this as LeadContact,
    );
  }

  LeadContactCopyWith<LeadContact, LeadContact, LeadContact> get copyWith =>
      _LeadContactCopyWithImpl<LeadContact, LeadContact>(
        this as LeadContact,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return LeadContactMapper.ensureInitialized().stringifyValue(
      this as LeadContact,
    );
  }

  @override
  bool operator ==(Object other) {
    return LeadContactMapper.ensureInitialized().equalsValue(
      this as LeadContact,
      other,
    );
  }

  @override
  int get hashCode {
    return LeadContactMapper.ensureInitialized().hashValue(this as LeadContact);
  }
}

extension LeadContactValueCopy<$R, $Out>
    on ObjectCopyWith<$R, LeadContact, $Out> {
  LeadContactCopyWith<$R, LeadContact, $Out> get $asLeadContact =>
      $base.as((v, t, t2) => _LeadContactCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class LeadContactCopyWith<$R, $In extends LeadContact, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({
    EnumValue<LeadContactType>? type,
    String? value,
    Option<String>? note,
    bool? isDefault,
    Map<String, dynamic>? unknownKeys,
  });
  LeadContactCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _LeadContactCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, LeadContact, $Out>
    implements LeadContactCopyWith<$R, LeadContact, $Out> {
  _LeadContactCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<LeadContact> $mapper =
      LeadContactMapper.ensureInitialized();
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys => MapCopyWith(
    $value.unknownKeys,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(unknownKeys: v),
  );
  @override
  $R call({
    EnumValue<LeadContactType>? type,
    String? value,
    Option<String>? note,
    bool? isDefault,
    Map<String, dynamic>? unknownKeys,
  }) => $apply(
    FieldCopyWithData({
      if (type != null) #type: type,
      if (value != null) #value: value,
      if (note != null) #note: note,
      if (isDefault != null) #isDefault: isDefault,
      if (unknownKeys != null) #unknownKeys: unknownKeys,
    }),
  );
  @override
  LeadContact $make(CopyWithData data) => LeadContact(
    type: data.get(#type, or: $value.type),
    value: data.get(#value, or: $value.value),
    note: data.get(#note, or: $value.note),
    isDefault: data.get(#isDefault, or: $value.isDefault),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  LeadContactCopyWith<$R2, LeadContact, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _LeadContactCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

