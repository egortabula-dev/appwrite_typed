// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'store_update_payload.dart';

class StoreUpdatePayloadMapper extends ClassMapperBase<StoreUpdatePayload> {
  StoreUpdatePayloadMapper._();

  static StoreUpdatePayloadMapper? _instance;
  static StoreUpdatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = StoreUpdatePayloadMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        GeoLineMapper(),
        GeoPointMapper(),
        GeoPolygonMapper(),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'StoreUpdatePayload';

  static Option<String> _$name(StoreUpdatePayload v) => v.name;
  static const Field<StoreUpdatePayload, Option<String>> _f$name = Field(
    'name',
    _$name,
    opt: true,
    def: const Option.none(),
  );
  static Option<GeoPoint> _$location(StoreUpdatePayload v) => v.location;
  static const Field<StoreUpdatePayload, Option<GeoPoint>> _f$location = Field(
    'location',
    _$location,
    opt: true,
    def: const Option.none(),
  );
  static Option<GeoPoint> _$pickup(StoreUpdatePayload v) => v.pickup;
  static const Field<StoreUpdatePayload, Option<GeoPoint>> _f$pickup = Field(
    'pickup',
    _$pickup,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<GeoLine>> _$route(StoreUpdatePayload v) => v.route;
  static const Field<StoreUpdatePayload, Option<Option<GeoLine>>> _f$route =
      Field('route', _$route, opt: true, def: const Option.none());
  static Option<Option<GeoPolygon>> _$deliveryArea(StoreUpdatePayload v) =>
      v.deliveryArea;
  static const Field<StoreUpdatePayload, Option<Option<GeoPolygon>>>
  _f$deliveryArea = Field(
    'deliveryArea',
    _$deliveryArea,
    key: r'delivery_area',
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<StoreUpdatePayload> fields = const {
    #name: _f$name,
    #location: _f$location,
    #pickup: _f$pickup,
    #route: _f$route,
    #deliveryArea: _f$deliveryArea,
  };

  @override
  final MappingHook hook = const OptionHook();
  static StoreUpdatePayload _instantiate(DecodingData data) {
    return StoreUpdatePayload(
      name: data.dec(_f$name),
      location: data.dec(_f$location),
      pickup: data.dec(_f$pickup),
      route: data.dec(_f$route),
      deliveryArea: data.dec(_f$deliveryArea),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin StoreUpdatePayloadMappable {
  String toJson() {
    return StoreUpdatePayloadMapper.ensureInitialized()
        .encodeJson<StoreUpdatePayload>(this as StoreUpdatePayload);
  }

  Map<String, dynamic> toMap() {
    return StoreUpdatePayloadMapper.ensureInitialized()
        .encodeMap<StoreUpdatePayload>(this as StoreUpdatePayload);
  }

  StoreUpdatePayloadCopyWith<
    StoreUpdatePayload,
    StoreUpdatePayload,
    StoreUpdatePayload
  >
  get copyWith =>
      _StoreUpdatePayloadCopyWithImpl<StoreUpdatePayload, StoreUpdatePayload>(
        this as StoreUpdatePayload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return StoreUpdatePayloadMapper.ensureInitialized().stringifyValue(
      this as StoreUpdatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return StoreUpdatePayloadMapper.ensureInitialized().equalsValue(
      this as StoreUpdatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return StoreUpdatePayloadMapper.ensureInitialized().hashValue(
      this as StoreUpdatePayload,
    );
  }
}

extension StoreUpdatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, StoreUpdatePayload, $Out> {
  StoreUpdatePayloadCopyWith<$R, StoreUpdatePayload, $Out>
  get $asStoreUpdatePayload => $base.as(
    (v, t, t2) => _StoreUpdatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class StoreUpdatePayloadCopyWith<
  $R,
  $In extends StoreUpdatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    Option<String>? name,
    Option<GeoPoint>? location,
    Option<GeoPoint>? pickup,
    Option<Option<GeoLine>>? route,
    Option<Option<GeoPolygon>>? deliveryArea,
  });
  StoreUpdatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _StoreUpdatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, StoreUpdatePayload, $Out>
    implements StoreUpdatePayloadCopyWith<$R, StoreUpdatePayload, $Out> {
  _StoreUpdatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<StoreUpdatePayload> $mapper =
      StoreUpdatePayloadMapper.ensureInitialized();
  @override
  $R call({
    Option<String>? name,
    Option<GeoPoint>? location,
    Option<GeoPoint>? pickup,
    Option<Option<GeoLine>>? route,
    Option<Option<GeoPolygon>>? deliveryArea,
  }) => $apply(
    FieldCopyWithData({
      if (name != null) #name: name,
      if (location != null) #location: location,
      if (pickup != null) #pickup: pickup,
      if (route != null) #route: route,
      if (deliveryArea != null) #deliveryArea: deliveryArea,
    }),
  );
  @override
  StoreUpdatePayload $make(CopyWithData data) => StoreUpdatePayload(
    name: data.get(#name, or: $value.name),
    location: data.get(#location, or: $value.location),
    pickup: data.get(#pickup, or: $value.pickup),
    route: data.get(#route, or: $value.route),
    deliveryArea: data.get(#deliveryArea, or: $value.deliveryArea),
  );

  @override
  StoreUpdatePayloadCopyWith<$R2, StoreUpdatePayload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _StoreUpdatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

