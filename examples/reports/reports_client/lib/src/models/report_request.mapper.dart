// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'report_request.dart';

class ReportRequestMapper extends ClassMapperBase<ReportRequest> {
  ReportRequestMapper._();

  static ReportRequestMapper? _instance;
  static ReportRequestMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ReportRequestMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        EnumValueMapper(),
        ServerEnumMapper<ReportRequestPeriod>(ReportRequestPeriod.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'ReportRequest';

  static EnumValue<ReportRequestPeriod> _$period(ReportRequest v) => v.period;
  static const Field<ReportRequest, EnumValue<ReportRequestPeriod>> _f$period =
      Field('period', _$period);
  static Option<String> _$email(ReportRequest v) => v.email;
  static const Field<ReportRequest, Option<String>> _f$email = Field(
    'email',
    _$email,
    opt: true,
    def: const Option.none(),
  );
  static Map<String, dynamic> _$unknownKeys(ReportRequest v) => v.unknownKeys;
  static const Field<ReportRequest, Map<String, dynamic>> _f$unknownKeys =
      Field('unknownKeys', _$unknownKeys, opt: true, def: const {});

  @override
  final MappableFields<ReportRequest> fields = const {
    #period: _f$period,
    #email: _f$email,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const ChainedHook([
    OptionHook(),
    UnmappedPropertiesHook('unknownKeys'),
  ]);
  static ReportRequest _instantiate(DecodingData data) {
    return ReportRequest(
      period: data.dec(_f$period),
      email: data.dec(_f$email),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ReportRequest fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ReportRequest>(map);
  }

  static ReportRequest fromJson(String json) {
    return ensureInitialized().decodeJson<ReportRequest>(json);
  }
}

mixin ReportRequestMappable {
  String toJson() {
    return ReportRequestMapper.ensureInitialized().encodeJson<ReportRequest>(
      this as ReportRequest,
    );
  }

  Map<String, dynamic> toMap() {
    return ReportRequestMapper.ensureInitialized().encodeMap<ReportRequest>(
      this as ReportRequest,
    );
  }

  ReportRequestCopyWith<ReportRequest, ReportRequest, ReportRequest>
  get copyWith => _ReportRequestCopyWithImpl<ReportRequest, ReportRequest>(
    this as ReportRequest,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return ReportRequestMapper.ensureInitialized().stringifyValue(
      this as ReportRequest,
    );
  }

  @override
  bool operator ==(Object other) {
    return ReportRequestMapper.ensureInitialized().equalsValue(
      this as ReportRequest,
      other,
    );
  }

  @override
  int get hashCode {
    return ReportRequestMapper.ensureInitialized().hashValue(
      this as ReportRequest,
    );
  }
}

extension ReportRequestValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ReportRequest, $Out> {
  ReportRequestCopyWith<$R, ReportRequest, $Out> get $asReportRequest =>
      $base.as((v, t, t2) => _ReportRequestCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ReportRequestCopyWith<$R, $In extends ReportRequest, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({
    EnumValue<ReportRequestPeriod>? period,
    Option<String>? email,
    Map<String, dynamic>? unknownKeys,
  });
  ReportRequestCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ReportRequestCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ReportRequest, $Out>
    implements ReportRequestCopyWith<$R, ReportRequest, $Out> {
  _ReportRequestCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ReportRequest> $mapper =
      ReportRequestMapper.ensureInitialized();
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys => MapCopyWith(
    $value.unknownKeys,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(unknownKeys: v),
  );
  @override
  $R call({
    EnumValue<ReportRequestPeriod>? period,
    Option<String>? email,
    Map<String, dynamic>? unknownKeys,
  }) => $apply(
    FieldCopyWithData({
      if (period != null) #period: period,
      if (email != null) #email: email,
      if (unknownKeys != null) #unknownKeys: unknownKeys,
    }),
  );
  @override
  ReportRequest $make(CopyWithData data) => ReportRequest(
    period: data.get(#period, or: $value.period),
    email: data.get(#email, or: $value.email),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  ReportRequestCopyWith<$R2, ReportRequest, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ReportRequestCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

