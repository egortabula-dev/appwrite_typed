// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'store_create_payload.dart';

class StoreCreatePayloadMapper extends ClassMapperBase<StoreCreatePayload> {
  StoreCreatePayloadMapper._();

  static StoreCreatePayloadMapper? _instance;
  static StoreCreatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = StoreCreatePayloadMapper._());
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
  final String id = 'StoreCreatePayload';

  static String _$name(StoreCreatePayload v) => v.name;
  static const Field<StoreCreatePayload, String> _f$name = Field(
    'name',
    _$name,
  );
  static GeoPoint _$location(StoreCreatePayload v) => v.location;
  static const Field<StoreCreatePayload, GeoPoint> _f$location = Field(
    'location',
    _$location,
  );
  static GeoPoint _$pickup(StoreCreatePayload v) => v.pickup;
  static const Field<StoreCreatePayload, GeoPoint> _f$pickup = Field(
    'pickup',
    _$pickup,
    opt: true,
    def: const GeoPoint(longitude: 37.62, latitude: 55.75),
  );
  static Option<GeoLine> _$route(StoreCreatePayload v) => v.route;
  static const Field<StoreCreatePayload, Option<GeoLine>> _f$route = Field(
    'route',
    _$route,
    opt: true,
    def: const Option.none(),
  );
  static Option<GeoPolygon> _$deliveryArea(StoreCreatePayload v) =>
      v.deliveryArea;
  static const Field<StoreCreatePayload, Option<GeoPolygon>> _f$deliveryArea =
      Field(
        'deliveryArea',
        _$deliveryArea,
        key: r'delivery_area',
        opt: true,
        def: const Option.none(),
      );

  @override
  final MappableFields<StoreCreatePayload> fields = const {
    #name: _f$name,
    #location: _f$location,
    #pickup: _f$pickup,
    #route: _f$route,
    #deliveryArea: _f$deliveryArea,
  };

  @override
  final MappingHook hook = const OptionHook();
  static StoreCreatePayload _instantiate(DecodingData data) {
    return StoreCreatePayload(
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

mixin StoreCreatePayloadMappable {
  String toJson() {
    return StoreCreatePayloadMapper.ensureInitialized()
        .encodeJson<StoreCreatePayload>(this as StoreCreatePayload);
  }

  Map<String, dynamic> toMap() {
    return StoreCreatePayloadMapper.ensureInitialized()
        .encodeMap<StoreCreatePayload>(this as StoreCreatePayload);
  }

  StoreCreatePayloadCopyWith<
    StoreCreatePayload,
    StoreCreatePayload,
    StoreCreatePayload
  >
  get copyWith =>
      _StoreCreatePayloadCopyWithImpl<StoreCreatePayload, StoreCreatePayload>(
        this as StoreCreatePayload,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return StoreCreatePayloadMapper.ensureInitialized().stringifyValue(
      this as StoreCreatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return StoreCreatePayloadMapper.ensureInitialized().equalsValue(
      this as StoreCreatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return StoreCreatePayloadMapper.ensureInitialized().hashValue(
      this as StoreCreatePayload,
    );
  }
}

extension StoreCreatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, StoreCreatePayload, $Out> {
  StoreCreatePayloadCopyWith<$R, StoreCreatePayload, $Out>
  get $asStoreCreatePayload => $base.as(
    (v, t, t2) => _StoreCreatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class StoreCreatePayloadCopyWith<
  $R,
  $In extends StoreCreatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    String? name,
    GeoPoint? location,
    GeoPoint? pickup,
    Option<GeoLine>? route,
    Option<GeoPolygon>? deliveryArea,
  });
  StoreCreatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _StoreCreatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, StoreCreatePayload, $Out>
    implements StoreCreatePayloadCopyWith<$R, StoreCreatePayload, $Out> {
  _StoreCreatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<StoreCreatePayload> $mapper =
      StoreCreatePayloadMapper.ensureInitialized();
  @override
  $R call({
    String? name,
    GeoPoint? location,
    GeoPoint? pickup,
    Option<GeoLine>? route,
    Option<GeoPolygon>? deliveryArea,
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
  StoreCreatePayload $make(CopyWithData data) => StoreCreatePayload(
    name: data.get(#name, or: $value.name),
    location: data.get(#location, or: $value.location),
    pickup: data.get(#pickup, or: $value.pickup),
    route: data.get(#route, or: $value.route),
    deliveryArea: data.get(#deliveryArea, or: $value.deliveryArea),
  );

  @override
  StoreCreatePayloadCopyWith<$R2, StoreCreatePayload, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _StoreCreatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

