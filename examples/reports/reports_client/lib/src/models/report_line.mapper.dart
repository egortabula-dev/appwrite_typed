// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'report_line.dart';

class ReportLineMapper extends ClassMapperBase<ReportLine> {
  ReportLineMapper._();

  static ReportLineMapper? _instance;
  static ReportLineMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ReportLineMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'ReportLine';

  static String _$title(ReportLine v) => v.title;
  static const Field<ReportLine, String> _f$title = Field('title', _$title);
  static double _$amount(ReportLine v) => v.amount;
  static const Field<ReportLine, double> _f$amount = Field(
    'amount',
    _$amount,
    opt: true,
    def: 0.0,
  );
  static Map<String, dynamic> _$unknownKeys(ReportLine v) => v.unknownKeys;
  static const Field<ReportLine, Map<String, dynamic>> _f$unknownKeys = Field(
    'unknownKeys',
    _$unknownKeys,
    opt: true,
    def: const {},
  );

  @override
  final MappableFields<ReportLine> fields = const {
    #title: _f$title,
    #amount: _f$amount,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const UnmappedPropertiesHook('unknownKeys');
  static ReportLine _instantiate(DecodingData data) {
    return ReportLine(
      title: data.dec(_f$title),
      amount: data.dec(_f$amount),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ReportLine fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ReportLine>(map);
  }

  static ReportLine fromJson(String json) {
    return ensureInitialized().decodeJson<ReportLine>(json);
  }
}

mixin ReportLineMappable {
  String toJson() {
    return ReportLineMapper.ensureInitialized().encodeJson<ReportLine>(
      this as ReportLine,
    );
  }

  Map<String, dynamic> toMap() {
    return ReportLineMapper.ensureInitialized().encodeMap<ReportLine>(
      this as ReportLine,
    );
  }

  ReportLineCopyWith<ReportLine, ReportLine, ReportLine> get copyWith =>
      _ReportLineCopyWithImpl<ReportLine, ReportLine>(
        this as ReportLine,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ReportLineMapper.ensureInitialized().stringifyValue(
      this as ReportLine,
    );
  }

  @override
  bool operator ==(Object other) {
    return ReportLineMapper.ensureInitialized().equalsValue(
      this as ReportLine,
      other,
    );
  }

  @override
  int get hashCode {
    return ReportLineMapper.ensureInitialized().hashValue(this as ReportLine);
  }
}

extension ReportLineValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ReportLine, $Out> {
  ReportLineCopyWith<$R, ReportLine, $Out> get $asReportLine =>
      $base.as((v, t, t2) => _ReportLineCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ReportLineCopyWith<$R, $In extends ReportLine, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({String? title, double? amount, Map<String, dynamic>? unknownKeys});
  ReportLineCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ReportLineCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ReportLine, $Out>
    implements ReportLineCopyWith<$R, ReportLine, $Out> {
  _ReportLineCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ReportLine> $mapper =
      ReportLineMapper.ensureInitialized();
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys => MapCopyWith(
    $value.unknownKeys,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(unknownKeys: v),
  );
  @override
  $R call({String? title, double? amount, Map<String, dynamic>? unknownKeys}) =>
      $apply(
        FieldCopyWithData({
          if (title != null) #title: title,
          if (amount != null) #amount: amount,
          if (unknownKeys != null) #unknownKeys: unknownKeys,
        }),
      );
  @override
  ReportLine $make(CopyWithData data) => ReportLine(
    title: data.get(#title, or: $value.title),
    amount: data.get(#amount, or: $value.amount),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  ReportLineCopyWith<$R2, ReportLine, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ReportLineCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

