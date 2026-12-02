// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'report.dart';

class ReportMapper extends ClassMapperBase<Report> {
  ReportMapper._();

  static ReportMapper? _instance;
  static ReportMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ReportMapper._());
      ReportLineMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'Report';

  static String _$id(Report v) => v.id;
  static const Field<Report, String> _f$id = Field('id', _$id);
  static double _$total(Report v) => v.total;
  static const Field<Report, double> _f$total = Field('total', _$total);
  static List<ReportLine> _$lines(Report v) => v.lines;
  static const Field<Report, List<ReportLine>> _f$lines = Field(
    'lines',
    _$lines,
    opt: true,
    def: const [],
  );
  static Map<String, dynamic> _$unknownKeys(Report v) => v.unknownKeys;
  static const Field<Report, Map<String, dynamic>> _f$unknownKeys = Field(
    'unknownKeys',
    _$unknownKeys,
    opt: true,
    def: const {},
  );

  @override
  final MappableFields<Report> fields = const {
    #id: _f$id,
    #total: _f$total,
    #lines: _f$lines,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const UnmappedPropertiesHook('unknownKeys');
  static Report _instantiate(DecodingData data) {
    return Report(
      id: data.dec(_f$id),
      total: data.dec(_f$total),
      lines: data.dec(_f$lines),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static Report fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<Report>(map);
  }

  static Report fromJson(String json) {
    return ensureInitialized().decodeJson<Report>(json);
  }
}

mixin ReportMappable {
  String toJson() {
    return ReportMapper.ensureInitialized().encodeJson<Report>(this as Report);
  }

  Map<String, dynamic> toMap() {
    return ReportMapper.ensureInitialized().encodeMap<Report>(this as Report);
  }

  ReportCopyWith<Report, Report, Report> get copyWith =>
      _ReportCopyWithImpl<Report, Report>(this as Report, $identity, $identity);
  @override
  String toString() {
    return ReportMapper.ensureInitialized().stringifyValue(this as Report);
  }

  @override
  bool operator ==(Object other) {
    return ReportMapper.ensureInitialized().equalsValue(this as Report, other);
  }

  @override
  int get hashCode {
    return ReportMapper.ensureInitialized().hashValue(this as Report);
  }
}

extension ReportValueCopy<$R, $Out> on ObjectCopyWith<$R, Report, $Out> {
  ReportCopyWith<$R, Report, $Out> get $asReport =>
      $base.as((v, t, t2) => _ReportCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ReportCopyWith<$R, $In extends Report, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ListCopyWith<$R, ReportLine, ReportLineCopyWith<$R, ReportLine, ReportLine>>
  get lines;
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({
    String? id,
    double? total,
    List<ReportLine>? lines,
    Map<String, dynamic>? unknownKeys,
  });
  ReportCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ReportCopyWithImpl<$R, $Out> extends ClassCopyWithBase<$R, Report, $Out>
    implements ReportCopyWith<$R, Report, $Out> {
  _ReportCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<Report> $mapper = ReportMapper.ensureInitialized();
  @override
  ListCopyWith<$R, ReportLine, ReportLineCopyWith<$R, ReportLine, ReportLine>>
  get lines => ListCopyWith(
    $value.lines,
    (v, t) => v.copyWith.$chain(t),
    (v) => call(lines: v),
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
    String? id,
    double? total,
    List<ReportLine>? lines,
    Map<String, dynamic>? unknownKeys,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (total != null) #total: total,
      if (lines != null) #lines: lines,
      if (unknownKeys != null) #unknownKeys: unknownKeys,
    }),
  );
  @override
  Report $make(CopyWithData data) => Report(
    id: data.get(#id, or: $value.id),
    total: data.get(#total, or: $value.total),
    lines: data.get(#lines, or: $value.lines),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  ReportCopyWith<$R2, Report, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _ReportCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

