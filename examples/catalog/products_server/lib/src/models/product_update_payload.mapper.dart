// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'product_update_payload.dart';

class ProductUpdatePayloadMapper extends ClassMapperBase<ProductUpdatePayload> {
  ProductUpdatePayloadMapper._();

  static ProductUpdatePayloadMapper? _instance;
  static ProductUpdatePayloadMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ProductUpdatePayloadMapper._());
      MapperContainer.globals.useAll([
        OptionMapper(),
        ServerEnumMapper<ProductKind>(ProductKind.values),
      ]);
    }
    return _instance!;
  }

  @override
  final String id = 'ProductUpdatePayload';

  static Option<String> _$title(ProductUpdatePayload v) => v.title;
  static const Field<ProductUpdatePayload, Option<String>> _f$title = Field(
    'title',
    _$title,
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$sku(ProductUpdatePayload v) => v.sku;
  static const Field<ProductUpdatePayload, Option<String>> _f$sku = Field(
    'sku',
    _$sku,
    opt: true,
    def: const Option.none(),
  );
  static Option<double> _$price(ProductUpdatePayload v) => v.price;
  static const Field<ProductUpdatePayload, Option<double>> _f$price = Field(
    'price',
    _$price,
    opt: true,
    def: const Option.none(),
  );
  static Option<int> _$stock(ProductUpdatePayload v) => v.stock;
  static const Field<ProductUpdatePayload, Option<int>> _f$stock = Field(
    'stock',
    _$stock,
    opt: true,
    def: const Option.none(),
  );
  static Option<ProductKind> _$kind(ProductUpdatePayload v) => v.kind;
  static const Field<ProductUpdatePayload, Option<ProductKind>> _f$kind = Field(
    'kind',
    _$kind,
    opt: true,
    def: const Option.none(),
  );
  static Option<bool> _$isActive(ProductUpdatePayload v) => v.isActive;
  static const Field<ProductUpdatePayload, Option<bool>> _f$isActive = Field(
    'isActive',
    _$isActive,
    key: r'is_active',
    opt: true,
    def: const Option.none(),
  );
  static Option<String> _$currency(ProductUpdatePayload v) => v.currency;
  static const Field<ProductUpdatePayload, Option<String>> _f$currency = Field(
    'currency',
    _$currency,
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<DateTime>> _$releasedAt(ProductUpdatePayload v) =>
      v.releasedAt;
  static const Field<ProductUpdatePayload, Option<Option<DateTime>>>
  _f$releasedAt = Field(
    'releasedAt',
    _$releasedAt,
    key: r'released_at',
    opt: true,
    def: const Option.none(),
  );
  static Option<Option<String>> _$siteUrl(ProductUpdatePayload v) => v.siteUrl;
  static const Field<ProductUpdatePayload, Option<Option<String>>> _f$siteUrl =
      Field(
        'siteUrl',
        _$siteUrl,
        key: r'site_url',
        opt: true,
        def: const Option.none(),
      );

  @override
  final MappableFields<ProductUpdatePayload> fields = const {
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
  static ProductUpdatePayload _instantiate(DecodingData data) {
    return ProductUpdatePayload(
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

mixin ProductUpdatePayloadMappable {
  String toJson() {
    return ProductUpdatePayloadMapper.ensureInitialized()
        .encodeJson<ProductUpdatePayload>(this as ProductUpdatePayload);
  }

  Map<String, dynamic> toMap() {
    return ProductUpdatePayloadMapper.ensureInitialized()
        .encodeMap<ProductUpdatePayload>(this as ProductUpdatePayload);
  }

  ProductUpdatePayloadCopyWith<
    ProductUpdatePayload,
    ProductUpdatePayload,
    ProductUpdatePayload
  >
  get copyWith =>
      _ProductUpdatePayloadCopyWithImpl<
        ProductUpdatePayload,
        ProductUpdatePayload
      >(this as ProductUpdatePayload, $identity, $identity);
  @override
  String toString() {
    return ProductUpdatePayloadMapper.ensureInitialized().stringifyValue(
      this as ProductUpdatePayload,
    );
  }

  @override
  bool operator ==(Object other) {
    return ProductUpdatePayloadMapper.ensureInitialized().equalsValue(
      this as ProductUpdatePayload,
      other,
    );
  }

  @override
  int get hashCode {
    return ProductUpdatePayloadMapper.ensureInitialized().hashValue(
      this as ProductUpdatePayload,
    );
  }
}

extension ProductUpdatePayloadValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ProductUpdatePayload, $Out> {
  ProductUpdatePayloadCopyWith<$R, ProductUpdatePayload, $Out>
  get $asProductUpdatePayload => $base.as(
    (v, t, t2) => _ProductUpdatePayloadCopyWithImpl<$R, $Out>(v, t, t2),
  );
}

abstract class ProductUpdatePayloadCopyWith<
  $R,
  $In extends ProductUpdatePayload,
  $Out
>
    implements ClassCopyWith<$R, $In, $Out> {
  $R call({
    Option<String>? title,
    Option<String>? sku,
    Option<double>? price,
    Option<int>? stock,
    Option<ProductKind>? kind,
    Option<bool>? isActive,
    Option<String>? currency,
    Option<Option<DateTime>>? releasedAt,
    Option<Option<String>>? siteUrl,
  });
  ProductUpdatePayloadCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ProductUpdatePayloadCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ProductUpdatePayload, $Out>
    implements ProductUpdatePayloadCopyWith<$R, ProductUpdatePayload, $Out> {
  _ProductUpdatePayloadCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ProductUpdatePayload> $mapper =
      ProductUpdatePayloadMapper.ensureInitialized();
  @override
  $R call({
    Option<String>? title,
    Option<String>? sku,
    Option<double>? price,
    Option<int>? stock,
    Option<ProductKind>? kind,
    Option<bool>? isActive,
    Option<String>? currency,
    Option<Option<DateTime>>? releasedAt,
    Option<Option<String>>? siteUrl,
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
  ProductUpdatePayload $make(CopyWithData data) => ProductUpdatePayload(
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
  ProductUpdatePayloadCopyWith<$R2, ProductUpdatePayload, $Out2>
  $chain<$R2, $Out2>(Then<$Out2, $R2> t) =>
      _ProductUpdatePayloadCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

