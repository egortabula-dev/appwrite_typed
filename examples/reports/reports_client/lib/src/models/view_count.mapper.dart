// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'view_count.dart';

class ViewCountMapper extends ClassMapperBase<ViewCount> {
  ViewCountMapper._();

  static ViewCountMapper? _instance;
  static ViewCountMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ViewCountMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'ViewCount';

  static int _$count(ViewCount v) => v.count;
  static const Field<ViewCount, int> _f$count = Field('count', _$count);
  static Map<String, dynamic> _$unknownKeys(ViewCount v) => v.unknownKeys;
  static const Field<ViewCount, Map<String, dynamic>> _f$unknownKeys = Field(
    'unknownKeys',
    _$unknownKeys,
    opt: true,
    def: const {},
  );

  @override
  final MappableFields<ViewCount> fields = const {
    #count: _f$count,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const UnmappedPropertiesHook('unknownKeys');
  static ViewCount _instantiate(DecodingData data) {
    return ViewCount(
      count: data.dec(_f$count),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ViewCount fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ViewCount>(map);
  }

  static ViewCount fromJson(String json) {
    return ensureInitialized().decodeJson<ViewCount>(json);
  }
}

mixin ViewCountMappable {
  String toJson() {
    return ViewCountMapper.ensureInitialized().encodeJson<ViewCount>(
      this as ViewCount,
    );
  }

  Map<String, dynamic> toMap() {
    return ViewCountMapper.ensureInitialized().encodeMap<ViewCount>(
      this as ViewCount,
    );
  }

  ViewCountCopyWith<ViewCount, ViewCount, ViewCount> get copyWith =>
      _ViewCountCopyWithImpl<ViewCount, ViewCount>(
        this as ViewCount,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ViewCountMapper.ensureInitialized().stringifyValue(
      this as ViewCount,
    );
  }

  @override
  bool operator ==(Object other) {
    return ViewCountMapper.ensureInitialized().equalsValue(
      this as ViewCount,
      other,
    );
  }

  @override
  int get hashCode {
    return ViewCountMapper.ensureInitialized().hashValue(this as ViewCount);
  }
}

extension ViewCountValueCopy<$R, $Out> on ObjectCopyWith<$R, ViewCount, $Out> {
  ViewCountCopyWith<$R, ViewCount, $Out> get $asViewCount =>
      $base.as((v, t, t2) => _ViewCountCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ViewCountCopyWith<$R, $In extends ViewCount, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({int? count, Map<String, dynamic>? unknownKeys});
  ViewCountCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ViewCountCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ViewCount, $Out>
    implements ViewCountCopyWith<$R, ViewCount, $Out> {
  _ViewCountCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ViewCount> $mapper =
      ViewCountMapper.ensureInitialized();
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys => MapCopyWith(
    $value.unknownKeys,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(unknownKeys: v),
  );
  @override
  $R call({int? count, Map<String, dynamic>? unknownKeys}) => $apply(
    FieldCopyWithData({
      if (count != null) #count: count,
      if (unknownKeys != null) #unknownKeys: unknownKeys,
    }),
  );
  @override
  ViewCount $make(CopyWithData data) => ViewCount(
    count: data.get(#count, or: $value.count),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  ViewCountCopyWith<$R2, ViewCount, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ViewCountCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

