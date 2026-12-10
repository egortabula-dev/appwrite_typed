// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'store_document.dart';

class StoreDocumentMapper extends ClassMapperBase<StoreDocument> {
  StoreDocumentMapper._();

  static StoreDocumentMapper? _instance;
  static StoreDocumentMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = StoreDocumentMapper._());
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
  final String id = 'StoreDocument';

  static StoreId _$id(StoreDocument v) => v.id;
  static const Field<StoreDocument, StoreId> _f$id = Field(
    'id',
    _$id,
    key: r'$id',
  );
  static DateTime _$createdAt(StoreDocument v) => v.createdAt;
  static const Field<StoreDocument, DateTime> _f$createdAt = Field(
    'createdAt',
    _$createdAt,
    key: r'$createdAt',
  );
  static DateTime _$updatedAt(StoreDocument v) => v.updatedAt;
  static const Field<StoreDocument, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
    key: r'$updatedAt',
  );
  static String _$name(StoreDocument v) => v.name;
  static const Field<StoreDocument, String> _f$name = Field('name', _$name);
  static GeoPoint _$location(StoreDocument v) => v.location;
  static const Field<StoreDocument, GeoPoint> _f$location = Field(
    'location',
    _$location,
  );
  static GeoPoint _$pickup(StoreDocument v) => v.pickup;
  static const Field<StoreDocument, GeoPoint> _f$pickup = Field(
    'pickup',
    _$pickup,
    opt: true,
    def: const GeoPoint(longitude: 37.62, latitude: 55.75),
  );
  static Option<GeoLine> _$route(StoreDocument v) => v.route;
  static const Field<StoreDocument, Option<GeoLine>> _f$route = Field(
    'route',
    _$route,
    opt: true,
    def: const Option.none(),
  );
  static Option<GeoPolygon> _$deliveryArea(StoreDocument v) => v.deliveryArea;
  static const Field<StoreDocument, Option<GeoPolygon>> _f$deliveryArea = Field(
    'deliveryArea',
    _$deliveryArea,
    key: r'delivery_area',
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<StoreDocument> fields = const {
    #id: _f$id,
    #createdAt: _f$createdAt,
    #updatedAt: _f$updatedAt,
    #name: _f$name,
    #location: _f$location,
    #pickup: _f$pickup,
    #route: _f$route,
    #deliveryArea: _f$deliveryArea,
  };

  @override
  final MappingHook hook = const OptionHook();
  static StoreDocument _instantiate(DecodingData data) {
    return StoreDocument(
      id: data.dec(_f$id),
      createdAt: data.dec(_f$createdAt),
      updatedAt: data.dec(_f$updatedAt),
      name: data.dec(_f$name),
      location: data.dec(_f$location),
      pickup: data.dec(_f$pickup),
      route: data.dec(_f$route),
      deliveryArea: data.dec(_f$deliveryArea),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static StoreDocument fromMap(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<StoreDocument>(map);
  }

  static StoreDocument fromJson(String json) {
    return ensureInitialized().decodeJson<StoreDocument>(json);
  }
}

mixin StoreDocumentMappable {
  String toJson() {
    return StoreDocumentMapper.ensureInitialized().encodeJson<StoreDocument>(
      this as StoreDocument,
    );
  }

  Map<String, dynamic> toMap() {
    return StoreDocumentMapper.ensureInitialized().encodeMap<StoreDocument>(
      this as StoreDocument,
    );
  }

  StoreDocumentCopyWith<StoreDocument, StoreDocument, StoreDocument>
  get copyWith => _StoreDocumentCopyWithImpl<StoreDocument, StoreDocument>(
    this as StoreDocument,
    $identity,
    $identity,
  );
  @override
  String toString() {
    return StoreDocumentMapper.ensureInitialized().stringifyValue(
      this as StoreDocument,
    );
  }

  @override
  bool operator ==(Object other) {
    return StoreDocumentMapper.ensureInitialized().equalsValue(
      this as StoreDocument,
      other,
    );
  }

  @override
  int get hashCode {
    return StoreDocumentMapper.ensureInitialized().hashValue(
      this as StoreDocument,
    );
  }
}

extension StoreDocumentValueCopy<$R, $Out>
    on ObjectCopyWith<$R, StoreDocument, $Out> {
  StoreDocumentCopyWith<$R, StoreDocument, $Out> get $asStoreDocument =>
      $base.as((v, t, t2) => _StoreDocumentCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class StoreDocumentCopyWith<$R, $In extends StoreDocument, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    StoreId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? name,
    GeoPoint? location,
    GeoPoint? pickup,
    Option<GeoLine>? route,
    Option<GeoPolygon>? deliveryArea,
  });
  StoreDocumentCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(Then<$Out2, $R2> t);
}

class _StoreDocumentCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, StoreDocument, $Out>
    implements StoreDocumentCopyWith<$R, StoreDocument, $Out> {
  _StoreDocumentCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<StoreDocument> $mapper =
      StoreDocumentMapper.ensureInitialized();
  @override
  $R call({
    StoreId? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? name,
    GeoPoint? location,
    GeoPoint? pickup,
    Option<GeoLine>? route,
    Option<GeoPolygon>? deliveryArea,
  }) => $apply(
    FieldCopyWithData({
      if (id != null) #id: id,
      if (createdAt != null) #createdAt: createdAt,
      if (updatedAt != null) #updatedAt: updatedAt,
      if (name != null) #name: name,
      if (location != null) #location: location,
      if (pickup != null) #pickup: pickup,
      if (route != null) #route: route,
      if (deliveryArea != null) #deliveryArea: deliveryArea,
    }),
  );
  @override
  StoreDocument $make(CopyWithData data) => StoreDocument(
    id: data.get(#id, or: $value.id),
    createdAt: data.get(#createdAt, or: $value.createdAt),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
    name: data.get(#name, or: $value.name),
    location: data.get(#location, or: $value.location),
    pickup: data.get(#pickup, or: $value.pickup),
    route: data.get(#route, or: $value.route),
    deliveryArea: data.get(#deliveryArea, or: $value.deliveryArea),
  );

  @override
  StoreDocumentCopyWith<$R2, StoreDocument, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _StoreDocumentCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

