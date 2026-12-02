// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'quota.dart';

class QuotaMapper extends ClassMapperBase<Quota> {
  QuotaMapper._();

  static QuotaMapper? _instance;
  static QuotaMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = QuotaMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'Quota';

  static int _$limit(Quota v) => v.limit;
  static const Field<Quota, int> _f$limit = Field('limit', _$limit);
  static int _$used(Quota v) => v.used;
  static const Field<Quota, int> _f$used = Field('used', _$used);
  static Map<String, dynamic> _$unknownKeys(Quota v) => v.unknownKeys;
  static const Field<Quota, Map<String, dynamic>> _f$unknownKeys = Field(
    'unknownKeys',
    _$unknownKeys,
    opt: true,
    def: const {},
  );

  @override
  final MappableFields<Quota> fields = const {
    #limit: _f$limit,
    #used: _f$used,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const UnmappedPropertiesHook('unknownKeys');
  static Quota _instantiate(DecodingData data) {
    return Quota(
      limit: data.dec(_f$limit),
      used: data.dec(_f$used),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static Quota fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<Quota>(map);
  }

  static Quota fromJson(String json) {
    return ensureInitialized().decodeJson<Quota>(json);
  }
}

mixin QuotaMappable {
  String toJson() {
    return QuotaMapper.ensureInitialized().encodeJson<Quota>(this as Quota);
  }

  Map<String, dynamic> toMap() {
    return QuotaMapper.ensureInitialized().encodeMap<Quota>(this as Quota);
  }

  QuotaCopyWith<Quota, Quota, Quota> get copyWith =>
      _QuotaCopyWithImpl<Quota, Quota>(this as Quota, $identity, $identity);
  @override
  String toString() {
    return QuotaMapper.ensureInitialized().stringifyValue(this as Quota);
  }

  @override
  bool operator ==(Object other) {
    return QuotaMapper.ensureInitialized().equalsValue(this as Quota, other);
  }

  @override
  int get hashCode {
    return QuotaMapper.ensureInitialized().hashValue(this as Quota);
  }
}

extension QuotaValueCopy<$R, $Out> on ObjectCopyWith<$R, Quota, $Out> {
  QuotaCopyWith<$R, Quota, $Out> get $asQuota =>
      $base.as((v, t, t2) => _QuotaCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class QuotaCopyWith<$R, $In extends Quota, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({int? limit, int? used, Map<String, dynamic>? unknownKeys});
  QuotaCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _QuotaCopyWithImpl<$R, $Out> extends ClassCopyWithBase<$R, Quota, $Out>
    implements QuotaCopyWith<$R, Quota, $Out> {
  _QuotaCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<Quota> $mapper = QuotaMapper.ensureInitialized();
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys => MapCopyWith(
    $value.unknownKeys,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(unknownKeys: v),
  );
  @override
  $R call({int? limit, int? used, Map<String, dynamic>? unknownKeys}) => $apply(
    FieldCopyWithData({
      if (limit != null) #limit: limit,
      if (used != null) #used: used,
      if (unknownKeys != null) #unknownKeys: unknownKeys,
    }),
  );
  @override
  Quota $make(CopyWithData data) => Quota(
    limit: data.get(#limit, or: $value.limit),
    used: data.get(#used, or: $value.used),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  QuotaCopyWith<$R2, Quota, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _QuotaCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

