// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'report_view_create_payload.dart';

class ReportViewCreatePayloadMapper
    extends ClassMapperBase<ReportViewCreatePayload> {
  ReportViewCreatePayloadMapper._();

  static ReportViewCreatePayloadMapper? _instance;
  static ReportViewCreatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(
        _instance = ReportViewCreatePayloadMapper._(),
      );
      MapperContainer.globals.useAll([OptionMapper()]);
    }
    return _instance!;
  }

  @override
  final String id = 'ReportViewCreatePayload';

  static String _$reportId(ReportViewCreatePayload v) => v.reportId;
  static const Field<ReportViewCreatePayload, String> _f$reportId = Field(
    'reportId',
    _$reportId,
    key: r'report_id',
  );

  @override
  final MappableFields<ReportViewCreatePayload> fields = const {
    #reportId: _f$reportId,
  };

  @override
  final MappingHook hook = const OptionHook();
  static ReportViewCreatePayload _instantiate(DecodingData data) {
    return ReportViewCreatePayload(reportId: data.dec(_f$reportId));
  }

  @override
  final Function instantiate = _instantiate;
}

mixin ReportViewCreatePayloadMappable {
  String toJson() {
    return ReportViewCreatePayloadMapper.ensureInitialized()
        .encodeJson<ReportViewCreatePayload>(this as ReportViewCreatePayload);
  }

  Map<String, dynamic> toMap() {
    return ReportViewCreatePayloadMapper.ensureInitialized()
        .encodeMap<ReportViewCreatePayload>(this as ReportViewCreatePayload);
  }

  ReportViewCreatePayloadCopyWith<
    ReportViewCreatePayload,
    ReportViewCreatePayload,
    ReportViewCreatePayload
  >
  get copyWith =>
      _ReportViewCreatePayloadCopyWithImpl<
        ReportViewCreatePayload,
        ReportViewCreatePayload
      >(this as ReportViewCreatePayload, $identity, $identity);
  @override
  String toString() {
    return ReportViewCreatePayloadMapper.ensureInitialized().stringifyValue(
      this as ReportViewCreatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return ReportViewCreatePayloadMapper.ensureInitialized().equalsValue(
      this as ReportViewCreatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return ReportViewCreatePayloadMapper.ensureInitialized().hashValue(
      this as ReportViewCreatePayload,
    );
  }
}

extension ReportViewCreatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ReportViewCreatePayload, $Out> {
  ReportViewCreatePayloadCopyWith<$R, ReportViewCreatePayload, $Out>
  get $asReportViewCreatePayload => $base.as(
    (v, t, t2) => _ReportViewCreatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class ReportViewCreatePayloadCopyWith<
  $R,
  $In extends ReportViewCreatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({String? reportId});
  ReportViewCreatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ReportViewCreatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ReportViewCreatePayload, $Out>
    implements
        ReportViewCreatePayloadCopyWith<$R, ReportViewCreatePayload, $Out> {
  _ReportViewCreatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ReportViewCreatePayload> $mapper =
      ReportViewCreatePayloadMapper.ensureInitialized();
  @override
  $R call({String? reportId}) =>
      $apply(FieldCopyWithData({if (reportId != null) #reportId: reportId}));
  @override
  ReportViewCreatePayload $make(CopyWithData data) => ReportViewCreatePayload(
    reportId: data.get(#reportId, or: $value.reportId),
  );

  @override
  ReportViewCreatePayloadCopyWith<$R2, ReportViewCreatePayload, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _ReportViewCreatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

