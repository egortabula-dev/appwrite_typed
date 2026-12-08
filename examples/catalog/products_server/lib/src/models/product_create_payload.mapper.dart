// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'product_create_payload.dart';

class ProductCreatePayloadMapper extends ClassMapperBase<ProductCreatePayload> {
  ProductCreatePayloadMapper._();

  static ProductCreatePayloadMapper? _instance;
  static ProductCreatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ProductCreatePayloadMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        ServerEnumMapper<ProductKind>(ProductKind.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'ProductCreatePayload';

  static String _$title(ProductCreatePayload v) => v.title;
  static const Field<ProductCreatePayload, String> _f$title = Field(
    'title',
    _$title,
  );
  static String _$sku(ProductCreatePayload v) => v.sku;
  static const Field<ProductCreatePayload, String> _f$sku = Field('sku', _$sku);
  static double _$price(ProductCreatePayload v) => v.price;
  static const Field<ProductCreatePayload, double> _f$price = Field(
    'price',
    _$price,
  );
  static int _$stock(ProductCreatePayload v) => v.stock;
  static const Field<ProductCreatePayload, int> _f$stock = Field(
    'stock',
    _$stock,
    opt: true,
    def: 0,
  );
  static ProductKind _$kind(ProductCreatePayload v) => v.kind;
  static const Field<ProductCreatePayload, ProductKind> _f$kind = Field(
    'kind',
    _$kind,
    opt: true,
    def: ProductKind.physical,
  );
  static bool _$isActive(ProductCreatePayload v) => v.isActive;
  static const Field<ProductCreatePayload, bool> _f$isActive = Field(
    'isActive',
    _$isActive,
    key: r'is_active',
    opt: true,
    def: true,
  );
  static String _$currency(ProductCreatePayload v) => v.currency;
  static const Field<ProductCreatePayload, String> _f$currency = Field(
    'currency',
    _$currency,
    opt: true,
    def: 'RUB',
  );
  static Option<DateTime> _$releasedAt(ProductCreatePayload v) => v.releasedAt;
  static const Field<ProductCreatePayload, Option<DateTime>> _f$releasedAt =
      Field(
        'releasedAt',
        _$releasedAt,
        key: r'released_at',
        opt: true,
        def: const Option.none(),
      );
  static Option<String> _$siteUrl(ProductCreatePayload v) => v.siteUrl;
  static const Field<ProductCreatePayload, Option<String>> _f$siteUrl = Field(
    'siteUrl',
    _$siteUrl,
    key: r'site_url',
    opt: true,
    def: const Option.none(),
  );

  @override
  final MappableFields<ProductCreatePayload> fields = const {
    #title: _f$title,
    #sku: _f$sku,
    #price: _f$price,
    #stock: _f$stock,
    #kind: _f$kind,
    #isActive: _f$isActive,
    #currency: _f$currency,
    #releasedAt: _f$releasedAt,
    #siteUrl: _f$siteUrl,
  };

  @override
  final MappingHook hook = const OptionHook();
  static ProductCreatePayload _instantiate(DecodingData data) {
    return ProductCreatePayload(
      title: data.dec(_f$title),
      sku: data.dec(_f$sku),
      price: data.dec(_f$price),
      stock: data.dec(_f$stock),
      kind: data.dec(_f$kind),
      isActive: data.dec(_f$isActive),
      currency: data.dec(_f$currency),
      releasedAt: data.dec(_f$releasedAt),
      siteUrl: data.dec(_f$siteUrl),
    );
  }

  @override
  final Function instantiate = _instantiate;
}

mixin ProductCreatePayloadMappable {
  String toJson() {
    return ProductCreatePayloadMapper.ensureInitialized()
        .encodeJson<ProductCreatePayload>(this as ProductCreatePayload);
  }

  Map<String, dynamic> toMap() {
    return ProductCreatePayloadMapper.ensureInitialized()
        .encodeMap<ProductCreatePayload>(this as ProductCreatePayload);
  }

  ProductCreatePayloadCopyWith<
    ProductCreatePayload,
    ProductCreatePayload,
    ProductCreatePayload
  >
  get copyWith =>
      _ProductCreatePayloadCopyWithImpl<
        ProductCreatePayload,
        ProductCreatePayload
      >(this as ProductCreatePayload, $identity, $identity);
  @override
  String toString() {
    return ProductCreatePayloadMapper.ensureInitialized().stringifyValue(
      this as ProductCreatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return ProductCreatePayloadMapper.ensureInitialized().equalsValue(
      this as ProductCreatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return ProductCreatePayloadMapper.ensureInitialized().hashValue(
      this as ProductCreatePayload,
    );
  }
}

extension ProductCreatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ProductCreatePayload, $Out> {
  ProductCreatePayloadCopyWith<$R, ProductCreatePayload, $Out>
  get $asProductCreatePayload => $base.as(
    (v, t, t2) => _ProductCreatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class ProductCreatePayloadCopyWith<
  $R,
  $In extends ProductCreatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    String? title,
    String? sku,
    double? price,
    int? stock,
    ProductKind? kind,
    bool? isActive,
    String? currency,
    Option<DateTime>? releasedAt,
    Option<String>? siteUrl,
  });
  ProductCreatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ProductCreatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ProductCreatePayload, $Out>
    implements ProductCreatePayloadCopyWith<$R, ProductCreatePayload, $Out> {
  _ProductCreatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ProductCreatePayload> $mapper =
      ProductCreatePayloadMapper.ensureInitialized();
  @override
  $R call({
    String? title,
    String? sku,
    double? price,
    int? stock,
    ProductKind? kind,
    bool? isActive,
    String? currency,
    Option<DateTime>? releasedAt,
    Option<String>? siteUrl,
  }) => $apply(
    FieldCopyWithData({
      if (title != null) #title: title,
      if (sku != null) #sku: sku,
      if (price != null) #price: price,
      if (stock != null) #stock: stock,
      if (kind != null) #kind: kind,
      if (isActive != null) #isActive: isActive,
      if (currency != null) #currency: currency,
      if (releasedAt != null) #releasedAt: releasedAt,
      if (siteUrl != null) #siteUrl: siteUrl,
    }),
  );
  @override
  ProductCreatePayload $make(CopyWithData data) => ProductCreatePayload(
    title: data.get(#title, or: $value.title),
    sku: data.get(#sku, or: $value.sku),
    price: data.get(#price, or: $value.price),
    stock: data.get(#stock, or: $value.stock),
    kind: data.get(#kind, or: $value.kind),
    isActive: data.get(#isActive, or: $value.isActive),
    currency: data.get(#currency, or: $value.currency),
    releasedAt: data.get(#releasedAt, or: $value.releasedAt),
    siteUrl: data.get(#siteUrl, or: $value.siteUrl),
  );

  @override
  ProductCreatePayloadCopyWith<$R2, ProductCreatePayload, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _ProductCreatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

