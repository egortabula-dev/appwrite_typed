// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'view_event.dart';

class ViewEventMapper extends ClassMapperBase<ViewEvent> {
  ViewEventMapper._();

  static ViewEventMapper? _instance;
  static ViewEventMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ViewEventMapper._());
    }
    return _instance!;
  }

  @override
  final String id = 'ViewEvent';

  static String _$reportId(ViewEvent v) => v.reportId;
  static const Field<ViewEvent, String> _f$reportId = Field(
    'reportId',
    _$reportId,
  );
  static Map<String, dynamic> _$unknownKeys(ViewEvent v) => v.unknownKeys;
  static const Field<ViewEvent, Map<String, dynamic>> _f$unknownKeys = Field(
    'unknownKeys',
    _$unknownKeys,
    opt: true,
    def: const {},
  );

  @override
  final MappableFields<ViewEvent> fields = const {
    #reportId: _f$reportId,
    #unknownKeys: _f$unknownKeys,
  };

  @override
  final MappingHook hook = const UnmappedPropertiesHook('unknownKeys');
  static ViewEvent _instantiate(DecodingData data) {
    return ViewEvent(
      reportId: data.dec(_f$reportId),
      unknownKeys: data.dec(_f$unknownKeys),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ViewEvent fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ViewEvent>(map);
  }

  static ViewEvent fromJson(String json) {
    return ensureInitialized().decodeJson<ViewEvent>(json);
  }
}

mixin ViewEventMappable {
  String toJson() {
    return ViewEventMapper.ensureInitialized().encodeJson<ViewEvent>(
      this as ViewEvent,
    );
  }

  Map<String, dynamic> toMap() {
    return ViewEventMapper.ensureInitialized().encodeMap<ViewEvent>(
      this as ViewEvent,
    );
  }

  ViewEventCopyWith<ViewEvent, ViewEvent, ViewEvent> get copyWith =>
      _ViewEventCopyWithImpl<ViewEvent, ViewEvent>(
        this as ViewEvent,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ViewEventMapper.ensureInitialized().stringifyValue(
      this as ViewEvent,
    );
  }

  @override
  bool operator ==(Object other) {
    return ViewEventMapper.ensureInitialized().equalsValue(
      this as ViewEvent,
      other,
    );
  }

  @override
  int get hashCode {
    return ViewEventMapper.ensureInitialized().hashValue(this as ViewEvent);
  }
}

extension ViewEventValueCopy<$R, $Out> on ObjectCopyWith<$R, ViewEvent, $Out> {
  ViewEventCopyWith<$R, ViewEvent, $Out> get $asViewEvent =>
      $base.as((v, t, t2) => _ViewEventCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ViewEventCopyWith<$R, $In extends ViewEvent, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys;
  $R call({String? reportId, Map<String, dynamic>? unknownKeys});
  ViewEventCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _ViewEventCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ViewEvent, $Out>
    implements ViewEventCopyWith<$R, ViewEvent, $Out> {
  _ViewEventCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ViewEvent> $mapper =
      ViewEventMapper.ensureInitialized();
  @override
  MapCopyWith<$R, String, dynamic, ObjectCopyWith<$R, dynamic, dynamic>?>
  get unknownKeys => MapCopyWith(
    $value.unknownKeys,
    (v, t) => ObjectCopyWith(v, $identity, t),
    (v) => call(unknownKeys: v),
  );
  @override
  $R call({String? reportId, Map<String, dynamic>? unknownKeys}) => $apply(
    FieldCopyWithData({
      if (reportId != null) #reportId: reportId,
      if (unknownKeys != null) #unknownKeys: unknownKeys,
    }),
  );
  @override
  ViewEvent $make(CopyWithData data) => ViewEvent(
    reportId: data.get(#reportId, or: $value.reportId),
    unknownKeys: data.get(#unknownKeys, or: $value.unknownKeys),
  );

  @override
  ViewEventCopyWith<$R2, ViewEvent, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ViewEventCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

