// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'catalog_stats.dart';

class CatalogStatsMapper extends ClassMapperBase<CatalogStats> {
  CatalogStatsMapper._();

  static CatalogStatsMapper? _instance;
  static CatalogStatsMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = CatalogStatsMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'CatalogStats';

  static int _$count(CatalogStats v) => v.count;
  static const Field<CatalogStats, int> _f$count = Field('count', _$count);

  @override
  final MappableFields<CatalogStats> fields = const {#count: _f$count};

  static CatalogStats _instantiate(DecodingData data) {
    return CatalogStats(count: data.dec(_f$count));
  }

  @override
  final Function instantiate = _instantiate;

  static CatalogStats fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<CatalogStats>(map);
  }

  static CatalogStats fromJson(String json) {
    return ensureInitialized().decodeJson<CatalogStats>(json);
  }
}

mixin CatalogStatsMappable {
  String toJson() {
    return CatalogStatsMapper.ensureInitialized().encodeJson<CatalogStats>(
      this as CatalogStats,
    );
  }

  Map<String, dynamic> toMap() {
    return CatalogStatsMapper.ensureInitialized().encodeMap<CatalogStats>(
      this as CatalogStats,
    );
  }

  CatalogStatsCopyWith<CatalogStats, CatalogStats, CatalogStats> get copyWith =>
      _CatalogStatsCopyWithImpl<CatalogStats, CatalogStats>(
        this as CatalogStats,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return CatalogStatsMapper.ensureInitialized().stringifyValue(
      this as CatalogStats,
    );
  }

  @override
  bool operator ==(Object other) {
    return CatalogStatsMapper.ensureInitialized().equalsValue(
      this as CatalogStats,
      other,
    );
  }

  @override
  int get hashCode {
    return CatalogStatsMapper.ensureInitialized().hashValue(
      this as CatalogStats,
    );
  }
}

extension CatalogStatsValueCopy<$R, $Out>
    on ObjectCopyWith<$R, CatalogStats, $Out> {
  CatalogStatsCopyWith<$R, CatalogStats, $Out> get $asCatalogStats =>
      $base.as((v, t, t2) => _CatalogStatsCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class CatalogStatsCopyWith<$R, $In extends CatalogStats, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({int? count});
  CatalogStatsCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _CatalogStatsCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, CatalogStats, $Out>
    implements CatalogStatsCopyWith<$R, CatalogStats, $Out> {
  _CatalogStatsCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<CatalogStats> $mapper =
      CatalogStatsMapper.ensureInitialized();
  @override
  $R call({int? count}) =>
      $apply(FieldCopyWithData({if (count != null) #count: count}));
  @override
  CatalogStats $make(CopyWithData data) =>
      CatalogStats(count: data.get(#count, or: $value.count));

  @override
  CatalogStatsCopyWith<$R2, CatalogStats, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _CatalogStatsCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

